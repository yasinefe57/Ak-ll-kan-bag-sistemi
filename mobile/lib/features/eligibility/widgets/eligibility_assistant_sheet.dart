import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../services/eligibility_assistant_engine.dart';

class _ChatMessage {
  const _ChatMessage.user(this.text) : answer = null;
  const _ChatMessage.assistant(this.answer) : text = '';

  final String text;
  final AssistantAnswer? answer;

  bool get isUser => answer == null;
}

/// Akıllı Uygunluk Asistanı sohbet / hızlı soru-cevap alt sayfasını açar.
Future<void> showEligibilityAssistantSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const EligibilityAssistantSheet(),
  );
}

class EligibilityAssistantSheet extends StatefulWidget {
  const EligibilityAssistantSheet({super.key});

  @override
  State<EligibilityAssistantSheet> createState() =>
      _EligibilityAssistantSheetState();
}

class _EligibilityAssistantSheetState extends State<EligibilityAssistantSheet> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<_ChatMessage> _messages = <_ChatMessage>[
    const _ChatMessage.assistant(
      AssistantAnswer(
        verdict: AssistantVerdict.eligible,
        title: 'Akıllı Uygunluk Asistanına Hoş Geldiniz',
        summary:
            'Antibiyotik, dövme, diş tedavisi, aşı, ilaç kullanımı veya bağış aralığı hakkında soru sorabilir ya da aşağıdaki hızlı sorulardan birine dokunabilirsiniz.',
      ),
    ),
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _ask(String question) {
    final trimmed = question.trim();
    if (trimmed.isEmpty) return;

    final response = EligibilityAssistantEngine.answer(trimmed);
    setState(() {
      _messages.add(_ChatMessage.user(trimmed));
      _messages.add(_ChatMessage.assistant(response));
      _inputCtrl.clear();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Color _verdictColor(AssistantVerdict v) {
    switch (v) {
      case AssistantVerdict.eligible:
        return AppTheme.successGreen;
      case AssistantVerdict.temporaryDeferral:
        return AppTheme.warningAmber;
      case AssistantVerdict.physicianReview:
        return AppTheme.primaryRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        key: const Key('eligibility_assistant_sheet'),
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: const BoxDecoration(
          color: AppTheme.backgroundLight,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
              decoration: const BoxDecoration(
                color: Color(0xFF4A0B16),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.psychology_alt_outlined,
                    color: Colors.white,
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Akıllı Uygunluk Asistanı',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'T.C. Sağlık Bakanlığı & Kızılay Kriter Rehberi',
                          style: TextStyle(
                            color: Color(0xFFFFD5DC),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kapat',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            // Hızlı Soru Çipleri
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0;
                        i < EligibilityAssistantEngine.quickQuestions.length;
                        i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          key: Key('assistant_quick_chip_$i'),
                          avatar: const Icon(
                            Icons.help_outline,
                            size: 16,
                            color: AppTheme.primaryRed,
                          ),
                          label: Text(
                            EligibilityAssistantEngine.quickQuestions[i],
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () =>
                              _ask(EligibilityAssistantEngine.quickQuestions[i]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            // Mesaj Listesi
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(14),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  if (msg.isUser) {
                    return Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10, left: 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          msg.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    );
                  }
                  final ans = msg.answer!;
                  final badgeColor = _verdictColor(ans.verdict);
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12, right: 24),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  ans.verdict.label,
                                  style: TextStyle(
                                    color: badgeColor,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                              if (ans.deferralPeriod != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3F0F4),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    ans.deferralPeriod!,
                                    style: const TextStyle(
                                      color: AppTheme.darkNavy,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            ans.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ans.summary,
                            style: const TextStyle(fontSize: 13, height: 1.4),
                          ),
                          if (ans.tips.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            for (final tip in ans.tips)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Text(
                                  '• $tip',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.slateMuted,
                                  ),
                                ),
                              ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            ans.disclaimer,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.slateMuted,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            // Soru Giriş Alanı
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('assistant_question_field'),
                      controller: _inputCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _ask,
                      decoration: const InputDecoration(
                        isDense: true,
                        hintText: 'Sorunuzu yazın (ör. Antibiyotik kullandım)...',
                        prefixIcon: Icon(Icons.chat_bubble_outline),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    key: const Key('assistant_send_btn'),
                    onPressed: () => _ask(_inputCtrl.text),
                    child: const Icon(Icons.send_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
