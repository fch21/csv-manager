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
    job: { data: { uploadId: string; filePath: string; totalRows: number } },
  ): Promise<any> {
    const { uploadId, filePath, totalRows } = job.data;
    console.log('🔄 CSV Processor started');
    console.log('📋 Upload ID:', uploadId);
    console.log('📁 File path:', filePath);
    console.log('📊 Total rows:', totalRows);
    
    const batchSize = 1000;
    let batch: Partial<Product>[] = [];
    let processedRows = 0;
    let failedRows = 0;

    try {
      // Fetch exchange rates once
      console.log('💱 Fetching exchange rates...');
      const exchangeRates = await this.fetchExchangeRates();
      console.log('✅ Exchange rates fetched:', Object.keys(exchangeRates));
      
      // Save exchange rates
      console.log('💾 Saving exchange rates...');
      await this.saveExchangeRates(uploadId, exchangeRates);
      console.log('✅ Exchange rates saved');

      return new Promise((resolve, reject) => {
        const stream = fs
          .createReadStream(filePath)
          .pipe(csv({ separator: ';', headers: ['name', 'price', 'expiration'] }))
          .on('data', async (row: CsvRow) => {
            // Pausar stream durante processamento
            stream.pause();

            try {
              console.log('📝 Processing row:', row);
              const validatedProduct = this.validateAndParseRow(row, uploadId);
              if (validatedProduct) {
                console.log('✅ Row validated:', validatedProduct.name);
                batch.push(validatedProduct);
              } else {
                console.log('❌ Row validation failed:', row);
                failedRows++;
              }

              // Insert in batches
              if (batch.length >= batchSize) {
                console.log('📦 Inserting batch:', batchSize);
                await this.productRepository.insert(batch);
                processedRows += batch.length;
                batch = [];

              // Update progress
              await this.uploadRepository.update(uploadId, {
                processed_rows: processedRows,
                failed_rows: failedRows,
              });
            }

              stream.resume();
            } catch (error) {
              console.error('❌ Error processing row:', error);
              console.error('Row data:', row);
              failedRows++;
              stream.resume();
            }
          })
          .on('end', async () => {
            try {
              // Insert remaining records
              if (batch.length > 0) {
                console.log('📦 Inserting final batch:', batch.length);
                await this.productRepository.insert(batch);
                processedRows += batch.length;
              }

              console.log('✅ CSV processing completed');
              console.log(`📊 Processed: ${processedRows}, Failed: ${failedRows}`);

              // Finalize upload
              await this.uploadRepository.update(uploadId, {
                status: 'completed',
                processed_rows: processedRows,
                failed_rows: failedRows,
              });

              // Remove temporary file
              fs.unlinkSync(filePath);
              console.log('🗑️  Temporary file removed');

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
      // Formato: M/D/YYYY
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

