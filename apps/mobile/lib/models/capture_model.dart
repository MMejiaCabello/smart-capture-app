import 'dart:io';

class CaptureModel {
  final String id;
  final String filePath;
  final DateTime capturedAt;
  final DateTime? uploadedAt;
  final CaptureStatus status;
  final Map<String, dynamic>? metadata;

  CaptureModel({
    required this.id,
    required this.filePath,
    required this.capturedAt,
    this.uploadedAt,
    this.status = CaptureStatus.pending,
    this.metadata,
  });

  File get file => File(filePath);

  bool get isUploaded => uploadedAt != null;

  CaptureModel copyWith({
    String? id,
    String? filePath,
    DateTime? capturedAt,
    DateTime? uploadedAt,
    CaptureStatus? status,
    Map<String, dynamic>? metadata,
  }) {
    return CaptureModel(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      capturedAt: capturedAt ?? this.capturedAt,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      status: status ?? this.status,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'filePath': filePath,
      'capturedAt': capturedAt.toIso8601String(),
      'uploadedAt': uploadedAt?.toIso8601String(),
      'status': status.name,
      'metadata': metadata,
    };
  }

  factory CaptureModel.fromJson(Map<String, dynamic> json) {
    return CaptureModel(
      id: json['id'],
      filePath: json['filePath'],
      capturedAt: DateTime.parse(json['capturedAt']),
      uploadedAt: json['uploadedAt'] != null 
          ? DateTime.parse(json['uploadedAt']) 
          : null,
      status: CaptureStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => CaptureStatus.pending,
      ),
      metadata: json['metadata'],
    );
  }
}

enum CaptureStatus {
  pending,
  uploading,
  uploaded,
  processing,
  completed,
  failed,
}
