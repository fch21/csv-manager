import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Product } from './entities/product.entity';
import { GetProductsDto } from './dto/get-products.dto';
import { UpdateProductDto } from './dto/update-product.dto';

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

  async update(id: string, updateProductDto: UpdateProductDto): Promise<Product> {
    const product = await this.productRepository.findOne({ where: { id } });
    
    if (!product) {
      throw new NotFoundException(`Product with ID ${id} not found`);
    }

    Object.assign(product, updateProductDto);
    return this.productRepository.save(product);
  }

  async remove(id: string): Promise<void> {
    const result = await this.productRepository.delete(id);
    
    if (result.affected === 0) {
      throw new NotFoundException(`Product with ID ${id} not found`);
    }
  }

  async exportToCsv(query: GetProductsDto): Promise<string> {
    // Get all products with filters (no pagination for export)
    const { name, minPrice, maxPrice, expirationFrom, expirationTo, sortBy, sortOrder } = query;

    const queryBuilder = this.productRepository
      .createQueryBuilder('product')
      .leftJoinAndSelect('product.upload', 'upload')
      .leftJoinAndSelect('upload.exchange_rates', 'exchange_rates');

    // Apply filters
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
      queryBuilder.andWhere('product.expiration_date >= :from', { from: expirationFrom });
    }

    if (expirationTo) {
      queryBuilder.andWhere('product.expiration_date <= :to', { to: expirationTo });
    }

    // Apply sorting
    if (sortBy && sortOrder) {
      const orderDirection = sortOrder.toUpperCase() as 'ASC' | 'DESC';
      queryBuilder.orderBy(`product.${sortBy}`, orderDirection);
    }

    const products = await queryBuilder.getMany();

    // Collect all available currencies from exchange rates
    const allCurrencies = new Set<string>();
    products.forEach((product) => {
      product.upload?.exchange_rates?.forEach((rate) => {
        allCurrencies.add(rate.currency_code);
      });
    });

    // Sort currencies (USD first, then alphabetically)
    const sortedCurrencies = Array.from(allCurrencies).sort((a, b) => {
      if (a === 'USD') return -1;
      if (b === 'USD') return 1;
      return a.localeCompare(b);
    });

    // Generate CSV with all currencies using semicolon separator
    const headers = ['name', ...sortedCurrencies.map(c => `price (${c.toLowerCase()})`), 'expiration'];
    const csvRows = [headers.join(';')];

    products.forEach((product) => {
      try {
        // Validate product data before exporting
        if (!product.name || product.price === undefined || product.price === null || !product.expiration_date) {
          console.warn('Skipping invalid product in export:', product.id);
          return; // Skip this product
        }

        const priceInUsd = Number(product.price);
        if (isNaN(priceInUsd) || priceInUsd < 0) {
          console.warn('Skipping product with invalid price:', product.id);
          return; // Skip this product
        }

        const conversions = this.calculateConversions(
          priceInUsd,
          product.upload?.exchange_rates || [],
        );

        const prices = sortedCurrencies.map((currency) => {
          const price = conversions[currency] || priceInUsd;
          return `$${price.toFixed(2)}`; // Add $ prefix to match original format
        });

        // Format date as M/D/YYYY to match original format (avoid timezone issues)
        const dateStr = product.expiration_date.toString();
        let formattedDate: string;
        
        if (dateStr.includes('-')) {
          // ISO format: YYYY-MM-DD
          const [year, month, day] = dateStr.split('T')[0].split('-');
          formattedDate = `${parseInt(month)}/${parseInt(day)}/${year}`;
        } else {
          // Fallback: use Date object
          const date = new Date(product.expiration_date);
          formattedDate = `${date.getMonth() + 1}/${date.getDate()}/${date.getFullYear()}`;
        }

        // Escape name properly: wrap in quotes if contains semicolon, quotes, or newlines
        const escapedName = product.name.trim().replace(/"/g, '""');
        if (!escapedName) {
          console.warn('Skipping product with empty name:', product.id);
          return; // Skip this product
        }
        
        const needsQuotes = escapedName.includes(';') || escapedName.includes('"') || escapedName.includes('\n') || escapedName.includes(',');
        const safeName = needsQuotes ? `"${escapedName}"` : escapedName;

        const row = [
          safeName,
          ...prices,
          formattedDate,
        ];

        csvRows.push(row.join(';'));
      } catch (error) {
        console.error('Error exporting product:', product.id, error);
        // Skip this product and continue
      }
    });

    return csvRows.join('\n');
  }

  async getDashboardAnalytics() {
    // Total products
    const totalProducts = await this.productRepository.count();

    // Total uploads
    const totalUploads = await this.productRepository
      .createQueryBuilder('product')
      .select('COUNT(DISTINCT product.upload_id)', 'count')
      .getRawOne();

    // Average price
    const avgPrice = await this.productRepository
      .createQueryBuilder('product')
      .select('AVG(product.price)', 'average')
      .getRawOne();

    // Products expiring in 30 days
    const thirtyDaysFromNow = new Date();
    thirtyDaysFromNow.setDate(thirtyDaysFromNow.getDate() + 30);
    
    const productsExpiringSoon = await this.productRepository
      .createQueryBuilder('product')
      .where('product.expiration_date <= :date', { date: thirtyDaysFromNow })
      .andWhere('product.expiration_date >= :now', { now: new Date() })
      .getCount();

    // Upload history (last 7 days)
    const uploadHistory = await this.productRepository
      .createQueryBuilder('product')
      .leftJoin('product.upload', 'upload')
      .select("strftime('%Y-%m-%d', upload.created_at)", 'date')
      .addSelect('COUNT(DISTINCT upload.id)', 'count')
      .where('upload.created_at >= :sevenDaysAgo', {
        sevenDaysAgo: new Date(Date.now() - 7 * 24 * 60 * 60 * 1000),
      })
      .groupBy("strftime('%Y-%m-%d', upload.created_at)")
      .orderBy("strftime('%Y-%m-%d', upload.created_at)", 'ASC')
      .getRawMany();

    // Price distribution
    const priceRanges = [
      { min: 0, max: 50, label: '$0-50' },
      { min: 50, max: 100, label: '$50-100' },
      { min: 100, max: 200, label: '$100-200' },
      { min: 200, max: 500, label: '$200-500' },
      { min: 500, max: null, label: '$500+' },
    ];

    const priceDistribution = await Promise.all(
      priceRanges.map(async (range) => {
        const queryBuilder = this.productRepository
          .createQueryBuilder('product')
          .where('product.price >= :min', { min: range.min });

        // Only add max condition if it's not the last range
        if (range.max !== null) {
          queryBuilder.andWhere('product.price < :max', { max: range.max });
        }

        const count = await queryBuilder.getCount();

        return {
          range: range.label,
          count,
          percentage: totalProducts > 0 ? (count / totalProducts) * 100 : 0,
        };
      }),
    );

    return {
      totalProducts,
      totalUploads: parseInt(totalUploads?.count || '0'),
      averagePrice: parseFloat(avgPrice?.average || '0'),
      productsExpiringSoon,
      uploadHistory: uploadHistory.map((item) => ({
        date: item.date,
        count: parseInt(item.count),
      })),
      priceDistribution: priceDistribution.map((item) => ({
        range: item.range,
        count: item.count,
        percentage: parseFloat(item.percentage.toFixed(2)),
      })),
    };
  }
}

