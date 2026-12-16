/// Model data riwayat tindak lanjut petugas pada tabel `report_followups` di Supabase.
class ReportFollowup {
  final String id;
  final String reportId;
  final String petugasId;
  final String previousStatus;
  final String newStatus;
  final String note;
  final String? proofImageUrl;
  final DateTime? createdAt;

  const ReportFollowup({
    required this.id,
    required this.reportId,
    required this.petugasId,
    required this.previousStatus,
    required this.newStatus,
    required this.note,
    this.proofImageUrl,
    this.createdAt,
  });

  factory ReportFollowup.fromJson(Map<String, dynamic> json) {
    return ReportFollowup(
      id: json['id']?.toString() ?? '',
      reportId: json['report_id']?.toString() ?? '',
      petugasId: json['petugas_id']?.toString() ?? '',
      previousStatus: json['previous_status']?.toString() ?? 'Menunggu',
      newStatus: json['new_status']?.toString() ?? 'Diproses',
      note: json['note']?.toString() ?? '',
      proofImageUrl: json['proof_image_url']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'report_id': reportId,
      'petugas_id': petugasId,
      'previous_status': previousStatus,
      'new_status': newStatus,
      'note': note,
      'proof_image_url': proofImageUrl,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }

  ReportFollowup copyWith({
    String? id,
    String? reportId,
    String? petugasId,
    String? previousStatus,
    String? newStatus,
    String? note,
    String? proofImageUrl,
    DateTime? createdAt,
  }) {
    return ReportFollowup(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      petugasId: petugasId ?? this.petugasId,
      previousStatus: previousStatus ?? this.previousStatus,
      newStatus: newStatus ?? this.newStatus,
      note: note ?? this.note,
      proofImageUrl: proofImageUrl ?? this.proofImageUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
