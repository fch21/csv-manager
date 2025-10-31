import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import '../config/api_config.dart';
import '../models/upload.dart';
import '../models/product.dart';
import '../models/analytics.dart';

class ApiService {
  final http.Client _client = http.Client();
  final Dio _dio = Dio();

  Future<String> uploadCsvWithProgress(
    PlatformFile file,
    Function(int sent, int total)? onProgress,
  ) async {
    try {
      FormData formData;
      
      // On web, use bytes. On other platforms, use path
      if (kIsWeb) {
        if (file.bytes != null) {
          formData = FormData.fromMap({
            'file': MultipartFile.fromBytes(
              file.bytes!,
              filename: file.name,
            ),
          });
        } else {
          throw Exception('File bytes not available');
        }
      } else {
        if (file.path != null) {
          formData = FormData.fromMap({
            'file': await MultipartFile.fromFile(file.path!, filename: file.name),
          });
        } else {
          throw Exception('File path not available');
        }
      }

      final response = await _dio.post(
        '${ApiConfig.baseUrl}/uploads',
        data: formData,
        options: Options(
          headers: {
            'Content-Type': 'multipart/form-data',
          },
          sendTimeout: Duration(seconds: 300), // 5 minutes for large files
          receiveTimeout: Duration(seconds: 60),
        ),
        onSendProgress: (sent, total) {
          if (onProgress != null) {
            onProgress(sent, total);
          }
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return response.data['uploadId'] as String;
      } else {
        throw Exception('Upload failed: ${response.data}');
      }
    } catch (e) {
      throw Exception('Upload error: $e');
    }
  }

  Future<String> uploadCsv(PlatformFile file) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/uploads'),
      );

      // On web, use bytes. On other platforms, use path
      if (kIsWeb) {
        if (file.bytes != null) {
          request.files.add(http.MultipartFile.fromBytes(
            'file',
            file.bytes!,
            filename: file.name,
          ));
        } else {
          throw Exception('File bytes not available');
        }
      } else {
        if (file.path != null) {
          request.files.add(await http.MultipartFile.fromPath('file', file.path!));
        } else {
          throw Exception('File path not available');
        }
      }

      var streamedResponse =
          await request.send().timeout(Duration(seconds: ApiConfig.timeoutSeconds));
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        var json = jsonDecode(response.body);
        return json['uploadId'] as String;
      } else {
        throw Exception('Upload failed: ${response.body}');
      }
    } catch (e) {
      throw Exception('Upload error: $e');
    }
  }

  Future<Upload> getUploadStatus(String uploadId) async {
    try {
      var response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/uploads/$uploadId'),
          )
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      if (response.statusCode == 200) {
        return Upload.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to get upload status: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error getting upload status: $e');
    }
  }

  Future<DashboardAnalytics> getDashboardAnalytics() async {
    try {
      var response = await _client
          .get(
            Uri.parse('${ApiConfig.baseUrl}/products/analytics/dashboard'),
          )
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      if (response.statusCode == 200) {
        return DashboardAnalytics.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to get analytics: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error getting analytics: $e');
    }
  }

  Future<String> uploadSampleCsv() async {
    try {
      var response = await _client
          .post(
            Uri.parse('${ApiConfig.baseUrl}/uploads/sample'),
          )
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      if (response.statusCode == 200 || response.statusCode == 201) {
        var json = jsonDecode(response.body);
        return json['uploadId'] as String;
      } else {
        throw Exception('Failed to upload sample: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error uploading sample: $e');
    }
  }

  Future<void> clearAllData() async {
    try {
      var response = await _client
          .delete(
            Uri.parse('${ApiConfig.baseUrl}/uploads/clear-all'),
          )
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      if (response.statusCode != 200) {
        throw Exception('Failed to clear data: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error clearing data: $e');
    }
  }

  Future<void> exportProducts({
    String? name,
    double? minPrice,
    double? maxPrice,
    DateTime? expirationFrom,
    DateTime? expirationTo,
    String sortBy = 'name',
    String sortOrder = 'asc',
    String currency = 'USD',
  }) async {
    try {
      var queryParams = <String, String>{
        'sortBy': sortBy,
        'sortOrder': sortOrder,
        'currency': currency,
      };

      if (name != null && name.isNotEmpty) {
        queryParams['name'] = name;
      }

      if (minPrice != null) {
        queryParams['minPrice'] = minPrice.toString();
      }

      if (maxPrice != null) {
        queryParams['maxPrice'] = maxPrice.toString();
      }

      if (expirationFrom != null) {
        queryParams['expirationFrom'] = expirationFrom.toIso8601String();
      }

      if (expirationTo != null) {
        queryParams['expirationTo'] = expirationTo.toIso8601String();
      }

      var uri = Uri.parse('${ApiConfig.baseUrl}/products/export/csv')
          .replace(queryParameters: queryParams);

      // Note: This will just return the CSV string
      // The actual download will be handled by the browser
      var response = await _client
          .get(uri)
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      if (response.statusCode != 200) {
        throw Exception('Failed to export products: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error exporting products: $e');
    }
  }

  Future<void> updateProduct(String id, Map<String, dynamic> updates) async {
    try {
      var response = await _client
          .patch(
            Uri.parse('${ApiConfig.baseUrl}/products/$id'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(updates),
          )
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      if (response.statusCode != 200) {
        throw Exception('Failed to update product: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error updating product: $e');
    }
  }

  Future<void> deleteProduct(String id) async {
    try {
      var response = await _client
          .delete(
            Uri.parse('${ApiConfig.baseUrl}/products/$id'),
          )
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      if (response.statusCode != 200) {
        throw Exception('Failed to delete product: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error deleting product: $e');
    }
  }

  Future<ProductsResponse> getProducts({
    String? name,
    double? minPrice,
    double? maxPrice,
    DateTime? expirationFrom,
    DateTime? expirationTo,
    String sortBy = 'name',
    String sortOrder = 'asc',
    int page = 1,
    int limit = 50,
  }) async {
    try {
      var queryParams = <String, String>{
        'sortBy': sortBy,
        'sortOrder': sortOrder,
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (name != null && name.isNotEmpty) {
        queryParams['name'] = name;
      }

      if (minPrice != null) {
        queryParams['minPrice'] = minPrice.toString();
      }

      if (maxPrice != null) {
        queryParams['maxPrice'] = maxPrice.toString();
      }

      if (expirationFrom != null) {
        queryParams['expirationFrom'] = expirationFrom.toIso8601String();
      }

      if (expirationTo != null) {
        queryParams['expirationTo'] = expirationTo.toIso8601String();
      }

      var uri = Uri.parse('${ApiConfig.baseUrl}/products')
          .replace(queryParameters: queryParams);

      var response = await _client
          .get(uri)
          .timeout(Duration(seconds: ApiConfig.timeoutSeconds));

      if (response.statusCode == 200) {
        return ProductsResponse.fromJson(jsonDecode(response.body));
      } else {
        throw Exception('Failed to get products: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error getting products: $e');
    }
  }

  void dispose() {
    _client.close();
  }
}

