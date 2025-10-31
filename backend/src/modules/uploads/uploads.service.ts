import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Upload } from './entities/upload.entity';
import { Product } from '../products/entities/product.entity';
import { ExchangeRate } from '../exchange-rates/entities/exchange-rate.entity';

@Injectable()
export class UploadsService {
  constructor(
    @InjectRepository(Upload)
    private uploadRepository: Repository<Upload>,
    @InjectRepository(Product)
    private productRepository: Repository<Product>,
    @InjectRepository(ExchangeRate)
    private exchangeRateRepository: Repository<ExchangeRate>,
  ) {}

  async create(data: Partial<Upload>): Promise<Upload> {
    const upload = this.uploadRepository.create(data);
    return this.uploadRepository.save(upload);
  }

  async findOne(id: string): Promise<Upload | null> {
    return this.uploadRepository.findOne({
      where: { id },
      relations: ['exchange_rates'],
    });
  }

  async update(id: string, data: Partial<Upload>): Promise<void> {
    await this.uploadRepository.update(id, data);
  }

  async findAll(): Promise<Upload[]> {
    return this.uploadRepository.find({
      order: { created_at: 'DESC' },
    });
  }

  async clearAll(): Promise<void> {
    // Delete in order: products -> exchange_rates -> uploads
    // This respects foreign key constraints
    await this.productRepository.delete({});
    await this.exchangeRateRepository.delete({});
    await this.uploadRepository.delete({});
  }
}

