import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Upload } from '../entities/upload.entity';
import { Product } from '../../products/entities/product.entity';
import { ExchangeRate } from '../../exchange-rates/entities/exchange-rate.entity';
import * as fs from 'fs';
import csv from 'csv-parser';
import axios from 'axios';

interface CsvRow {
  name: string;
  price: string;
  expiration: string;
}

interface ExchangeRates {
  [key: string]: number;
}

@Injectable()
export class CsvProcessor {
  constructor(
    @InjectRepository(Upload)
    private uploadRepository: Repository<Upload>,
    @InjectRepository(Product)
    private productRepository: Repository<Product>,
    @InjectRepository(ExchangeRate)
    private exchangeRateRepository: Repository<ExchangeRate>,
  ) {}

  async processCsv(
    job: { data: { uploadId: string; filePath: string; totalRows: number; isTemporary?: boolean } },
  ): Promise<any> {
    const { uploadId, filePath, totalRows, isTemporary = true } = job.data;
    const startTime = Date.now();
    console.log(`🔄 CSV Processor started - ${totalRows} rows (${(fs.statSync(filePath).size / 1024 / 1024).toFixed(2)} MB)`);
    
    const batchSize = 500; // Reduced to avoid SQLite expression tree limit
    let batch: Partial<Product>[] = [];
    let processedRows = 0;
    let failedRows = 0;
    let lastProgressUpdate = 0;

    try {
      // Update initial progress to show processing has started
      await this.uploadRepository.update(uploadId, {
        processed_rows: 0,
        failed_rows: 0,
      });

      // Fetch and save exchange rates once
      const exchangeRates = await this.fetchExchangeRates();
      await this.saveExchangeRates(uploadId, exchangeRates);

      return new Promise((resolve, reject) => {
        const stream = fs
          .createReadStream(filePath)
          .pipe(csv({ 
            separator: ';', // Original CSV uses semicolon
            skipLines: 0,
            mapHeaders: ({ header }) => {
              // Map CSV headers to our expected format
              const headerMap: { [key: string]: string } = {
                'name': 'name',
                'Name': 'name',
                'price': 'price',
                'Price': 'price',
                'Price (USD)': 'price',
                'price (usd)': 'price', // Exported format
                'expiration': 'expiration',
                'Expiration': 'expiration',
                'Expiration Date': 'expiration',
              };
              
              // Ignore other currency columns (we only use USD)
              if (header.match(/price \((brl|eur|gbp|jpy|cad)\)/i)) {
                return null; // Ignore this column
              }
              
              return headerMap[header] || header.toLowerCase();
            }
          }))
          .on('data', async (row: CsvRow) => {
            try {
              const validatedProduct = this.validateAndParseRow(row, uploadId);
              if (validatedProduct) {
                batch.push(validatedProduct);

                // Process batch when it reaches the size limit
              if (batch.length >= batchSize) {
                  stream.pause();
                  try {
                    const currentBatch = batch.splice(0, batchSize);
                    await this.productRepository.insert(currentBatch);
                    processedRows += currentBatch.length;

                    // Update progress periodically (every 300ms for real-time feedback)
                    const now = Date.now();
                    if (now - lastProgressUpdate > 300) {
              await this.uploadRepository.update(uploadId, {
                processed_rows: processedRows,
                failed_rows: failedRows,
              });
                      lastProgressUpdate = now;
                    }
                  } catch (error) {
                    console.error('❌ Batch insert error:', error);
            }
              stream.resume();
                }
              } else {
                failedRows++;
              }
            } catch (error) {
              failedRows++;
            }
          })
          .on('end', async () => {
            try {
              // Process remaining items in batch
              if (batch.length > 0) {
                await this.productRepository.insert(batch);
                processedRows += batch.length;
              }

              const duration = ((Date.now() - startTime) / 1000).toFixed(2);
              const rowsPerSecond = (processedRows / parseFloat(duration)).toFixed(0);
              console.log(`✅ CSV processing completed in ${duration}s (${rowsPerSecond} rows/s)`);
              console.log(`📊 Total: ${processedRows} processed, ${failedRows} failed`);

              // Finalize upload
              await this.uploadRepository.update(uploadId, {
                status: 'completed',
                processed_rows: processedRows,
                failed_rows: failedRows,
              });

              // Remove temporary file only if it's not a sample file
              if (isTemporary) {
              fs.unlinkSync(filePath);
              }

              resolve({ processedRows, failedRows });
            } catch (error) {
              console.error('❌ Error in stream end:', error);
              reject(error);
            }
          })
          .on('error', (error) => {
            console.error('❌ Stream error:', error);
            reject(error);
          });
      });
    } catch (error) {
      console.error('❌ CSV processing failed:', error);
      // Mark upload as failed
      await this.uploadRepository.update(uploadId, {
        status: 'failed',
        error_message: error.message,
      });

      throw error;
    }
  }

  private validateAndParseRow(
    row: CsvRow,
    uploadId: string,
  ): Partial<Product> | null {
    try {
      // Validate required fields
      if (!row.name || !row.price || !row.expiration) {
        return null;
      }

      // Clean and validate price
      const priceStr = row.price.replace('$', '').trim();
      const price = parseFloat(priceStr);
      if (isNaN(price) || price < 0) {
        return null;
      }

      // Validate and parse date
      const date = this.parseDate(row.expiration);
      if (!date || isNaN(date.getTime())) {
        return null;
      }

      // Sanitize name (remove XSS/injection attempts)
      const name = this.sanitizeName(row.name);
      if (!name) {
        return null;
      }

      return {
        name,
        price,
        expiration_date: date,
        upload_id: uploadId,
      };
    } catch (error) {
      return null;
    }
  }

  private parseDate(dateStr: string): Date | null {
    try {
      // Try format: M/D/YYYY (original CSV)
      if (dateStr.includes('/')) {
      const parts = dateStr.split('/');
      if (parts.length !== 3) return null;

      const month = parseInt(parts[0]) - 1;
      const day = parseInt(parts[1]);
      const year = parseInt(parts[2]);

      if (
        isNaN(month) ||
        isNaN(day) ||
        isNaN(year) ||
        month < 0 ||
        month > 11 ||
        day < 1 ||
        day > 31 ||
        year < 1900 ||
        year > 2100
      ) {
        return null;
      }

      return new Date(year, month, day);
      }
      
      // Try format: YYYY-MM-DD (exported CSV)
      if (dateStr.includes('-')) {
        const date = new Date(dateStr);
        if (isNaN(date.getTime())) return null;
        return date;
      }

      return null;
    } catch {
      return null;
    }
  }

  private sanitizeName(name: string): string {
    try {
      // Remove HTML tags and scripts
      let sanitized = name
        .replace(/<script\b[^<]*(?:(?!<\/script>)<[^<]*)*<\/script>/gi, '')
        .replace(/<[^>]+>/g, '')
        .replace(/[<>]/g, '');

      // Remove SQL injection attempts
      sanitized = sanitized
        .replace(/('|(--)|;|\/\*|\*\/|xp_|sp_|drop|delete|insert|update|exec|execute)/gi, '')
        .trim();

      // Limit size
      sanitized = sanitized.substring(0, 500);

      return sanitized || '';
    } catch {
      return '';
    }
  }

  private async fetchExchangeRates(): Promise<ExchangeRates> {
    try {
      const currencies = ['eur', 'gbp', 'jpy', 'brl', 'cad'];
      const response = await axios.get(
        'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.json',
        { timeout: 10000 },
      );

      const rates: ExchangeRates = {};
      for (const currency of currencies) {
        if (response.data.usd && response.data.usd[currency]) {
          rates[currency.toUpperCase()] = response.data.usd[currency];
        }
      }

      // Add USD as base
      rates['USD'] = 1;

      return rates;
    } catch (error) {
      console.error('Error fetching exchange rates:', error.message);
      // Fallback to fixed rates
      return {
        USD: 1,
        EUR: 0.92,
        GBP: 0.79,
        JPY: 149.5,
        BRL: 4.97,
        CAD: 1.36,
      };
    }
  }

  private async saveExchangeRates(
    uploadId: string,
    rates: ExchangeRates,
  ): Promise<void> {
    const exchangeRates = Object.entries(rates).map(([currency, rate]) => ({
      currency_code: currency,
      rate: rate,
      upload_id: uploadId,
    }));

    await this.exchangeRateRepository.insert(exchangeRates);
  }
}

