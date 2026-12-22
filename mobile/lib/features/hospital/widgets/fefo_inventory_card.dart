import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../hemovigilance/widgets/isbt128_barcode_widget.dart';
import '../models/fefo_models.dart';
import '../providers/hospital_provider.dart';

/// FEFO (Son Kullanma Tarihi Öncelikli) stok listesi ve Hastaneler Arası Acil Transfer/Takas kartı.
class FefoInventoryCard extends ConsumerWidget {
  const FefoInventoryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sortedUnits = ref.watch(
      hospitalPortalProvider.select((s) => s.sortedFefoInventory),
    );
    final suggestions = ref.watch(
      hospitalPortalProvider.select((s) => s.transferSuggestions),
    );
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined,
                        color: AppTheme.primaryRed),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'FEFO Stok Sıralaması & ISBT 128',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('hospital_isbt_verify_btn'),
                      onPressed: () => showIsbt128VerifyDialog(context),
                      icon: const Icon(Icons.qr_code_scanner, size: 17),
                      label: const Text('Barkod Doğrula'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Son kullanma tarihi en yakın üniteler en üstte sıralanır; kritik raf ömründe fire uyarısı verilir.',
                  style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
                ),
                const SizedBox(height: 10),
                for (final unit in sortedUnits) ...[
                  _FefoUnitTile(unit: unit, now: now),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 10),
          Card(
            color: const Color(0xFFFEF2F2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppTheme.primaryRed),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.local_shipping_outlined,
                          color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Hastaneler Arası Acil Transfer / Takas Önerileri',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppTheme.primaryRedDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final sug in suggestions)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sug.reason,
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Uyum Skoru: %${sug.priorityScore}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primaryRed,
                                ),
                              ),
                              ElevatedButton.icon(
                                key: Key('fefo_transfer_${sug.unit.id}'),
                                onPressed: () {
                                  ref
                                      .read(hospitalPortalProvider.notifier)
                                      .proposeFefoTransfer(sug.unit.id);
                                  final user = ref.read(authProvider).user;
                                  ref.read(auditLogProvider.notifier).record(
                                        action:
                                            AuditAction.fefoTransferProposed,
                                        actorName:
                                            user?.fullName ?? 'Yetkili Hekim',
                                        actorRole:
                                            user?.role.apiValue ?? 'hospital',
                                        targetId: sug.unit.isbtUnit.dinWithCheck,
                                        detail:
                                            '${sug.unit.bloodGroup} ${sug.unit.componentType.label} -> ${sug.targetHospital.hospitalName}',
                                      );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      backgroundColor: AppTheme.successGreen,
                                      content: Text(
                                        'Acil transfer teklifi ${sug.targetHospital.hospitalName} merkezine iletildi.',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.swap_horiz, size: 17),
                                label: const Text('Acil Transfer Teklif Et'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FefoUnitTile extends StatelessWidget {
  const _FefoUnitTile({required this.unit, required this.now});

  final HospitalFefoUnit unit;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final remaining = unit.remainingDaysAt(now);
    final isRisk = unit.isFireRiskAt(now);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isRisk ? const Color(0xFFFEF2F2) : AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isRisk ? AppTheme.primaryRed : AppTheme.borderLight,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor:
                isRisk ? AppTheme.primaryRed : AppTheme.darkNavy,
            child: Text(
              unit.bloodGroup,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${unit.componentType.label} • DIN: ${unit.isbtUnit.dinWithCheck}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                const SizedBox(height: 2),
                Text(
                  unit.transferProposed
                      ? 'Transfer teklifi gönderildi • Kalan: $remaining gün'
                      : isRisk
                          ? 'KRİTİK FİRE RİSKİ: Raf ömrüne $remaining gün kaldı!'
                          : 'Raf ömrü: $remaining gün (${unit.componentType.shelfLifeDays} gün standart)',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isRisk ? FontWeight.w700 : FontWeight.w500,
                    color: isRisk
                        ? AppTheme.primaryRedDark
                        : AppTheme.slateMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'ISBT 128 Etiketini İncele',
            onPressed: () => showIsbt128VerifyDialog(
              context,
              initialPayload: unit.isbtUnit.fullPayload,
            ),
            icon: const Icon(Icons.qr_code_2, color: AppTheme.darkNavy),
          ),
        ],
      ),
    );
  }
}
