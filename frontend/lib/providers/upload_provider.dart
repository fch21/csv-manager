import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import '../models/upload.dart';
import '../services/api_service.dart';

class UploadProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  Upload? _currentUpload;
  String? _currentUploadId;
  bool _isUploading = false;
  String? _error;
  Timer? _pollingTimer;

  Upload? get currentUpload => _currentUpload;
  String? get currentUploadId => _currentUploadId;
  bool get isUploading => _isUploading;
  String? get error => _error;

  Future<void> uploadFile(PlatformFile file) async {
    try {
      _isUploading = true;
      _error = null;
      notifyListeners();

      // Upload file
      final uploadId = await _apiService.uploadCsv(file);
      _currentUploadId = uploadId;

      // Start polling
      _startPolling(uploadId);
    } catch (e) {
      _error = e.toString();
      _isUploading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> fetchUploadStatus(String uploadId) async {
    try {
      final upload = await _apiService.getUploadStatus(uploadId);
      _currentUpload = upload;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  void updateCurrentUpload(Upload upload) {
    _currentUpload = upload;
    notifyListeners();
  }

  void _startPolling(String uploadId) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(Duration(seconds: 2), (timer) async {
      try {
        final upload = await _apiService.getUploadStatus(uploadId);
        _currentUpload = upload;
        notifyListeners();

        if (upload.isCompleted || upload.isFailed) {
          timer.cancel();
          _isUploading = false;
          
          if (upload.isFailed) {
            _error = upload.errorMessage ?? 'Upload failed';
          }
          
          notifyListeners();
        }
      } catch (e) {
        _error = e.toString();
        timer.cancel();
        _isUploading = false;
        notifyListeners();
      }
    });
  }

  void reset() {
    _pollingTimer?.cancel();
    _currentUpload = null;
    _currentUploadId = null;
    _isUploading = false;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }
}

