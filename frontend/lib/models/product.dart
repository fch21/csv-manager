class Product {
  final String id;
  final String name;
  final double price;
  final DateTime expirationDate;
  final String uploadId;
  final DateTime createdAt;
  final Map<String, double> conversions;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.expirationDate,
    required this.uploadId,
    required this.createdAt,
    required this.conversions,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      expirationDate: DateTime.parse(json['expiration_date'] as String),
      uploadId: json['upload_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      conversions: (json['conversions'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      ),
    );
  }

  double getPrice(String currency) {
    return conversions[currency] ?? price;
  }
}

class ProductsResponse {
  final List<Product> data;
  final ProductsMeta meta;

  ProductsResponse({
    required this.data,
    required this.meta,
  });

  factory ProductsResponse.fromJson(Map<String, dynamic> json) {
    return ProductsResponse(
      data: (json['data'] as List)
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList(),
      meta: ProductsMeta.fromJson(json['meta'] as Map<String, dynamic>),
    );
  }
}

class ProductsMeta {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  ProductsMeta({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory ProductsMeta.fromJson(Map<String, dynamic> json) {
    return ProductsMeta(
      total: json['total'] as int,
      page: json['page'] as int,
      limit: json['limit'] as int,
      totalPages: json['totalPages'] as int,
    );
  }
}

