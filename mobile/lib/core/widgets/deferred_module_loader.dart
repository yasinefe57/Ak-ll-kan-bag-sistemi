import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'skeleton_widgets.dart';

/// Dart `deferred as` kütüphanelerini tek seferlik yükleyen ve önbellekleyen
/// hafif lazy-load kabuğu. Web'de gerçek JS code-splitting sağlar; yüklendikten
/// sonra sekmeler arası geçişlerde sıfır bekleme ile senkron render eder.
class DeferredModuleLoader extends StatefulWidget {
  const DeferredModuleLoader({
    super.key,
    required this.moduleKey,
    required this.loadLibrary,
    required this.builder,
    this.loadingLabel = 'Modül yükleniyor...',
  });

  final String moduleKey;
  final Future<void> Function() loadLibrary;
  final WidgetBuilder builder;
  final String loadingLabel;

  static final Set<String> _loadedKeys = <String>{};
  static final Map<String, Future<void>> _inFlight = <String, Future<void>>{};

  /// Testlerde önbelleği sıfırlamak için yardımcı metot.
  @visibleForTesting
  static void resetCacheForTest() {
    _loadedKeys.clear();
    _inFlight.clear();
  }

  @override
  State<DeferredModuleLoader> createState() => _DeferredModuleLoaderState();
}

class _DeferredModuleLoaderState extends State<DeferredModuleLoader> {
  Future<void>? _future;

  @override
  void initState() {
    super.initState();
    _ensureLoaded();
  }

  @override
  void didUpdateWidget(covariant DeferredModuleLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.moduleKey != widget.moduleKey) {
      _ensureLoaded();
    }
  }

  void _ensureLoaded() {
    if (DeferredModuleLoader._loadedKeys.contains(widget.moduleKey)) {
      _future = null;
      return;
    }
    _future = DeferredModuleLoader._inFlight.putIfAbsent(
      widget.moduleKey,
      () => widget.loadLibrary().then((_) {
        DeferredModuleLoader._loadedKeys.add(widget.moduleKey);
        DeferredModuleLoader._inFlight.remove(widget.moduleKey);
      }).catchError((Object err, StackTrace st) {
        DeferredModuleLoader._inFlight.remove(widget.moduleKey);
        Error.throwWithStackTrace(err, st);
      }),
    );
  }

  void _retry() {
    DeferredModuleLoader._inFlight.remove(widget.moduleKey);
    DeferredModuleLoader._loadedKeys.remove(widget.moduleKey);
    setState(_ensureLoaded);
  }

  @override
  Widget build(BuildContext context) {
    if (DeferredModuleLoader._loadedKeys.contains(widget.moduleKey)) {
      return widget.builder(context);
    }

    return FutureBuilder<void>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError) {
          return widget.builder(context);
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 40,
                    color: AppTheme.primaryRed,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Modül yüklenirken bir sorun oluştu.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Tekrar Dene'),
                  ),
                ],
              ),
            ),
          );
        }
        return Semantics(
          label: widget.loadingLabel,
          child: const RequestListSkeleton(itemCount: 3),
        );
      },
    );
  }
}
