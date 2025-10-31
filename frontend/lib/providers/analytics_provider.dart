import 'package:flutter/foundation.dart';
import '../models/analytics.dart';
import '../services/api_service.dart';

class AnalyticsProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  DashboardAnalytics? _analytics;
  bool _isLoading = false;
  String? _error;

  DashboardAnalytics? get analytics => _analytics;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadAnalytics() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _analytics = await _apiService.getDashboardAnalytics();
      _error = null;
    } catch (e) {
      _error = e.toString();
      _analytics = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void refresh() {
    loadAnalytics();
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }
}

