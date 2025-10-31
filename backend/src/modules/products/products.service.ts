import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Product } from './entities/product.entity';
import { GetProductsDto } from './dto/get-products.dto';

@Injectable()
export class ProductsService {
  constructor(
    @InjectRepository(Product)
    private productRepository: Repository<Product>,
  ) {}

  async findAll(query: GetProductsDto) {
    const {
      name,
      minPrice,
      maxPrice,
      expirationFrom,
      expirationTo,
      sortBy = 'name',
      sortOrder = 'asc',
      page = 1,
      limit = 50,
    } = query;

    const queryBuilder = this.productRepository
      .createQueryBuilder('product')
      .leftJoinAndSelect('product.upload', 'upload')
      .leftJoinAndSelect('upload.exchange_rates', 'exchange_rates');

    // Filters
    if (name) {
      queryBuilder.andWhere('LOWER(product.name) LIKE LOWER(:name)', {
        name: `%${name}%`,
      });
    }

    if (minPrice !== undefined && minPrice !== null) {
      queryBuilder.andWhere('product.price >= :minPrice', { minPrice });
    }

    if (maxPrice !== undefined && maxPrice !== null) {
      queryBuilder.andWhere('product.price <= :maxPrice', { maxPrice });
    }

    if (expirationFrom) {
      queryBuilder.andWhere('product.expiration_date >= :from', {
        from: expirationFrom,
      });
    }

    if (expirationTo) {
      queryBuilder.andWhere('product.expiration_date <= :to', {
        to: expirationTo,
      });
    }

    // Sorting
    const orderDirection = sortOrder.toUpperCase() as 'ASC' | 'DESC';
    queryBuilder.orderBy(`product.${sortBy}`, orderDirection);

    // Pagination
    const skip = (page - 1) * limit;
    queryBuilder.skip(skip).take(limit);

    const [products, total] = await queryBuilder.getManyAndCount();

    // Add currency conversions
    const productsWithConversions = products.map((product) => ({
      id: product.id,
      name: product.name,
      price: Number(product.price),
      expiration_date: product.expiration_date,
      upload_id: product.upload_id,
      created_at: product.created_at,
      conversions: this.calculateConversions(
        Number(product.price),
        product.upload?.exchange_rates || [],
      ),
    }));

    return {
      data: productsWithConversions,
      meta: {
        total,
        page,
        limit,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  private calculateConversions(price: number, rates: any[]): Record<string, number> {
    const conversions: Record<string, number> = {};

    rates.forEach((rate) => {
      conversions[rate.currency_code] = Number((price * Number(rate.rate)).toFixed(2));
    });

    // If no rates available, at least return USD
    if (Object.keys(conversions).length === 0) {
      conversions['USD'] = price;
    }

    return conversions;
  }

  async findOne(id: string): Promise<Product | null> {
    return this.productRepository.findOne({
      where: { id },
      relations: ['upload', 'upload.exchange_rates'],
    });
  }
}

