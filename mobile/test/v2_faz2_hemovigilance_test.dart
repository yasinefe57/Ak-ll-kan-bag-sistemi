import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/widgets/qr_code_box.dart';
import 'package:akilli_kan_bagisi/features/donor/models/donor_models.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/models/hemovigilance_models.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/presentation/blood_journey_sheet.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/services/certificate_pdf_builder.dart';

void main() {
  group('Faz V2-2 — Hemovijilans, Kanım Nerede? ve QR/PDF Sertifika', () {
    test('5 aşamalı yaşam döngüsü bağış yaşına göre doğru hesaplanır', () {
      final now = DateTime(2026, 12, 21, 18, 0);
      final oldDonation = DonationHistoryItem(
        id: 'don-old',
        hospitalName: 'İstanbul Tıp Fakültesi Hastanesi',
        approximateArea: 'Fatih / Çapa',
        bloodGroup: '0-',
        donatedAt: now.subtract(const Duration(days: 5)),
        units: 1,
        isEmergencyResponse: true,
      );

      final record = BloodJourneyRecord.fromDonation(
        oldDonation,
        donorName: 'Zeynep Kaya',
        now: now,
      );

      expect(record.stages.length, 5);
      expect(record.stages.every((s) => s.isCompleted), isTrue);
      expect(record.reachedPatient, isTrue);
      expect(record.verificationCode, startsWith('HVJ-'));
      expect(record.qrPayload, contains(record.verificationCode));

      final freshDonation = DonationHistoryItem(
        id: 'don-fresh',
        hospitalName: 'Kadıköy Kızılay Merkezi',
        approximateArea: 'Kadıköy',
        bloodGroup: 'A+',
        donatedAt: now.subtract(const Duration(hours: 2)),
        units: 1,
        isEmergencyResponse: false,
      );
      final freshRecord = BloodJourneyRecord.fromDonation(
        freshDonation,
        donorName: 'Zeynep Kaya',
        now: now,
      );
      expect(freshRecord.stages[0].isCompleted, isTrue);
      expect(freshRecord.stages[4].isCompleted, isFalse);
      expect(freshRecord.reachedPatient, isFalse);
    });

    test('PDF sertifika üreticisi geçerli PDF 1.4 baytları oluşturur', () {
      final record = BloodJourneyRecord.fromDonation(
        DonationHistoryItem(
          id: 'don-pdf',
          hospitalName: 'Ankara Şehir Hastanesi',
          approximateArea: 'Çankaya',
          bloodGroup: '0-',
          donatedAt: DateTime(2026, 12, 10),
          units: 1,
          isEmergencyResponse: false,
        ),
        donorName: 'Mehmet Yılmaz',
      );

      final bytes = CertificatePdfBuilder.buildBytes(record);
      final text = utf8.decode(bytes);
      expect(text.startsWith('%PDF-1.4'), isTrue);
      expect(text.trimRight().endsWith('%%EOF'), isTrue);
      expect(text, contains('Mehmet Yilmaz'));
      expect(text, contains(record.verificationCode));
    });

    testWidgets(
      'BloodJourneySheet 5 aşamayı ve QR kodlu Hayat Kurtaran Sertifikasını gösterir',
      (tester) async {
        final donation = DonationHistoryItem(
          id: 'don-ui',
          hospitalName: 'Göztepe Şehir Hastanesi',
          approximateArea: 'Kadıköy',
          bloodGroup: 'A+',
          donatedAt: DateTime.now().subtract(const Duration(days: 10)),
          units: 1,
          isEmergencyResponse: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => showBloodJourneySheet(
                      ctx,
                      donation: donation,
                      donorName: 'Ayşe Demir',
                    ),
                    child: const Text('Aç'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Aç'));
        await tester.pumpAndSettle();

        expect(find.text('Hemovijilans — Kanım Nerede?'), findsOneWidget);
        expect(find.text('1. Bağış Alındı'), findsOneWidget);
        expect(find.text('5. Hastaya Ulaştı'), findsOneWidget);
        expect(find.text('Anonim Hasta Teşekkür Bildirimi'), findsOneWidget);

        // QR Sertifika sekmesine geç
        await tester.tap(find.byKey(const Key('hvj_tab_certificate')));
        await tester.pumpAndSettle();

        expect(find.text('HAYAT KURTARAN SERTİFİKASI'), findsOneWidget);
        expect(find.byType(QrCodeBox), findsOneWidget);
        expect(find.byKey(const Key('hvj_export_pdf_button')), findsOneWidget);
      },
    );
  });
}
