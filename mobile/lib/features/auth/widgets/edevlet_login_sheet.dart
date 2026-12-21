import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../models/auth_models.dart';
import '../providers/auth_provider.dart';

/// e-Devlet / e-Nabız 2 adımlı giriş simülasyonu penceresi.
/// Gerçek kamu API'sine bağlanmaz; açıkça "Simülasyon / Demo Entegrasyon"
/// bilgilendirmesi ile T.C. Kimlik format kontrolü + SMS doğrulama adımı sunar.
Future<bool?> showEdevletLoginSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _EdevletLoginSheet(ref: ref),
  );
}

class _EdevletLoginSheet extends StatefulWidget {
  const _EdevletLoginSheet({required this.ref});

  final WidgetRef ref;

  @override
  State<_EdevletLoginSheet> createState() => _EdevletLoginSheetState();
}

class _EdevletLoginSheetState extends State<_EdevletLoginSheet> {
  static const String _demoValidTckn = '10000000146';
  static const String _simulatedSmsCode = '482916';
  static const String _demoPhoneRaw = '05324418842';

  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();

  final _tcknCtrl = TextEditingController();
  final _nameCtrl = TextEditingController(text: 'Ayşe Yılmaz');
  final _smsCtrl = TextEditingController();

  int _step = 1;
  AuthRole _role = AuthRole.donor;
  String _bloodGroup = '0-';
  String? _stepError;

  static const _bloodGroups = ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'];

  @override
  void dispose() {
    _tcknCtrl.dispose();
    _nameCtrl.dispose();
    _smsCtrl.dispose();
    super.dispose();
  }

  void _goToStep2() {
    setState(() => _stepError = null);
    if (!_step1Key.currentState!.validate()) return;
    setState(() => _step = 2);
  }

  void _verifyAndLogin() {
    setState(() => _stepError = null);
    if (!_step2Key.currentState!.validate()) return;

    if (_smsCtrl.text.trim() != _simulatedSmsCode) {
      setState(() {
        _stepError =
            'Doğrulama kodu eşleşmedi. Simülasyon kodu: $_simulatedSmsCode';
      });
      return;
    }

    final ok = widget.ref.read(authProvider.notifier).loginWithEdevletSimulation(
          tckn: _tcknCtrl.text.trim(),
          fullName: _nameCtrl.text.trim(),
          role: _role,
          bloodGroup: _bloodGroup,
        );

    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6CDD4),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEE),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'e-Devlet / e-Nabız ile Giriş',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        Text(
                          '2 Adımlı Kimlik Doğrulama (Simülasyon)',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: const Color(0xFFFED7AA)),
                    ),
                    child: Text(
                      'Adım $_step / 2',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.warningAmber,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F5F8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE7DCE2)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppTheme.primaryRed,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Simülasyon / Demo Entegrasyon: Gerçek e-Devlet veya T.C. Sağlık Bakanlığı servisleri çağrılmaz. T.C. Kimlik numarası yalnızca format doğrulaması için kullanılır ve KVKK gereği maskelenir.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.slateMuted,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (_stepError != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEE),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF5B7BF)),
                  ),
                  child: Text(
                    _stepError!,
                    style: const TextStyle(
                      color: AppTheme.primaryRedDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_step == 1) _buildStep1() else _buildStep2(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('edevlet_tckn_field'),
            controller: _tcknCtrl,
            keyboardType: TextInputType.number,
            maxLength: 11,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'T.C. Kimlik Numarası (11 Hane)',
              hintText: '10000000146',
              counterText: '',
              prefixIcon: const Icon(Icons.badge_outlined),
              suffixIcon: TextButton(
                key: const Key('edevlet_fill_demo_tckn_btn'),
                onPressed: () {
                  _tcknCtrl.text = _demoValidTckn;
                  setState(() => _stepError = null);
                },
                child: const Text(
                  'Örnek Doldur',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            validator: (v) {
              final val = (v ?? '').trim();
              if (!PrivacyMasker.isValidTurkishId(val)) {
                return 'Geçerli 11 haneli T.C. Kimlik No giriniz (Örn. $_demoValidTckn).';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('edevlet_name_field'),
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Ad Soyad',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) {
              if ((v ?? '').trim().length < 2) {
                return 'Ad Soyad en az 2 karakter olmalıdır.';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          const Text(
            'Hesap Profili',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkNavy,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final r in [AuthRole.donor, AuthRole.patient, AuthRole.hospital])
                ChoiceChip(
                  label: Text(r.label),
                  selected: _role == r,
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: _role == r ? Colors.white : AppTheme.darkNavy,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _role = r),
                ),
            ],
          ),
          if (!_role.isInstitutional) ...[
            const SizedBox(height: 10),
            const Text(
              'Kan Grubu (e-Nabız Profili)',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final bg in _bloodGroups)
                  ChoiceChip(
                    label: Text(bg),
                    selected: _bloodGroup == bg,
                    selectedColor: AppTheme.primaryRed,
                    labelStyle: TextStyle(
                      color:
                          _bloodGroup == bg ? Colors.white : AppTheme.darkNavy,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _bloodGroup = bg),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton.icon(
            key: const Key('edevlet_step1_continue_btn'),
            onPressed: _goToStep2,
            icon: const Icon(Icons.sms_outlined, size: 18),
            label: const Text('Doğrulama Kodu Gönder (Simülasyon)'),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    final maskedTc = PrivacyMasker.maskTckn(_tcknCtrl.text);
    final maskedPhone = PrivacyMasker.maskPhone(_demoPhoneRaw);

    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'T.C. Kimlik: $maskedTc',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppTheme.darkNavy,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Kayıtlı GSM ($maskedPhone) numarasına 6 haneli simülasyon doğrulama kodu gönderildi.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.slateMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text(
                      'Simülasyon SMS Kodu: ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.successGreen,
                      ),
                    ),
                    const SelectableText(
                      _simulatedSmsCode,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.successGreen,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      key: const Key('edevlet_autofill_sms_btn'),
                      onPressed: () {
                        _smsCtrl.text = _simulatedSmsCode;
                        setState(() => _stepError = null);
                      },
                      child: const Text(
                        'Kodu Gir',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('edevlet_sms_field'),
            controller: _smsCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: '6 Haneli SMS Doğrulama Kodu',
              hintText: _simulatedSmsCode,
              counterText: '',
              prefixIcon: Icon(Icons.lock_clock_outlined),
            ),
            validator: (v) {
              if ((v ?? '').trim().length != 6) {
                return '6 haneli doğrulama kodunu giriniz.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton(
                onPressed: () => setState(() {
                  _step = 1;
                  _stepError = null;
                }),
                child: const Text('Geri'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('edevlet_verify_submit_btn'),
                  onPressed: _verifyAndLogin,
                  icon: const Icon(Icons.verified_outlined, size: 18),
                  label: const Text('Doğrula ve Giriş Yap'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
