import { Controller, Get, Query, Param, Res, HttpStatus, Patch, Delete, Body } from '@nestjs/common';
import type { Response } from 'express';
import { ProductsService } from './products.service';
import { GetProductsDto } from './dto/get-products.dto';
import { UpdateProductDto } from './dto/update-product.dto';

@Controller('api/products')
export class ProductsController {
  constructor(private readonly productsService: ProductsService) {}

  @Get('analytics/dashboard')
  async getDashboardAnalytics() {
    return this.productsService.getDashboardAnalytics();
  }

  @Get()
  async findAll(@Query() query: GetProductsDto) {
    return this.productsService.findAll(query);
  }

  @Get('export/csv')
  async exportCsv(
    @Query() query: GetProductsDto,
    @Query('currency') currency: string = 'USD',
    @Res() res: Response,
  ) {
    const csvData = await this.productsService.exportToCsv(query, currency);
    
    res.setHeader('Content-Type', 'text/csv');
    res.setHeader('Content-Disposition', 'attachment; filename=products.csv');
    res.status(HttpStatus.OK).send(csvData);
  }

  @Get(':id')
  async findOne(@Param('id') id: string) {
    return this.productsService.findOne(id);
  }

  @Patch(':id')
  async update(@Param('id') id: string, @Body() updateProductDto: UpdateProductDto) {
    return this.productsService.update(id, updateProductDto);
  }

  @Delete(':id')
  async remove(@Param('id') id: string) {
    await this.productsService.remove(id);
    return { success: true, message: 'Product deleted successfully' };
  }
}

