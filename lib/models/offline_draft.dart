/// Model draft laporan offline yang disimpan pada tabel SQLite `offline_drafts`.
class OfflineDraft {
  static const List<String> allowedSyncStatuses = ['pending', 'failed'];

  final int? id;
  final String localImagePath;
  final String title;
  final String description;
  final String category;
  final String severity;
  final double latitude;
  final double longitude;
  final String? addressLabel;
  final String? cvSuggestedCategory;
  final bool isCvCorrected;
  final String syncStatus;
  final String? errorMessage;
  final DateTime createdAt;

  const OfflineDraft({
    this.id,
    required this.localImagePath,
    required this.title,
    required this.description,
    required this.category,
    required this.severity,
    required this.latitude,
    required this.longitude,
    this.addressLabel,
    this.cvSuggestedCategory,
    this.isCvCorrected = false,
    this.syncStatus = 'pending',
    this.errorMessage,
    required this.createdAt,
  });

  factory OfflineDraft.fromMap(Map<String, dynamic> map) {
    final dynamic correctedRaw = map['is_cv_corrected'];
    final bool corrected = correctedRaw == 1 || correctedRaw == true;

    return OfflineDraft(
      id: map['id'] is int ? map['id'] as int : int.tryParse('${map['id']}'),
      localImagePath: map['local_image_path']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      category: map['category']?.toString() ?? 'road_damage',
      severity: map['severity']?.toString() ?? 'Sedang',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      addressLabel: map['address_label']?.toString(),
      cvSuggestedCategory: map['cv_suggested_category']?.toString(),
      isCvCorrected: corrected,
      syncStatus: map['sync_status']?.toString() ?? 'pending',
      errorMessage: map['error_message']?.toString(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  factory OfflineDraft.fromJson(Map<String, dynamic> json) =>
      OfflineDraft.fromMap(json);

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'local_image_path': localImagePath,
      'title': title,
      'description': description,
      'category': category,
      'severity': severity,
      'latitude': latitude,
      'longitude': longitude,
      'address_label': addressLabel,
      'cv_suggested_category': cvSuggestedCategory,
      'is_cv_corrected': isCvCorrected ? 1 : 0,
      'sync_status': syncStatus,
      'error_message': errorMessage,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() => toMap();

  OfflineDraft copyWith({
    int? id,
    String? localImagePath,
    String? title,
    String? description,
    String? category,
    String? severity,
    double? latitude,
    double? longitude,
    String? addressLabel,
    String? cvSuggestedCategory,
    bool? isCvCorrected,
    String? syncStatus,
    String? errorMessage,
    DateTime? createdAt,
  }) {
    return OfflineDraft(
      id: id ?? this.id,
      localImagePath: localImagePath ?? this.localImagePath,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      addressLabel: addressLabel ?? this.addressLabel,
      cvSuggestedCategory: cvSuggestedCategory ?? this.cvSuggestedCategory,
      isCvCorrected: isCvCorrected ?? this.isCvCorrected,
      syncStatus: syncStatus ?? this.syncStatus,
      errorMessage: errorMessage ?? this.errorMessage,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
