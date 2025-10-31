import {
  Entity,
  Column,
  PrimaryGeneratedColumn,
  CreateDateColumn,
  ManyToOne,
  JoinColumn,
} from 'typeorm';
import { Upload } from '../../uploads/entities/upload.entity';

@Entity('exchange_rates')
export class ExchangeRate {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ length: 3 })
  currency_code: string;

  @Column({ type: 'decimal', precision: 10, scale: 6 })
  rate: number;

  @ManyToOne(() => Upload, (upload) => upload.exchange_rates)
  @JoinColumn({ name: 'upload_id' })
  upload: Upload;

  @Column()
  upload_id: string;

  @CreateDateColumn()
  created_at: Date;
}

