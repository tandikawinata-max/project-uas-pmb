/// Model data laporan infrastruktur jalan yang terhubung ke tabel `reports` di Supabase.
class Report {
  static const List<String> allowedCategories = [
    'road_damage',
    'sidewalk_hazard',
    'safety_facility',
  ];

  static const List<String> allowedSeverities = [
    'Ringan',
    'Sedang',
    'Bahaya',
  ];

  static const List<String> allowedStatuses = [
    'Menunggu',
    'Diproses',
    'Selesai',
  ];

  final String id;
  final String userId;
  final String title;
  final String description;
  final String category;
  final String severity;
  final String status;
  final String imageUrl;
  final String? proofImageUrl;
  final double latitude;
  final double longitude;
  final String? addressLabel;
  final String? cvSuggestedCategory;
  final bool isCvCorrected;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Report({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.category,
    required this.severity,
    this.status = 'Menunggu',
    required this.imageUrl,
    this.proofImageUrl,
    required this.latitude,
    required this.longitude,
    this.addressLabel,
    this.cvSuggestedCategory,
    this.isCvCorrected = false,
    this.createdAt,
    this.updatedAt,
  });

  factory Report.fromJson(Map<String, dynamic> json) {
    final dynamic correctedRaw = json['is_cv_corrected'];
    final bool corrected = correctedRaw == true || correctedRaw == 1;

    return Report(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'road_damage',
      severity: json['severity']?.toString() ?? 'Sedang',
      status: json['status']?.toString() ?? 'Menunggu',
      imageUrl: json['image_url']?.toString() ?? '',
      proofImageUrl: json['proof_image_url']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      addressLabel: json['address_label']?.toString(),
      cvSuggestedCategory: json['cv_suggested_category']?.toString(),
      isCvCorrected: corrected,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'category': category,
      'severity': severity,
      'status': status,
      'image_url': imageUrl,
      'proof_image_url': proofImageUrl,
      'latitude': latitude,
      'longitude': longitude,
      'address_label': addressLabel,
      'cv_suggested_category': cvSuggestedCategory,
      'is_cv_corrected': isCvCorrected,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  Report copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? category,
    String? severity,
    String? status,
    String? imageUrl,
    String? proofImageUrl,
    double? latitude,
    double? longitude,
    String? addressLabel,
    String? cvSuggestedCategory,
    bool? isCvCorrected,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Report(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      severity: severity ?? this.severity,
      status: status ?? this.status,
      imageUrl: imageUrl ?? this.imageUrl,
      proofImageUrl: proofImageUrl ?? this.proofImageUrl,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      addressLabel: addressLabel ?? this.addressLabel,
      cvSuggestedCategory: cvSuggestedCategory ?? this.cvSuggestedCategory,
      isCvCorrected: isCvCorrected ?? this.isCvCorrected,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
