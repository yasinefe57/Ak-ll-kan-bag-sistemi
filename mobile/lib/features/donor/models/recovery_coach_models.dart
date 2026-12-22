import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 72 Saatlik Toparlanma Koçu görev adımı.
@immutable
class RecoveryTipItem {
  const RecoveryTipItem({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.completed,
  });

  final String id;
  final String category;
  final String title;
  final String description;
  final bool completed;

  RecoveryTipItem copyWith({bool? completed}) {
    return RecoveryTipItem(
      id: id,
      category: category,
      title: title,
      description: description,
      completed: completed ?? this.completed,
    );
  }
}

/// Bağış tamamlandığında aktifleşen 72 Saatlik Toparlanma Koçu durumu.
@immutable
class RecoveryCoachState {
  const RecoveryCoachState({
    required this.isActive,
    required this.donationCompletedAt,
    required this.waterIntakeMl,
    required this.waterTargetMl,
    required this.items,
  });

  final bool isActive;
  final DateTime donationCompletedAt;
  final int waterIntakeMl;
  final int waterTargetMl;
  final List<RecoveryTipItem> items;

  double get waterProgress =>
      waterTargetMl <= 0 ? 1.0 : (waterIntakeMl / waterTargetMl).clamp(0.0, 1.0);

  int get completedItemsCount => items.where((i) => i.completed).length;

  double get overallProgress {
    final totalWeight = items.length + 1;
    final doneWeight = completedItemsCount + (waterIntakeMl >= waterTargetMl ? 1 : waterProgress);
    return (doneWeight / totalWeight).clamp(0.0, 1.0);
  }

  RecoveryCoachState copyWith({
    bool? isActive,
    DateTime? donationCompletedAt,
    int? waterIntakeMl,
    List<RecoveryTipItem>? items,
  }) {
    return RecoveryCoachState(
      isActive: isActive ?? this.isActive,
      donationCompletedAt: donationCompletedAt ?? this.donationCompletedAt,
      waterIntakeMl: waterIntakeMl ?? this.waterIntakeMl,
      waterTargetMl: waterTargetMl,
      items: items ?? this.items,
    );
  }
}

class RecoveryCoachNotifier extends StateNotifier<RecoveryCoachState> {
  RecoveryCoachNotifier()
      : super(
          RecoveryCoachState(
            isActive: true,
            donationCompletedAt: DateTime.now().subtract(const Duration(hours: 4)),
            waterIntakeMl: 750,
            waterTargetMl: 2500,
            items: const [
              RecoveryTipItem(
                id: 'iron-1',
                category: 'Demir Beslenme',
                title: 'Demir + C Vitamini Öğünü',
                description:
                    'Kırmızı et, yeşil mercimek veya ıspanak yanında C vitamini (portakal/limon) tüketin.',
                completed: false,
              ),
              RecoveryTipItem(
                id: 'iron-2',
                category: 'Demir Beslenme',
                title: 'Kafein Zamanlaması',
                description:
                    'Demir emilimini azaltmamak için yemeklerden hemen sonra çay/kahve içmeyi 1 saat erteleyin.',
                completed: false,
              ),
              RecoveryTipItem(
                id: 'rest-1',
                category: 'Dinlenme',
                title: 'İlk 24 Saat Ağır Egzersizden Kaçının',
                description:
                    'Bağış yapılan kolla ağır yük kaldırmayın; ilk gece erken uyku ile plazma yenilenmesini destekleyin.',
                completed: false,
              ),
              RecoveryTipItem(
                id: 'rest-2',
                category: 'Dinlenme',
                title: '72 Saatlik Sıvı & Bandaj Takibi',
                description:
                    'Bandajı en az 4 saat koruyun; baş dönmesi olursa hemen oturun veya uzanın.',
                completed: false,
              ),
            ],
          ),
        );

  void activateForNewDonation() {
    state = state.copyWith(
      isActive: true,
      donationCompletedAt: DateTime.now(),
      waterIntakeMl: 250,
      items: state.items.map((e) => e.copyWith(completed: false)).toList(),
    );
  }

  void addWaterGlass({int ml = 250}) {
    final next = (state.waterIntakeMl + ml).clamp(0, 4000);
    state = state.copyWith(waterIntakeMl: next);
  }

  void toggleItem(String id) {
    state = state.copyWith(
      items: [
        for (final item in state.items)
          if (item.id == id)
            item.copyWith(completed: !item.completed)
          else
            item,
      ],
    );
  }
}

final recoveryCoachProvider =
    StateNotifierProvider<RecoveryCoachNotifier, RecoveryCoachState>(
  (ref) => RecoveryCoachNotifier(),
);
