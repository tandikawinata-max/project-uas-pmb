/// Model data profil pengguna yang terhubung ke tabel `profiles` di Supabase.
class UserProfile {
  static const List<String> allowedRoles = ['Pelapor', 'Petugas'];

  final String id;
  final String fullName;
  final String email;
  final String role;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.role = 'Pelapor',
    this.createdAt,
    this.updatedAt,
  });

  bool get isPetugas => role.trim().toLowerCase() == 'petugas';

  /// Menormalkan nilai peran ke salah satu nilai CHECK constraint PostgreSQL.
  static String normalizeRole(String? rawRole) {
    final normalized = (rawRole ?? '').trim().toLowerCase();
    return normalized == 'petugas' ? 'Petugas' : 'Pelapor';
  }

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    String fallbackEmail = '',
  }) {
    final rawName = (json['full_name'] ?? json['name'] ?? '').toString().trim();
    final rawEmail = (json['email'] ?? '').toString().trim();

    return UserProfile(
      id: json['id']?.toString() ?? '',
      fullName: rawName.isNotEmpty ? rawName : 'Pengguna',
      email: rawEmail.isNotEmpty ? rawEmail : fallbackEmail.trim(),
      role: normalizeRole(json['role']?.toString()),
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
      'full_name': fullName,
      'email': email,
      'role': role,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? id,
    String? fullName,
    String? email,
    String? role,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
