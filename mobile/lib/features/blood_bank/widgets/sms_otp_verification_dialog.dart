import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';

/// 6 haneli SMS Doğrulama Kodu (OTP) simülasyon modalını açar.
/// Kod başarıyla doğrulanırsa `true`, iptal edilirse `false` döner.
Future<bool> showSmsOtpVerificationDialog(
  BuildContext context, {
  required String centerName,
  required String timeSlot,
  String? fixedTestCode,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => SmsOtpVerificationDialog(
      centerName: centerName,
      timeSlot: timeSlot,
      fixedTestCode: fixedTestCode,
    ),
  );
  return result == true;
}

class SmsOtpVerificationDialog extends StatefulWidget {
  const SmsOtpVerificationDialog({
    super.key,
    required this.centerName,
    required this.timeSlot,
    this.fixedTestCode,
  });

  final String centerName;
  final String timeSlot;
  final String? fixedTestCode;

  @override
  State<SmsOtpVerificationDialog> createState() =>
      _SmsOtpVerificationDialogState();
}

class _SmsOtpVerificationDialogState extends State<SmsOtpVerificationDialog> {
  static const int _initialSeconds = 60;

  final _codeCtrl = TextEditingController();
  Timer? _timer;
  late String _expectedCode;
  int _secondsLeft = _initialSeconds;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _expectedCode = widget.fixedTestCode ?? _generateCode();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  String _generateCode() {
    final rng = math.Random();
    return (100000 + rng.nextInt(900000)).toString();
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = _initialSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _secondsLeft = 0;
          _errorText = 'Doğrulama kodunun süresi doldu. Yeni kod isteyin.';
        });
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  void _resendCode() {
    setState(() {
      _expectedCode = widget.fixedTestCode ?? _generateCode();
      _codeCtrl.clear();
      _errorText = null;
    });
    _startTimer();
  }

  void _verify() {
    if (_secondsLeft <= 0) {
      setState(() {
        _errorText = 'Kodun süresi doldu. Lütfen yeni kod gönderin.';
      });
      return;
    }
    final entered = _codeCtrl.text.trim();
    if (entered.length != 6) {
      setState(() {
        _errorText = 'Lütfen 6 haneli doğrulama kodunu eksiksiz girin.';
      });
      return;
    }
    if (entered != _expectedCode) {
      setState(() {
        _errorText = 'Doğrulama kodu hatalı. Lütfen kontrol edip tekrar deneyin.';
      });
      return;
    }
    _timer?.cancel();
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isExpired = _secondsLeft <= 0;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFDECEE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.sms_outlined,
              color: AppTheme.primaryRed,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'SMS Doğrulama Kodu (OTP)',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.centerName} (${widget.timeSlot}) randevunuzun kesinleşmesi için '
              '05** *** ** 42 numaralı telefonunuza gönderilen 6 haneli kodu girin.',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.slateMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            // Sunum / test kolaylığı için geçici SMS simülasyon bildirimi
            Container(
              key: const Key('otp_simulation_banner'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_active_outlined,
                    color: AppTheme.primaryRed,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Test SMS Bildirimi (Simülasyon)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRedDark,
                          ),
                        ),
                        Text(
                          'Geçici Doğrulama Kodunuz: $_expectedCode',
                          key: const Key('otp_simulation_code_text'),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.darkNavy,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    key: const Key('otp_autofill_btn'),
                    onPressed: isExpired
                        ? null
                        : () {
                            _codeCtrl.text = _expectedCode;
                            setState(() => _errorText = null);
                          },
                    child: const Text('Doldur'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const Key('otp_code_input'),
              controller: _codeCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 6,
              ),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                counterText: '',
                hintText: '• • • • • •',
                labelText: '6 Haneli SMS Kodu',
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 16,
                      color: isExpired
                          ? AppTheme.primaryRed
                          : AppTheme.slateMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isExpired
                          ? 'Süre doldu (0 sn)'
                          : 'Kalan süre: $_secondsLeft sn',
                      key: const Key('otp_countdown_text'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isExpired
                            ? AppTheme.primaryRed
                            : AppTheme.darkNavy,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  key: const Key('otp_resend_btn'),
                  onPressed: isExpired ? _resendCode : null,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Yeni Kod Gönder'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('otp_cancel_btn'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Vazgeç'),
        ),
        ElevatedButton.icon(
          key: const Key('otp_verify_btn'),
          onPressed: isExpired ? null : _verify,
          icon: const Icon(Icons.verified_outlined, size: 18),
          label: const Text('Doğrula ve Randevu Oluştur'),
        ),
      ],
    );
  }
}
