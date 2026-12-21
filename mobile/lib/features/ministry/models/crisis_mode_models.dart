/// Ulusal Afet / Kriz Modu durum modeli.
class CrisisModeState {
  const CrisisModeState({
    this.isActive = false,
    this.affectedRegion = '',
    this.announcement = '',
    this.priorityBloodGroups = const <String>[],
    this.activatedAt,
  });

  final bool isActive;
  final String affectedRegion;
  final String announcement;
  final List<String> priorityBloodGroups;
  final DateTime? activatedAt;

  String get formattedActivatedTime {
    final dt = activatedAt;
    if (dt == null) return '';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$dd.$mo.${dt.year} $hh:$mm';
  }

  CrisisModeState copyWith({
    bool? isActive,
    String? affectedRegion,
    String? announcement,
    List<String>? priorityBloodGroups,
    DateTime? activatedAt,
    bool clearActivatedAt = false,
  }) {
    return CrisisModeState(
      isActive: isActive ?? this.isActive,
      affectedRegion: affectedRegion ?? this.affectedRegion,
      announcement: announcement ?? this.announcement,
      priorityBloodGroups: priorityBloodGroups ?? this.priorityBloodGroups,
      activatedAt: clearActivatedAt ? null : (activatedAt ?? this.activatedAt),
    );
  }
}
