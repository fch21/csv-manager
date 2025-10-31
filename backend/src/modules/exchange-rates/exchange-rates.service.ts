import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { ExchangeRate } from './entities/exchange-rate.entity';
import axios from 'axios';

@Injectable()
export class ExchangeRatesService {
  private readonly currencies = ['EUR', 'GBP', 'JPY', 'BRL', 'CAD'];
  private cacheRates: Record<string, number> | null = null;
  private cacheTime: number = 0;
  private readonly cacheTTL = 86400000; // 24 hours in ms

  constructor(
    @InjectRepository(ExchangeRate)
    private exchangeRateRepository: Repository<ExchangeRate>,
  ) {}

  async fetchRates(): Promise<Record<string, number>> {
    // Check in-memory cache
    const now = Date.now();
    if (this.cacheRates && (now - this.cacheTime) < this.cacheTTL) {
      return this.cacheRates;
    }

    // Fetch from API
    try {
      const response = await axios.get(
        'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.json',
        { timeout: 10000 },
      );

      const rates: Record<string, number> = { USD: 1 };
      for (const currency of this.currencies) {
        if (response.data.usd && response.data.usd[currency.toLowerCase()]) {
          rates[currency] = response.data.usd[currency.toLowerCase()];
        }
      }

      // Store in in-memory cache
      this.cacheRates = rates;
      this.cacheTime = Date.now();

      return rates;
    } catch (error) {
      console.error('Error fetching exchange rates:', error.message);
      // Fallback: fetch last stored rates
      return this.getLastStoredRates();
    }
  }

  private async getLastStoredRates(): Promise<Record<string, number>> {
    const lastRates = await this.exchangeRateRepository
      .createQueryBuilder('rate')
      .orderBy('rate.created_at', 'DESC')
      .limit(6)
      .getMany();

    if (lastRates.length > 0) {
      const rates: Record<string, number> = {};
      lastRates.forEach((rate) => {
        rates[rate.currency_code] = Number(rate.rate);
      });
      return rates;
    }

    // Final fallback: fixed rates
    return {
      USD: 1,
      EUR: 0.92,
      GBP: 0.79,
      JPY: 149.5,
      BRL: 4.97,
      CAD: 1.36,
    };
  }

  async findByUploadId(uploadId: string): Promise<ExchangeRate[]> {
    return this.exchangeRateRepository.find({
      where: { upload_id: uploadId },
    });
  }
}

