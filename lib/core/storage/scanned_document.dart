import 'package:flutter/foundation.dart';

/// Immutable record of a locally archived scanned PDF document.
@immutable
class ScannedDocument {
  const ScannedDocument({
    required this.id,
    required this.title,
    required this.pdfPath,
    this.thumbnailPath,
    required this.pageCount,
    required this.createdAt,
    required this.updatedAt,
    this.exportedUri,
  });

  final String id;
  final String title;
  final String pdfPath;
  final String? thumbnailPath;
  final int pageCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? exportedUri;

  ScannedDocument copyWith({
    String? id,
    String? title,
    String? pdfPath,
    String? thumbnailPath,
    int? pageCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? exportedUri,
    bool clearExportedUri = false,
  }) {
    return ScannedDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      pdfPath: pdfPath ?? this.pdfPath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      pageCount: pageCount ?? this.pageCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      exportedUri: clearExportedUri ? null : (exportedUri ?? this.exportedUri),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'pdf_path': pdfPath,
        'thumbnail_path': thumbnailPath,
        'page_count': pageCount,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'exported_uri': exportedUri,
      };

  factory ScannedDocument.fromMap(Map<String, Object?> map) {
    return ScannedDocument(
      id: map['id']! as String,
      title: map['title']! as String,
      pdfPath: map['pdf_path']! as String,
      thumbnailPath: map['thumbnail_path'] as String?,
      pageCount: (map['page_count'] as int?) ?? 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']! as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']! as int),
      exportedUri: map['exported_uri'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScannedDocument &&
          id == other.id &&
          title == other.title &&
          pdfPath == other.pdfPath &&
          thumbnailPath == other.thumbnailPath &&
          pageCount == other.pageCount &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          exportedUri == other.exportedUri;

  @override
  int get hashCode => Object.hash(
        id,
        title,
        pdfPath,
        thumbnailPath,
        pageCount,
        createdAt,
        updatedAt,
        exportedUri,
      );
}
