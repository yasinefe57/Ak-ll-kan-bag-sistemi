/// Kullanıcı rolleri.
enum UserRole {
  donor('donor', 'Bağışçı'),
  hospital('hospital', 'Hastane');

  const UserRole(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

/// Kan grupları (statik önbellekli liste).
const List<String> kBloodTypes = [
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  '0+',
  '0-',
];

/// Kimlik doğrulama durumu.
class AuthState {
  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  final bool isAuthenticated;
  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    String? errorMessage,
    String? successMessage,
    bool clearMessages = false,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearMessages ? null : (successMessage ?? this.successMessage),
    );
  }
}
