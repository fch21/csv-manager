import { Controller, Get } from '@nestjs/common';

@Controller()
export class AppController {
  @Get()
  getApiInfo() {
    return {
      name: 'CSV Manager API',
      version: '1.0.0',
      status: 'running',
      description: 'Backend API for CSV file processing and product management',
      endpoints: {
        uploads: {
          'POST /api/uploads': 'Upload a CSV file',
          'POST /api/uploads/sample': 'Load sample data from data.csv',
          'GET /api/uploads/:id': 'Get upload status',
          'GET /api/uploads': 'List all uploads',
          'DELETE /api/uploads/clear-all': 'Clear all data',
        },
        products: {
          'GET /api/products': 'List products with filters and pagination',
          'GET /api/products/:id': 'Get single product',
          'GET /api/products/analytics/dashboard': 'Get dashboard analytics',
          'GET /api/products/export/csv': 'Export products to CSV',
          'PATCH /api/products/:id': 'Update a product',
          'DELETE /api/products/:id': 'Delete a product',
        },
      },
      features: [
        'CSV file upload and processing',
        'Multi-currency support (USD, EUR, GBP, JPY, BRL, CAD)',
        'Product filtering and sorting',
        'Real-time progress tracking',
        'Data validation and sanitization',
        'Export to CSV',
      ],
      database: 'SQLite',
      port: 3000,
    };
  }

  @Get('health')
  healthCheck() {
    return {
      status: 'healthy',
      timestamp: new Date().toISOString(),
    };
  }
}
