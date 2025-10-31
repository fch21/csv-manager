import {
  Entity,
  Column,
  PrimaryGeneratedColumn,
  CreateDateColumn,
  ManyToOne,
  JoinColumn,
  Index,
} from 'typeorm';
import { Upload } from '../../uploads/entities/upload.entity';

@Entity('products')
@Index(['name'])
@Index(['price'])
@Index(['expiration_date'])
@Index(['upload_id'])
export class Product {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ type: 'text' })
  name: string;

  @Column({ type: 'decimal', precision: 10, scale: 2 })
  price: number;

  @Column({ type: 'date' })
  expiration_date: Date;

  @ManyToOne(() => Upload, (upload) => upload.products)
  @JoinColumn({ name: 'upload_id' })
  upload: Upload;

  @Column()
  upload_id: string;

  @CreateDateColumn()
  created_at: Date;
}

