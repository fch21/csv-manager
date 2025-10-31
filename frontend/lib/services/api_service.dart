import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import '../config/api_config.dart';
import '../models/upload.dart';
import '../models/product.dart';

class ApiService {
  final http.Client _client = http.Client();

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

