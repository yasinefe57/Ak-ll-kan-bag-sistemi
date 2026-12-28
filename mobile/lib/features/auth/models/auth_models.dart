/// Kullanıcı rolleri (Backend UserRole ile birebir uyumlu).
enum AuthRole {
  donor('donor', 'Bağışçı'),
  patient('patient', 'Hasta / Yakını'),
  hospital('hospital', 'Hastane / Hekim'),
  admin('admin', 'Bakanlık / Komuta');

  const AuthRole(this.apiValue, this.label);

  final String apiValue;
  final String label;

  bool get isHospital => this == AuthRole.hospital;
  bool get isMinistry => this == AuthRole.admin;
  bool get isInstitutional => isHospital || isMinistry;

  static AuthRole fromApi(String? value) {
    final normalized = value?.trim().toLowerCase();
    if (normalized == 'ministry') {
      return AuthRole.admin;
    }
    for (final role in AuthRole.values) {
      if (role.apiValue == normalized) {
        return role;
      }
    }
    return AuthRole.donor;
  }
}

/// Giriş yapmış kullanıcı oturum bilgisi.
class AuthUser {
  const AuthUser({
    required this.email,
    required this.fullName,
    required this.role,
    required this.accessToken,
    this.bloodGroup,
    this.isOfflineSession = false,
    this.isEdevletVerified = false,
    this.maskedTckn,
    this.verificationBadgeLabel,
  });

  final String email;
  final String fullName;
  final AuthRole role;
  final String accessToken;
  final String? bloodGroup;
  final bool isOfflineSession;
  final bool isEdevletVerified;
  final String? maskedTckn;
  final String? verificationBadgeLabel;

  AuthUser copyWith({
    String? email,
    String? fullName,
    AuthRole? role,
    String? accessToken,
    String? bloodGroup,
    bool? isOfflineSession,
    bool? isEdevletVerified,
    String? maskedTckn,
    String? verificationBadgeLabel,
  }) {
    return AuthUser(
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      accessToken: accessToken ?? this.accessToken,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      isOfflineSession: isOfflineSession ?? this.isOfflineSession,
      isEdevletVerified: isEdevletVerified ?? this.isEdevletVerified,
      maskedTckn: maskedTckn ?? this.maskedTckn,
      verificationBadgeLabel:
          verificationBadgeLabel ?? this.verificationBadgeLabel,
    );
  }
}

/// Kimlik doğrulama ve kayıt hataları için sade Türkçe istisna.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
