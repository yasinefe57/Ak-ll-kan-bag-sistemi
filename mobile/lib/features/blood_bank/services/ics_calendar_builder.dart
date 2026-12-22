import 'dart:convert';
import 'dart:typed_data';

import '../models/blood_bank_models.dart';

/// Standart RFC 5545 `.ics` takvim dosyası üreticisi.
class IcsCalendarBuilder {
  IcsCalendarBuilder._();

  static String _formatUtc(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year.toString().padLeft(4, '0')}'
        '${u.month.toString().padLeft(2, '0')}'
        '${u.day.toString().padLeft(2, '0')}T'
        '${u.hour.toString().padLeft(2, '0')}'
        '${u.minute.toString().padLeft(2, '0')}'
        '${u.second.toString().padLeft(2, '0')}Z';
  }

  static String buildIcsContent(DonationAppointment apt) {
    final parts = apt.timeSlot.split(':');
    final hour = int.tryParse(parts.first) ?? 10;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;

    final start = DateTime(
      apt.date.year,
      apt.date.month,
      apt.date.day,
      hour,
      minute,
    );
    final end = start.add(const Duration(minutes: 45));

    return [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//AkilliKanBagisi//Randevu//TR',
      'CALSCALE:GREGORIAN',
      'BEGIN:VEVENT',
      'UID:${apt.id}@akillikanbagisi.gov.tr',
      'DTSTAMP:${_formatUtc(DateTime.now())}',
      'DTSTART:${_formatUtc(start)}',
      'DTEND:${_formatUtc(end)}',
      'SUMMARY:Kan Bagisi Randevusu (${apt.donationTypeLabel})',
      'LOCATION:${apt.centerName} - ${apt.approximateArea}',
      'DESCRIPTION:Randevu Kodu: ${apt.code} | Kan Grubu: ${apt.bloodGroup}. Lutfen tok karnina, bol su icerek ve T.C. Kimlik Kartiniz ile geliniz.',
      'END:VEVENT',
      'END:VCALENDAR',
    ].join('\r\n');
  }

  static Uint8List buildIcsBytes(DonationAppointment apt) {
    return Uint8List.fromList(utf8.encode(buildIcsContent(apt)));
  }
}
