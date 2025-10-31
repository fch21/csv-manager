class Upload {
  final String id;
  final String filename;
  final String status;
  final int totalRows;
  final int processedRows;
  final int failedRows;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;

  Upload({
    required this.id,
    required this.filename,
    required this.status,
    required this.totalRows,
    required this.processedRows,
    required this.failedRows,
    this.errorMessage,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Upload.fromJson(Map<String, dynamic> json) {
    return Upload(
      id: json['id'] as String,
      filename: json['filename'] as String,
      status: json['status'] as String,
      totalRows: json['totalRows'] as int? ?? 0,
      processedRows: json['processedRows'] as int? ?? 0,
      failedRows: json['failedRows'] as int? ?? 0,
      errorMessage: json['errorMessage'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  double get progress {
    if (totalRows == 0) return 0;
    return processedRows / totalRows;
  }

  bool get isProcessing => status == 'processing';
  bool get isCompleted => status == 'completed';
  bool get isFailed => status == 'failed';
}

