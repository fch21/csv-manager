class DashboardAnalytics {
  final int totalProducts;
  final int totalUploads;
  final double averagePrice;
  final int productsExpiringSoon;
  final List<UploadHistoryItem> uploadHistory;
  final List<PriceDistributionItem> priceDistribution;

  DashboardAnalytics({
    required this.totalProducts,
    required this.totalUploads,
    required this.averagePrice,
    required this.productsExpiringSoon,
    required this.uploadHistory,
    required this.priceDistribution,
  });

  factory DashboardAnalytics.fromJson(Map<String, dynamic> json) {
    return DashboardAnalytics(
      totalProducts: json['totalProducts'] ?? 0,
      totalUploads: json['totalUploads'] ?? 0,
      averagePrice: (json['averagePrice'] ?? 0).toDouble(),
      productsExpiringSoon: json['productsExpiringSoon'] ?? 0,
      uploadHistory: (json['uploadHistory'] as List<dynamic>?)
              ?.map((item) => UploadHistoryItem.fromJson(item))
              .toList() ??
          [],
      priceDistribution: (json['priceDistribution'] as List<dynamic>?)
              ?.map((item) => PriceDistributionItem.fromJson(item))
              .toList() ??
          [],
    );
  }
}

class UploadHistoryItem {
  final String date;
  final int count;

  UploadHistoryItem({
    required this.date,
    required this.count,
  });

  factory UploadHistoryItem.fromJson(Map<String, dynamic> json) {
    return UploadHistoryItem(
      date: json['date'] ?? '',
      count: json['count'] ?? 0,
    );
  }
}

class PriceDistributionItem {
  final String range;
  final int count;
  final double percentage;

  PriceDistributionItem({
    required this.range,
    required this.count,
    required this.percentage,
  });

  factory PriceDistributionItem.fromJson(Map<String, dynamic> json) {
    return PriceDistributionItem(
      range: json['range'] ?? '',
      count: json['count'] ?? 0,
      percentage: (json['percentage'] ?? 0).toDouble(),
    );
  }
}

