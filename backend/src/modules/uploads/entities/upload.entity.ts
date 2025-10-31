import {
  Entity,
  Column,
  PrimaryGeneratedColumn,
  CreateDateColumn,
  UpdateDateColumn,
  OneToMany,
} from 'typeorm';
import { Product } from '../../products/entities/product.entity';
import { ExchangeRate } from '../../exchange-rates/entities/exchange-rate.entity';

@Entity('uploads')
export class Upload {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column()
  filename: string;

  @Column({
    type: 'varchar',
    length: 20,
    default: 'processing',
  })
  status: string;

  @Column({ type: 'int', default: 0 })
  total_rows: number;

  @Column({ type: 'int', default: 0 })
  processed_rows: number;

  @Column({ type: 'int', default: 0 })
  failed_rows: number;

  @Column({ type: 'text', nullable: true })
  error_message: string;

  @OneToMany(() => Product, (product) => product.upload)
  products: Product[];

  @OneToMany(() => ExchangeRate, (rate) => rate.upload)
  exchange_rates: ExchangeRate[];

  @CreateDateColumn()
  created_at: Date;

  @UpdateDateColumn()
  updated_at: Date;
}

