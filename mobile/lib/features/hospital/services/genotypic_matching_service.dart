import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/genotypic_matching_models.dart';

/// Talasemi & Orak Hücre hastaları için genişletilmiş antijen eşleştirme ve
/// alloimmünizasyon risk hesaplama servisi.
class GenotypicMatchingService {
  const GenotypicMatchingService._();

  static List<ChronicPatientGenotype> seedPatients() => [
        ChronicPatientGenotype(
          id: 'chr-tal-01',
          maskedName: PrivacyMasker.maskName('Elif Demir'),
          maskedProtocolNo: PrivacyMasker.maskProtocolNo('PRT-2026-4108'),
          condition: ChronicConditionType.thalassemiaMajor,
          aboRh: 'A+',
          transfusionFrequencyDays: 21,
          lifetimeTransfusionCount: 142,
          existingAntibodies: const ['Anti-K', 'Anti-E'],
          genotype: const ExtendedGenotypeProfile(
            rhSubgroup: 'C+c+E-e+',
            kell: 'K-k+',
            kidd: 'Jk(a+b-)',
            duffy: 'Fy(a+b-)',
            mns: 'M+N+S-s+',
          ),
        ),
        ChronicPatientGenotype(
          id: 'chr-scd-02',
          maskedName: PrivacyMasker.maskName('Kerem Yılmaz'),
          maskedProtocolNo: PrivacyMasker.maskProtocolNo('PRT-2026-7723'),
          condition: ChronicConditionType.sickleCell,
          aboRh: '0+',
          transfusionFrequencyDays: 28,
          lifetimeTransfusionCount: 86,
          existingAntibodies: const ['Anti-Fya', 'Anti-Jkb'],
          genotype: const ExtendedGenotypeProfile(
            rhSubgroup: 'C-c+E-e+',
            kell: 'K-k+',
            kidd: 'Jk(a+b-)',
            duffy: 'Fy(a-b-)',
            mns: 'M+N-S-s+',
          ),
        ),
      ];

  static List<GenotypicDonorCandidate> seedDonors() => [
        GenotypicDonorCandidate(
          donorCode: 'DNR-GEN-104',
          maskedDonorName: PrivacyMasker.maskName('Zeynep Kaya'),
          city: 'Ankara',
          aboRh: 'A+',
          genotype: const ExtendedGenotypeProfile(
            rhSubgroup: 'C+c+E-e+',
            kell: 'K-k+',
            kidd: 'Jk(a+b-)',
            duffy: 'Fy(a+b-)',
            mns: 'M+N+S-s+',
          ),
          eligibleToDonate: true,
          previousSuccessfulMatches: 7,
        ),
        GenotypicDonorCandidate(
          donorCode: 'DNR-GEN-219',
          maskedDonorName: PrivacyMasker.maskName('Mert Aydın'),
          city: 'İstanbul',
          aboRh: 'A+',
          genotype: const ExtendedGenotypeProfile(
            rhSubgroup: 'C+c+E-e+',
            kell: 'K-k+',
            kidd: 'Jk(a+b-)',
            duffy: 'Fy(a+b+)',
            mns: 'M+N+S-s+',
          ),
          eligibleToDonate: true,
          previousSuccessfulMatches: 4,
        ),
        GenotypicDonorCandidate(
          donorCode: 'DNR-GEN-307',
          maskedDonorName: PrivacyMasker.maskName('Ayşe Çelik'),
          city: 'Adana',
          aboRh: '0+',
          genotype: const ExtendedGenotypeProfile(
            rhSubgroup: 'C-c+E-e+',
            kell: 'K-k+',
            kidd: 'Jk(a+b-)',
            duffy: 'Fy(a-b-)',
            mns: 'M+N-S-s+',
          ),
          eligibleToDonate: true,
          previousSuccessfulMatches: 9,
        ),
        GenotypicDonorCandidate(
          donorCode: 'DNR-GEN-455',
          maskedDonorName: PrivacyMasker.maskName('Burak Şahin'),
          city: 'İzmir',
          aboRh: 'A+',
          genotype: const ExtendedGenotypeProfile(
            rhSubgroup: 'C+c-E+e+',
            kell: 'K+k+',
            kidd: 'Jk(a-b+)',
            duffy: 'Fy(a+b-)',
            mns: 'M+N+S+s+',
          ),
          eligibleToDonate: false,
          previousSuccessfulMatches: 1,
        ),
      ];

  /// Hasta ve donörün 5 moleküler antijen sistemini karşılaştırır;
  /// ABO uyumu, eşleşme yüzdesi ve alloimmünizasyon riskini döndürür.
  static List<GenotypicMatchResult> evaluatePool({
    required ChronicPatientGenotype patient,
    required List<GenotypicDonorCandidate> candidates,
    required Set<String> reservedCodes,
  }) {
    final pMap = patient.genotype.toAntigenMap();
    final results = <GenotypicMatchResult>[];

    for (final donor in candidates) {
      final dMap = donor.genotype.toAntigenMap();
      final matched = <String>[];
      final mismatched = <String>[];

      for (final entry in pMap.entries) {
        if (dMap[entry.key] == entry.value) {
          matched.add(entry.key);
        } else {
          mismatched.add(entry.key);
        }
      }

      final aboCompatible = donor.aboRh == patient.aboRh || donor.aboRh == '0-';
      var score = (matched.length / pMap.length * 100).round();
      if (!aboCompatible) {
        score = (score * 0.45).round();
      }

      final AlloimmunizationRiskLevel risk;
      if (!aboCompatible || mismatched.length >= 3) {
        risk = AlloimmunizationRiskLevel.critical;
      } else if (mismatched.length == 2) {
        risk = AlloimmunizationRiskLevel.high;
      } else if (mismatched.length == 1) {
        risk = AlloimmunizationRiskLevel.moderate;
      } else {
        risk = AlloimmunizationRiskLevel.low;
      }

      results.add(
        GenotypicMatchResult(
          candidate: donor,
          matchScorePercent: score,
          matchedSystems: matched,
          mismatchedSystems: mismatched,
          riskLevel: risk,
          isReservedInPool: reservedCodes.contains(donor.donorCode),
        ),
      );
    }

    results.sort((a, b) => b.matchScorePercent.compareTo(a.matchScorePercent));
    return results;
  }
}

class GenotypicMatchingNotifier extends StateNotifier<GenotypicMatchingState> {
  GenotypicMatchingNotifier(this._ref)
      : super(
          GenotypicMatchingState(
            patients: GenotypicMatchingService.seedPatients(),
            selectedPatientId: 'chr-tal-01',
            reservedDonorCodesByPatient: const {
              'chr-tal-01': {'DNR-GEN-104'},
              'chr-scd-02': {'DNR-GEN-307'},
            },
          ),
        );

  final Ref _ref;
  final List<GenotypicDonorCandidate> _donors =
      GenotypicMatchingService.seedDonors();

  void selectPatient(String patientId) {
    state = state.copyWith(selectedPatientId: patientId);
  }

  List<GenotypicMatchResult> currentMatches() {
    return GenotypicMatchingService.evaluatePool(
      patient: state.selectedPatient,
      candidates: _donors,
      reservedCodes: state.activeReservedCodes,
    );
  }

  void toggleDonorInPool(String donorCode) {
    final patient = state.selectedPatient;
    final currentMap = Map<String, Set<String>>.from(
      state.reservedDonorCodesByPatient.map(
        (k, v) => MapEntry(k, Set<String>.from(v)),
      ),
    );
    final pool = currentMap.putIfAbsent(patient.id, () => <String>{});
    final added = !pool.contains(donorCode);
    if (added) {
      pool.add(donorCode);
    } else {
      pool.remove(donorCode);
    }

    state = state.copyWith(reservedDonorCodesByPatient: currentMap);

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.genotypicDonorPoolAssigned,
          actorName: 'Hematoloji Uzmanı',
          actorRole: 'hospital',
          targetId: '${patient.id}:$donorCode',
          detail: added
              ? '${patient.maskedProtocolNo} için $donorCode kişiye özel düzenli donör havuzuna eklendi.'
              : '${patient.maskedProtocolNo} havuzundan $donorCode çıkarıldı.',
        );
  }
}

final genotypicMatchingProvider =
    StateNotifierProvider<GenotypicMatchingNotifier, GenotypicMatchingState>(
        (ref) {
  return GenotypicMatchingNotifier(ref);
});
