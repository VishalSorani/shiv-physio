import 'model_parsers.dart';

/// A photo or document attached to a treatment plan.
/// Stored as an element of the `treatment_plans.attachments` jsonb array.
class TreatmentPlanAttachment {
  static const String typeImage = 'image';
  static const String typeDocument = 'document';

  static const List<String> imageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'heic',
    'webp',
  ];
  static const List<String> documentExtensions = [
    'pdf',
    'ppt',
    'pptx',
    'doc',
    'docx',
  ];

  final String name;
  final String url;
  final String? storagePath;
  final String type; // image | document
  final String extension;
  final int? sizeBytes;
  final DateTime? uploadedAt;

  const TreatmentPlanAttachment({
    required this.name,
    required this.url,
    this.storagePath,
    required this.type,
    required this.extension,
    this.sizeBytes,
    this.uploadedAt,
  });

  bool get isImage => type == typeImage;

  static String typeForExtension(String extension) {
    return imageExtensions.contains(extension.toLowerCase())
        ? typeImage
        : typeDocument;
  }

  factory TreatmentPlanAttachment.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? '').toString();
    final extension =
        (json['extension'] ?? (name.contains('.') ? name.split('.').last : ''))
            .toString()
            .toLowerCase();
    return TreatmentPlanAttachment(
      name: name,
      url: (json['url'] ?? '').toString(),
      storagePath: ModelParsers.stringOrNull(json['storage_path']),
      type: (json['type'] ?? typeForExtension(extension)).toString(),
      extension: extension,
      sizeBytes: json['size_bytes'] != null
          ? int.tryParse(json['size_bytes'].toString())
          : null,
      uploadedAt: json['uploaded_at'] != null
          ? DateTime.tryParse(json['uploaded_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'url': url,
      'storage_path': storagePath,
      'type': type,
      'extension': extension,
      'size_bytes': sizeBytes,
      'uploaded_at': uploadedAt?.toUtc().toIso8601String(),
    };
  }

  static List<TreatmentPlanAttachment> listFromJson(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map(
          (e) => TreatmentPlanAttachment.fromJson(Map<String, dynamic>.from(e)),
        )
        .where((a) => a.url.isNotEmpty)
        .toList();
  }
}

/// A file picked on the device that has not been uploaded yet.
class PendingAttachment {
  final String path;
  final String name;
  final int sizeBytes;

  const PendingAttachment({
    required this.path,
    required this.name,
    required this.sizeBytes,
  });

  String get extension =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';

  bool get isImage =>
      TreatmentPlanAttachment.typeForExtension(extension) ==
      TreatmentPlanAttachment.typeImage;
}
