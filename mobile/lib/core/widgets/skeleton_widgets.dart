import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Hafif pulse animasyonlu iskelet kutusu (`Skeleton Screen`).
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 12,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.35, end: 0.75).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final box = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: const Color(0xFFCBD5E1),
        borderRadius: BorderRadius.circular(widget.borderRadius),
      ),
    );
    if (reduceMotion) {
      if (_controller.isAnimating) {
        _controller.stop();
      }
      return Opacity(opacity: 0.55, child: box);
    }
    if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _opacity,
        child: box,
      ),
    );
  }
}

/// Canlı harita yüklenirken gösterilen iskelet ekranı.
class MapSkeletonView extends StatelessWidget {
  const MapSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: const [
              Expanded(child: SkeletonBox(height: 48, borderRadius: 24)),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: SkeletonBox(height: 48, borderRadius: 24)),
              SizedBox(width: AppSpacing.sm),
              Expanded(child: SkeletonBox(height: 48, borderRadius: 24)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Expanded(
            flex: 3,
            child: SkeletonBox(height: 280, borderRadius: 16),
          ),
          const SizedBox(height: AppSpacing.md),
          const SkeletonBox(height: 20, width: 180, borderRadius: 8),
          const SizedBox(height: AppSpacing.sm),
          const SkeletonBox(height: 84, borderRadius: 16),
          const SizedBox(height: AppSpacing.sm),
          const SkeletonBox(height: 84, borderRadius: 16),
        ],
      ),
    );
  }
}

/// Acil talep veya yakın merkez listesi yüklenirken gösterilen iskelet ekranı.
class RequestListSkeleton extends StatelessWidget {
  const RequestListSkeleton({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm + 4),
      itemBuilder: (_, __) {
        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: const Row(
            children: [
              SkeletonBox(width: 52, height: 52, borderRadius: 14),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(height: 16, width: 180, borderRadius: 6),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonBox(height: 12, width: 130, borderRadius: 6),
                  ],
                ),
              ),
              SizedBox(width: AppSpacing.sm),
              SkeletonBox(width: 64, height: 28, borderRadius: 14),
            ],
          ),
        );
      },
    );
  }
}
