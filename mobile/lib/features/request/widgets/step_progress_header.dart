import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// 3 Adım Kuralı görsel ilerleme göstergesi.
class StepProgressHeader extends StatelessWidget {
  const StepProgressHeader({
    super.key,
    required this.currentStep,
  });

  final int currentStep;

  static const _labels = [
    '1. Kan & Aciliyet',
    '2. Konum',
    '3. Onay',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 4,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceWhite,
        border: Border(
          bottom: BorderSide(color: AppTheme.borderLight),
        ),
      ),
      child: Row(
        children: List.generate(_labels.length, (index) {
          final isActive = index == currentStep;
          final isCompleted = index < currentStep;
          final color = isActive || isCompleted
              ? AppTheme.primaryRed
              : const Color(0xFF94A3B8);

          return Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (index > 0)
                      Expanded(
                        child: Container(
                          height: 3,
                          color: isCompleted || isActive
                              ? AppTheme.primaryRed
                              : AppTheme.borderLight,
                        ),
                      ),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isActive || isCompleted
                            ? AppTheme.primaryRed
                            : AppTheme.backgroundLight,
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 2),
                      ),
                      child: Center(
                        child: isCompleted
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              )
                            : Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isActive
                                      ? Colors.white
                                      : AppTheme.slateMuted,
                                ),
                              ),
                      ),
                    ),
                    if (index < _labels.length - 1)
                      Expanded(
                        child: Container(
                          height: 3,
                          color: isCompleted
                              ? AppTheme.primaryRed
                              : AppTheme.borderLight,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Text(
                  _labels[index],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive ? AppTheme.darkNavy : AppTheme.slateMuted,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
