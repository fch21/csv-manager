import {
  Controller,
  Post,
  Get,
  Param,
  Delete,
  UseInterceptors,
  UploadedFile,
  BadRequestException,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { UploadsService } from './uploads.service';
import { CsvProcessor } from './processors/csv.processor';
import * as fs from 'fs';
import * as path from 'path';

@Controller('api/uploads')
export class UploadsController {
  constructor(
    private readonly uploadsService: UploadsService,
    private readonly csvProcessor: CsvProcessor,
  ) {}

  @Post()
  @UseInterceptors(FileInterceptor('file'))
  async uploadFile(@UploadedFile() file: Express.Multer.File) {
    console.log('📤 Upload received:', file.originalname, 'Size:', file.size);
    
    // Validate file
    if (!file || !file.originalname.endsWith('.csv')) {
      throw new BadRequestException('Invalid file format. Only CSV files are allowed.');
    }

    // Validate size (max 50MB)
    if (file.size > 50 * 1024 * 1024) {
      throw new BadRequestException('File too large. Maximum size is 50MB.');
    }

    // Check if file was saved
    if (!file.path) {
      throw new BadRequestException('File was not saved properly');
    }

    console.log('💾 File saved at:', file.path);

    // Count CSV rows
    const totalRows = await this.countCsvRows(file.path);
    console.log('📊 Total rows:', totalRows);

    // Create upload record
    const upload = await this.uploadsService.create({
      filename: file.originalname,
      status: 'processing',
      total_rows: totalRows,
    });
    console.log('✅ Upload record created:', upload.id);

    // Process CSV asynchronously (without queue)
    console.log('🚀 Starting CSV processing...');
    this.csvProcessor.processCsv({
      data: {
        uploadId: upload.id,
        filePath: file.path,
        totalRows: totalRows,
        isTemporary: true, // Uploaded files are temporary
      },
    } as any).catch((error) => {
      console.error('❌ CSV processing error:', error);
    });

    return {
      uploadId: upload.id,
      status: 'processing',
      filename: file.originalname,
      totalRows: totalRows,
    };
  }

  @Get(':id')
  async getUploadStatus(@Param('id') id: string) {
    const upload = await this.uploadsService.findOne(id);
    
    if (!upload) {
      throw new BadRequestException('Upload not found');
    }

    return {
      id: upload.id,
      filename: upload.filename,
      status: upload.status,
      totalRows: upload.total_rows,
      processedRows: upload.processed_rows,
      failedRows: upload.failed_rows,
      errorMessage: upload.error_message,
      createdAt: upload.created_at,
      updatedAt: upload.updated_at,
    };
  }

  @Get()
  async getAllUploads() {
    const uploads = await this.uploadsService.findAll();
    return uploads.map((upload) => ({
      id: upload.id,
      filename: upload.filename,
      status: upload.status,
      totalRows: upload.total_rows,
      processedRows: upload.processed_rows,
      failedRows: upload.failed_rows,
      createdAt: upload.created_at,
    }));
  }

  @Post('sample')
  async uploadSampleFile() {
    // Path to sample CSV in project root
    const sampleFilePath = path.join(__dirname, '..', '..', '..', '..', 'data.csv');
    
    console.log('📤 Loading sample file:', sampleFilePath);

    // Check if sample file exists
    if (!fs.existsSync(sampleFilePath)) {
      throw new BadRequestException('Sample file not found');
    }

    // Count CSV rows
    const totalRows = await this.countCsvRows(sampleFilePath);
    console.log('📊 Total rows in sample:', totalRows);

    // Create upload record
    const upload = await this.uploadsService.create({
      filename: 'data.csv (sample)',
      status: 'processing',
      total_rows: totalRows,
    });
    console.log('✅ Upload record created:', upload.id);

    // Process CSV asynchronously
    console.log('🚀 Starting sample CSV processing...');
    this.csvProcessor.processCsv({
      data: {
        uploadId: upload.id,
        filePath: sampleFilePath,
        totalRows: totalRows,
        isTemporary: false, // Sample file should NOT be deleted
      },
    } as any).catch((error) => {
      console.error('❌ Sample CSV processing error:', error);
    });

    return {
      uploadId: upload.id,
      status: 'processing',
      filename: 'data.csv (sample)',
      totalRows: totalRows,
    };
  }

  @Delete('clear-all')
  async clearAllData() {
    console.log('🗑️ Clearing all data...');
    
    try {
      await this.uploadsService.clearAll();
      console.log('✅ All data cleared successfully');
      
      return {
        success: true,
        message: 'All data cleared successfully',
      };
    } catch (error) {
      console.error('❌ Error clearing data:', error);
      throw new BadRequestException('Failed to clear data');
    }
  }

  private async countCsvRows(filePath: string): Promise<number> {
    return new Promise((resolve, reject) => {
      let lineCount = 0;
      const stream = fs.createReadStream(filePath);

      stream.on('data', (chunk) => {
        // Count newline characters in the chunk
        for (let i = 0; i < chunk.length; i++) {
          if (chunk[i] === 10) { // ASCII code for \n
            lineCount++;
          }
        }
      });

      stream.on('end', () => {
        // lineCount is the number of \n characters
        // The file structure is: header\ndata1\ndata2\n...dataN or dataN (last line may not have \n)
        // So we don't subtract anything - the CSV parser will skip the header automatically
        resolve(lineCount);
      });

      stream.on('error', reject);
    });
  }
}

