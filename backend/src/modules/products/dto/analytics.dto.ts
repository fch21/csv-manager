export interface DashboardAnalytics {
  totalProducts: number;
  totalUploads: number;
  averagePrice: number;
  productsExpiringSoon: number;
  uploadHistory: UploadHistoryItem[];
  priceDistribution: PriceDistributionItem[];
}

export interface UploadHistoryItem {
  date: string;
  count: number;
}

export interface PriceDistributionItem {
  range: string;
  count: number;
  percentage: number;
}

