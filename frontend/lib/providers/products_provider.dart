import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../services/api_service.dart';

class ProductsProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<Product> _products = [];
  ProductsMeta? _meta;
  bool _isLoading = false;
  String? _error;

  // Filters
  String? _nameFilter;
  double? _minPriceFilter;
  double? _maxPriceFilter;
  DateTime? _expirationFromFilter;
  DateTime? _expirationToFilter;

  // Sorting
  String _sortBy = 'name';
  String _sortOrder = 'asc';

  // Pagination
  int _currentPage = 1;
  int _limit = 50;

  // Currency
  String _selectedCurrency = 'USD';

  // Getters
  List<Product> get products => _products;
  ProductsMeta? get meta => _meta;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get sortBy => _sortBy;
  String get sortOrder => _sortOrder;
  int get currentPage => _currentPage;
  String get selectedCurrency => _selectedCurrency;

  void setSelectedCurrency(String currency) {
    _selectedCurrency = currency;
    notifyListeners();
  }

  void setFilters({
    String? name,
    double? minPrice,
    double? maxPrice,
    DateTime? expirationFrom,
    DateTime? expirationTo,
  }) {
    _nameFilter = name;
    _minPriceFilter = minPrice;
    _maxPriceFilter = maxPrice;
    _expirationFromFilter = expirationFrom;
    _expirationToFilter = expirationTo;
    _currentPage = 1;
    loadProducts();
  }

  void setSorting(String sortBy) {
    if (_sortBy == sortBy) {
      _sortOrder = _sortOrder == 'asc' ? 'desc' : 'asc';
    } else {
      _sortBy = sortBy;
      _sortOrder = 'asc';
    }
    _currentPage = 1;
    loadProducts();
  }

  void setPage(int page) {
    _currentPage = page;
    loadProducts();
  }

  Future<void> loadProducts() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final response = await _apiService.getProducts(
        name: _nameFilter,
        minPrice: _minPriceFilter,
        maxPrice: _maxPriceFilter,
        expirationFrom: _expirationFromFilter,
        expirationTo: _expirationToFilter,
        sortBy: _sortBy,
        sortOrder: _sortOrder,
        page: _currentPage,
        limit: _limit,
      );

      _products = response.data;
      _meta = response.meta;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearFilters() {
    _nameFilter = null;
    _minPriceFilter = null;
    _maxPriceFilter = null;
    _expirationFromFilter = null;
    _expirationToFilter = null;
    _currentPage = 1;
    loadProducts();
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }
}

