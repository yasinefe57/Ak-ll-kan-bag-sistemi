import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/app_security_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../eligibility/models/medical_eligibility.dart';
import '../../eligibility/providers/eligibility_provider.dart';
import '../../health_record/presentation/offline_emergency_card_page.dart';
import '../../health_record/providers/offline_emergency_card_provider.dart';
import '../../health_record/services/offline_emergency_card_store.dart';
import '../../ministry/widgets/crisis_mode_banner.dart';
import '../models/auth_models.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_art.dart';
import '../widgets/edevlet_login_sheet.dart';

enum _AuthMode { login, register }

const _bloodGroups = <String>[
  '0+',
  '0-',
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
];

const _selectableRoles = <({AuthRole role, IconData icon})>[
  (role: AuthRole.donor, icon: Icons.volunteer_activism_outlined),
  (role: AuthRole.patient, icon: Icons.favorite_border_rounded),
  (role: AuthRole.hospital, icon: Icons.local_hospital_outlined),
];

/// Kullanıcı girişi (Giriş Yap) ve yeni üyelik (Üye Ol) ekranı.
class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _loginFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();

  _AuthMode _mode = _AuthMode.login;

  // Giriş alanları (boş başlar; kullanıcı kendi bilgilerini girer)
  final _loginEmailCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();
  bool _obscureLoginPassword = true;

  // Üye olma alanları
  final _regNameCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();
  final _regPasswordCtrl = TextEditingController();
  final _regConfirmCtrl = TextEditingController();
  final _regAgeCtrl = TextEditingController();
  final _regWeightCtrl = TextEditingController();
  bool _obscureRegPassword = true;
  bool _obscureRegConfirm = true;
  AuthRole _selectedRole = AuthRole.donor;
  String _selectedBloodGroup = 'A+';
  bool _isFemale = false;
  final Set<String> _selectedChronicIds = {};
  bool _kvkkAccepted = false;
  bool _showKvkkWarning = false;

  @override
  void dispose() {
    _loginEmailCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _regNameCtrl.dispose();
    _regEmailCtrl.dispose();
    _regPasswordCtrl.dispose();
    _regConfirmCtrl.dispose();
    _regAgeCtrl.dispose();
    _regWeightCtrl.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode) return;
    ref.read(authProvider.notifier).clearMessages();
    setState(() {
      _mode = mode;
      _showKvkkWarning = false;
    });
  }

  String? _validateEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'E-posta adresi zorunludur.';
    final parts = v.split('@');
    if (parts.length != 2 || parts.first.isEmpty || !parts.last.contains('.')) {
      return 'Geçerli bir e-posta adresi giriniz.';
    }
    return null;
  }

  Future<void> _submitLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;
    await ref.read(authProvider.notifier).login(
          email: _loginEmailCtrl.text,
          password: _loginPasswordCtrl.text,
        );
  }

  Future<void> _submitRegister() async {
    final formValid = _registerFormKey.currentState!.validate();
    if (!_kvkkAccepted) {
      setState(() => _showKvkkWarning = true);
      return;
    }
    if (!formValid) return;

    final includeBloodGroup = _selectedRole != AuthRole.hospital;
    final success = await ref.read(authProvider.notifier).register(
          fullName: _regNameCtrl.text,
          email: _regEmailCtrl.text,
          password: _regPasswordCtrl.text,
          role: _selectedRole,
          bloodGroup: includeBloodGroup ? _selectedBloodGroup : null,
        );
    if (success && _selectedRole == AuthRole.donor) {
      final parsedAge = int.tryParse(_regAgeCtrl.text.trim()) ?? 25;
      final parsedWeight = double.tryParse(
            _regWeightCtrl.text.trim().replaceAll(',', '.'),
          ) ??
          70;
      ref.read(medicalEligibilityProvider.notifier).updateFromRegistration(
            age: parsedAge,
            weightKg: parsedWeight,
            isFemale: _isFemale,
            chronicConditionIds: _selectedChronicIds,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final savedOfflineCard = ref.watch(offlineEmergencyCardProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F4F8),
      body: SafeArea(
        child: Column(
          children: [
            const CrisisModeBanner(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 960;
                  if (isWide) {
                    return Row(
                      children: [
                        const Expanded(
                          flex: 5,
                          child: _BrandShowcasePanel(),
                        ),
                        Expanded(
                          flex: 6,
                          child: CustomPaint(
                            painter: const AuthRightMeshPainter(),
                            child: Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xl,
                                  vertical: AppSpacing.lg,
                                ),
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 480),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _authCard(authState, isWide: true),
                                      if (savedOfflineCard != null) ...[
                                        const SizedBox(
                                            height: AppSpacing.sm + 4),
                                        _OfflineCardQuickAccessTile(
                                          card: savedOfflineCard,
                                          onTap: () => Navigator.of(context)
                                              .push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  OfflineEmergencyCardPage(
                                                card: savedOfflineCard,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (AppSecurityConfig.isDemoModeEnabled) ...[
                                        const SizedBox(height: AppSpacing.sm + 4),
                                        _DemoRoleQuickBar(
                                          onSelect: (role) => ref
                                              .read(authProvider.notifier)
                                              .switchDemoRole(role),
                                        ),
                                      ],
                                      const SizedBox(height: AppSpacing.sm + 4),
                                      const _SecurityTrustNote(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  return CustomPaint(
                    painter: const AuthRightMeshPainter(),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const _CompactBrandBanner(),
                              const SizedBox(height: AppSpacing.md),
                              _authCard(authState, isWide: false),
                              if (savedOfflineCard != null) ...[
                                const SizedBox(height: AppSpacing.sm + 4),
                                _OfflineCardQuickAccessTile(
                                  card: savedOfflineCard,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => OfflineEmergencyCardPage(
                                        card: savedOfflineCard,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              if (AppSecurityConfig.isDemoModeEnabled) ...[
                                const SizedBox(height: AppSpacing.sm + 4),
                                _DemoRoleQuickBar(
                                  onSelect: (role) => ref
                                      .read(authProvider.notifier)
                                      .switchDemoRole(role),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.sm + 4),
                              const _SecurityTrustNote(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _authCard(AuthState authState, {required bool isWide}) {
    final isLogin = _mode == _AuthMode.login;
    final compact = MediaQuery.sizeOf(context).width < 400;

    return Container(
      padding: EdgeInsets.all(compact ? 18 : 28),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFEFE6EA)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x143D0A14),
            blurRadius: 36,
            offset: Offset(0, 14),
          ),
          BoxShadow(
            color: Color(0x0A1E293B),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _modeSwitcher(),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEE),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isLogin
                      ? Icons.water_drop_rounded
                      : Icons.person_add_alt_1_rounded,
                  color: AppTheme.primaryRed,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isLogin ? 'Hesabınıza Giriş Yapın' : 'Yeni Hesap Oluşturun',
                      style: TextStyle(
                        fontSize: compact ? 19 : 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isLogin
                          ? 'Acil kan çağrıları ve bağış panelinize ulaşın.'
                          : 'Birkaç saniyede üye olun, hayat kurtarmaya katılın.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (authState.errorMessage != null) ...[
            _StatusBanner(
              message: authState.errorMessage!,
              isError: true,
            ),
            const SizedBox(height: AppSpacing.md),
          ] else if (authState.infoMessage != null) ...[
            _StatusBanner(
              message: authState.infoMessage!,
              isError: false,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: isLogin
                ? _buildLoginForm(authState.isLoading)
                : _buildRegisterForm(authState.isLoading),
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 20, color: Color(0xFFF0E9EC)),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                isLogin ? 'Hesabınız yok mu?' : 'Zaten hesabınız var mı?',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              TextButton(
                onPressed: authState.isLoading
                    ? null
                    : () => _switchMode(
                          isLogin ? _AuthMode.register : _AuthMode.login,
                        ),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouchTarget,
                    AppSpacing.minTouchTarget,
                  ),
                ),
                child: Text(
                  isLogin ? 'Üye Ol' : 'Giriş Yap',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeSwitcher() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFFF4EFF3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeTabButton(
              label: 'Giriş Yap',
              icon: Icons.login_rounded,
              selected: _mode == _AuthMode.login,
              onTap: () => _switchMode(_AuthMode.login),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _ModeTabButton(
              label: 'Üye Ol',
              icon: Icons.person_add_outlined,
              selected: _mode == _AuthMode.register,
              onTap: () => _switchMode(_AuthMode.register),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _modernInput({
    required String label,
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hintText,
      filled: true,
      fillColor: const Color(0xFFFAF8FB),
      prefixIcon: Icon(icon, size: 20, color: AppTheme.slateMuted),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE7DFE5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE7DFE5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.primaryRed, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.primaryRedDark),
      ),
    );
  }

  Widget _buildLoginForm(bool isLoading) {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('login_email_field'),
            controller: _loginEmailCtrl,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: _modernInput(
              label: 'E-posta Adresi',
              hintText: 'ornek@eposta.com',
              icon: Icons.email_outlined,
            ),
            validator: _validateEmail,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const Key('login_password_field'),
            controller: _loginPasswordCtrl,
            obscureText: _obscureLoginPassword,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!isLoading) _submitLogin();
            },
            decoration: _modernInput(
              label: 'Parola',
              hintText: 'Parolanızı girin',
              icon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                tooltip: _obscureLoginPassword
                    ? 'Parolayı göster'
                    : 'Parolayı gizle',
                onPressed: () => setState(
                  () => _obscureLoginPassword = !_obscureLoginPassword,
                ),
                icon: Icon(
                  _obscureLoginPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
              ),
            ),
            validator: (value) {
              if ((value ?? '').isEmpty) {
                return 'Parola alanı boş bırakılamaz.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          _GradientSubmitButton(
            key: const Key('login_submit_button'),
            label: 'Giriş Yap',
            icon: Icons.arrow_forward_rounded,
            isLoading: isLoading,
            onPressed: isLoading ? null : _submitLogin,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Expanded(child: Divider(color: Color(0xFFE7DFE5))),
              Flexible(
                flex: 0,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'veya',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ),
              const Expanded(child: Divider(color: Color(0xFFE7DFE5))),
            ],
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          OutlinedButton(
            key: const Key('edevlet_login_button'),
            onPressed: isLoading
                ? null
                : () => showEdevletLoginSheet(context, ref),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              foregroundColor: AppTheme.primaryRed,
              backgroundColor: const Color(0xFFFEF6F7),
              side: const BorderSide(color: AppTheme.primaryRed, width: 1.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.verified_user_outlined, size: 20),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'e-Devlet / e-Nabız ile Giriş (Simülasyon)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm(bool isLoading) {
    final showBloodGroup = _selectedRole != AuthRole.hospital;

    return Form(
      key: _registerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hesap Türü — dokunmatik kart seçici
          const Text(
            'Hesap Türü',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (var i = 0; i < _selectableRoles.length; i++)
                if (AppSecurityConfig.isDemoModeEnabled ||
                    _selectableRoles[i].role != AuthRole.hospital) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _RoleSelectChip(
                      role: _selectableRoles[i].role,
                      icon: _selectableRoles[i].icon,
                      selected: _selectedRole == _selectableRoles[i].role,
                      onTap: isLoading
                          ? null
                          : () => setState(
                                () => _selectedRole = _selectableRoles[i].role,
                              ),
                    ),
                  ),
                ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const Key('register_name_field'),
            controller: _regNameCtrl,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            textInputAction: TextInputAction.next,
            decoration: _modernInput(
              label: _selectedRole == AuthRole.hospital
                  ? 'Hastane / Kurum Adı'
                  : 'Ad Soyad',
              hintText: _selectedRole == AuthRole.hospital
                  ? 'Örn. Kadıköy Devlet Hastanesi'
                  : 'Örn. Ayşe Demir',
              icon: _selectedRole == AuthRole.hospital
                  ? Icons.local_hospital_outlined
                  : Icons.person_outline_rounded,
            ),
            validator: (value) {
              if ((value ?? '').trim().length < 2) {
                return 'En az 2 karakter giriniz.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const Key('register_email_field'),
            controller: _regEmailCtrl,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: _modernInput(
              label: 'E-posta Adresi',
              hintText: 'ornek@eposta.com',
              icon: Icons.email_outlined,
            ),
            validator: _validateEmail,
          ),
          if (showBloodGroup) ...[
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Kan Grubunuz',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final bg in _bloodGroups)
                  _BloodGroupPill(
                    label: bg,
                    selected: _selectedBloodGroup == bg,
                    onTap: isLoading
                        ? null
                        : () => setState(() => _selectedBloodGroup = bg),
                  ),
              ],
            ),
          ],
          if (_selectedRole == AuthRole.donor) ...[
            const SizedBox(height: AppSpacing.md),
            _buildDonorMedicalSection(isLoading),
          ],
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const Key('register_password_field'),
            controller: _regPasswordCtrl,
            obscureText: _obscureRegPassword,
            textInputAction: TextInputAction.next,
            decoration: _modernInput(
              label: 'Parola',
              hintText: 'En az 8 karakter',
              icon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                tooltip: _obscureRegPassword
                    ? 'Parolayı göster'
                    : 'Parolayı gizle',
                onPressed: () => setState(
                  () => _obscureRegPassword = !_obscureRegPassword,
                ),
                icon: Icon(
                  _obscureRegPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
              ),
            ),
            validator: (value) {
              if ((value ?? '').length < 8) {
                return 'Parola en az 8 karakter olmalıdır.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const Key('register_confirm_password_field'),
            controller: _regConfirmCtrl,
            obscureText: _obscureRegConfirm,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!isLoading) _submitRegister();
            },
            decoration: _modernInput(
              label: 'Parola Tekrar',
              hintText: 'Parolanızı tekrar girin',
              icon: Icons.lock_reset_rounded,
              suffixIcon: IconButton(
                tooltip: _obscureRegConfirm
                    ? 'Parolayı göster'
                    : 'Parolayı gizle',
                onPressed: () => setState(
                  () => _obscureRegConfirm = !_obscureRegConfirm,
                ),
                icon: Icon(
                  _obscureRegConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                ),
              ),
            ),
            validator: (value) {
              if (value != _regPasswordCtrl.text) {
                return 'Parolalar birbiriyle eşleşmiyor.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFAF8FB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _showKvkkWarning
                    ? AppTheme.primaryRedDark
                    : const Color(0xFFEDE6EB),
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: isLoading
                  ? null
                  : () => setState(() {
                        _kvkkAccepted = !_kvkkAccepted;
                        if (_kvkkAccepted) _showKvkkWarning = false;
                      }),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 12, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: AppSpacing.minTouchTarget,
                      height: AppSpacing.minTouchTarget,
                      child: Checkbox(
                        key: const Key('register_kvkk_checkbox'),
                        value: _kvkkAccepted,
                        activeColor: AppTheme.primaryRed,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        onChanged: isLoading
                            ? null
                            : (checked) => setState(() {
                                  _kvkkAccepted = checked ?? false;
                                  if (_kvkkAccepted) _showKvkkWarning = false;
                                }),
                      ),
                    ),
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(top: 10, bottom: 6),
                        child: Text(
                          'KVKK kapsamında iletişim bilgilerimin yalnızca onayladığım '
                          'acil bağış süreçlerinde paylaşılmasını kabul ediyorum.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.slateMuted,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_showKvkkWarning)
            const Padding(
              padding: EdgeInsets.only(left: 12, top: 6),
              child: Text(
                'Devam etmek için KVKK onay kutusunu işaretlemelisiniz.',
                style: TextStyle(
                  color: AppTheme.primaryRedDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          _GradientSubmitButton(
            key: const Key('register_submit_button'),
            label: 'Üye Ol ve Giriş Yap',
            icon: Icons.volunteer_activism_rounded,
            isLoading: isLoading,
            onPressed: isLoading ? null : _submitRegister,
          ),
        ],
      ),
    );
  }

  Widget _buildDonorMedicalSection(bool isLoading) {
    final draft = MedicalScreeningProfile(
      age: int.tryParse(_regAgeCtrl.text.trim()),
      weightKg: double.tryParse(_regWeightCtrl.text.trim().replaceAll(',', '.')),
      isFemale: _isFemale,
      chronicConditionIds: _selectedChronicIds,
      isScreened: true,
    );
    final eval = draft.evaluate();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: eval.canDonate
              ? const Color(0xFFE7DFE5)
              : const Color(0xFFF5B7BF),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.medical_services_outlined,
                size: 18,
                color: AppTheme.primaryRed,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tıbbi Uygunluk & Kronik Hastalık Beyanı',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkNavy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Güvenli kan bağışı için temel sağlık kriterlerini ve varsa kronik hastalıklarınızı belirtin.',
            style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('register_age_field'),
                  controller: _regAgeCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: _modernInput(
                    label: 'Yaş',
                    hintText: '18-65',
                    icon: Icons.cake_outlined,
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) return null;
                    final n = int.tryParse(v!.trim());
                    if (n == null || n < 1 || n > 120) {
                      return 'Geçerli yaş girin';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  key: const Key('register_weight_field'),
                  controller: _regWeightCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: _modernInput(
                    label: 'Kilo (kg)',
                    hintText: '50+',
                    icon: Icons.monitor_weight_outlined,
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) return null;
                    final n = double.tryParse(v!.trim().replaceAll(',', '.'));
                    if (n == null || n < 20 || n > 250) {
                      return 'Geçerli kilo girin';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Erkek (90 gün)'),
                selected: !_isFemale,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: !_isFemale ? Colors.white : AppTheme.darkNavy,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                onSelected:
                    isLoading ? null : (_) => setState(() => _isFemale = false),
              ),
              ChoiceChip(
                label: const Text('Kadın (120 gün)'),
                selected: _isFemale,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: _isFemale ? Colors.white : AppTheme.darkNavy,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                onSelected:
                    isLoading ? null : (_) => setState(() => _isFemale = true),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Varsa kronik / bulaşıcı hastalıklarınızı seçin:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final cond in kChronicConditions)
                FilterChip(
                  label: Text(
                    cond.title,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _selectedChronicIds.contains(cond.id)
                          ? Colors.white
                          : AppTheme.darkNavy,
                    ),
                  ),
                  selected: _selectedChronicIds.contains(cond.id),
                  selectedColor: AppTheme.primaryRedDark,
                  checkmarkColor: Colors.white,
                  onSelected: isLoading
                      ? null
                      : (selected) => setState(() {
                            if (selected) {
                              _selectedChronicIds.add(cond.id);
                            } else {
                              _selectedChronicIds.remove(cond.id);
                            }
                          }),
                ),
            ],
          ),
          if (!eval.canDonate) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFDECEE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF5B7BF)),
              ),
              child: Text(
                'Uyarı (${eval.status.label}): ${eval.reasons.first} '
                'Hesabınızı oluşturabilirsiniz ancak tıbbi engel nedeniyle kan bağışı onayı verilemez.',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryRedDark,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: selected
            ? const LinearGradient(
                colors: [Color(0xFFD91432), Color(0xFFA80B24)],
              )
            : null,
        color: selected ? null : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected
            ? const [
                BoxShadow(
                  color: Color(0x33C8102E),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: AppSpacing.minTouchTarget,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : AppTheme.slateMuted,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? Colors.white : AppTheme.darkNavy,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleSelectChip extends StatelessWidget {
  const _RoleSelectChip({
    required this.role,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final AuthRole role;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFDECEE) : const Color(0xFFFAF8FB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppTheme.primaryRed : const Color(0xFFE7DFE5),
          width: selected ? 1.8 : 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? AppTheme.primaryRed : AppTheme.slateMuted,
                ),
                const SizedBox(height: 4),
                Text(
                  role.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? AppTheme.primaryRed : AppTheme.darkNavy,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BloodGroupPill extends StatelessWidget {
  const _BloodGroupPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: selected ? AppTheme.primaryRed : const Color(0xFFFAF8FB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? AppTheme.primaryRed : const Color(0xFFE4DBE1),
        ),
        boxShadow: selected
            ? const [
                BoxShadow(
                  color: Color(0x2EC8102E),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: 52,
              minHeight: AppSpacing.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppTheme.darkNavy,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GradientSubmitButton extends StatelessWidget {
  const _GradientSubmitButton({
    super.key,
    required this.label,
    required this.icon,
    required this.isLoading,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFE01434), Color(0xFF9F0A23)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3DC8102E),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon, size: 20, color: Colors.white),
                ],
              ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final bg = isError ? const Color(0xFFFDECEE) : const Color(0xFFECFDF3);
    final border = isError ? const Color(0xFFF5B7BF) : const Color(0xFFBBF7D0);
    final fg = isError ? AppTheme.primaryRedDark : AppTheme.successGreen;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: fg,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: fg,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoRoleQuickBar extends StatelessWidget {
  const _DemoRoleQuickBar({required this.onSelect});

  final ValueChanged<AuthRole> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEFE6EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Sunum / Demo Hızlı Rol Girişi',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.slateMuted,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              _btn(
                key: const Key('demo_role_donor'),
                icon: Icons.volunteer_activism_outlined,
                label: 'Donör',
                onTap: () => onSelect(AuthRole.donor),
              ),
              _btn(
                key: const Key('demo_role_hospital'),
                icon: Icons.local_hospital_outlined,
                label: 'Hastane / Hekim',
                onTap: () => onSelect(AuthRole.hospital),
              ),
              _btn(
                key: const Key('demo_role_ministry'),
                icon: Icons.hub_outlined,
                label: 'Bakanlık Komuta',
                onTap: () => onSelect(AuthRole.admin),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _btn({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ActionChip(
      key: key,
      avatar: Icon(icon, size: 16, color: AppTheme.primaryRed),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppTheme.darkNavy,
        ),
      ),
      backgroundColor: const Color(0xFFFAF7F9),
      side: const BorderSide(color: Color(0xFFE7DFE5)),
      onPressed: onTap,
    );
  }
}

class _SecurityTrustNote extends StatelessWidget {
  const _SecurityTrustNote();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: const [
        Icon(Icons.verified_user_outlined, size: 15, color: AppTheme.slateMuted),
        Text(
          'KVKK uyumlu güvenli oturum • Bilgileriniz onayınızla paylaşılır',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.slateMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _BrandShowcasePanel extends StatelessWidget {
  const _BrandShowcasePanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF6B0B1D),
            Color(0xFF3E0611),
            Color(0xFF1D0308),
          ],
        ),
      ),
      child: CustomPaint(
        painter: const AuthHeroBackdropPainter(),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 64).clamp(0, double.infinity),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Üst marka rozeti
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFF4D64), Color(0xFFC8102E)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x55FF2E4D),
                              blurRadius: 16,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.water_drop_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Akıllı Kan Bağışı',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ULUSAL KAN BAĞIŞI VE KOORDİNASYON PORTALI',
                        style: TextStyle(
                          color: Color(0xFFFF9AA8),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text.rich(
                        TextSpan(
                          text: 'Bir Damla Kan,\n',
                          children: [
                            TextSpan(
                              text: 'Binlerce Hayat.',
                              style: TextStyle(color: Color(0xFFFF6B7F)),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Bağış geçmişinizi, tıbbi uygunluk durumunuzu, kan stoklarını ve '
                        'acil kan çağrılarını tek bir güvenli sağlık portalından yönetin.',
                        style: TextStyle(
                          color: Color(0xFFEAD4D9),
                          fontSize: 15,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _glassFeatureCard(
                        icon: Icons.medical_services_outlined,
                        title: 'Tıbbi Uygunluk ve Sağlık Taraması',
                        subtitle:
                            'Bağış öncesi kronik hastalık, yaş ve kilo kriterleri otomatik kontrol edilir.',
                      ),
                      const SizedBox(height: 10),
                      _glassFeatureCard(
                        icon: Icons.verified_user_outlined,
                        title: 'KVKK Uyumlu Veri Gizliliği',
                        subtitle:
                            'Açık telefon ve adresiniz yalnızca bağış onayınızla paylaşılır.',
                      ),
                      const SizedBox(height: 10),
                      _glassFeatureCard(
                        icon: Icons.event_available_outlined,
                        title: 'Online Randevu ve Sağlık Dosyası',
                        subtitle:
                            'En yakın kan merkezinden randevu alın, bağış ve tarama kayıtlarınızı takip edin.',
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  // Alt istatistik / güven şeridi
                  Row(
                    children: [
                      Expanded(
                        child: _statPill('7/24', 'Acil Çağrı Ağı'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statPill('3 Adım', 'Hızlı Talep'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _statPill('%100', 'KVKK Korumalı'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassFeatureCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x16FFFFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: const Color(0x33FF4D64),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFFFFB3BE), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFDCC3C9),
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statPill(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFDCC3C9),
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactBrandBanner extends StatelessWidget {
  const _CompactBrandBanner();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
          ),
        ),
        child: CustomPaint(
          painter: const AuthHeroBackdropPainter(),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF4D64), Color(0xFFC8102E)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x55FF2E4D),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Akıllı Kan Bağışı',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Bir Damla Kan, Binlerce Hayat',
                        style: TextStyle(
                          color: Color(0xFFFFB8C2),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineCardQuickAccessTile extends StatelessWidget {
  const _OfflineCardQuickAccessTile({
    required this.card,
    required this.onTap,
  });

  final OfflineEmergencyCardData card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF5F6),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: const Key('auth_offline_emergency_card_btn'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF5B7BF), width: 1.4),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.qr_code_2,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Çevrimdışı Acil Sağlık Kartını Aç',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: AppTheme.primaryRedDark,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.successGreen,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Çevrimdışı Hazır',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${card.fullName} • Kan Grubu: ${card.bloodGroup} • Giriş yapmadan tek tıkla açılır',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.primaryRed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
