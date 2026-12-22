import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/app_localizations.dart';
import 'core/theme/accessibility_provider.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_page.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/home/home_page.dart';
import 'features/notifications/services/push_notification_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (_) {
      // Firebase yapılandırılmamış yerel ortamlarda sessizce devam edilir.
    }
  }

  runApp(
    const ProviderScope(
      child: AkilliKanBagisiApp(),
    ),
  );
}

class AkilliKanBagisiApp extends ConsumerWidget {
  const AkilliKanBagisiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuthenticated = ref.watch(
      authProvider.select((s) => s.isAuthenticated),
    );
    final a11y = ref.watch(accessibilityProvider);
    final l10n = ref.watch(l10nProvider);

    return MaterialApp(
      title: l10n.t('app_title'),
      debugShowCheckedModeBanner: false,
      theme: a11y.highContrast ? AppTheme.highContrastTheme : AppTheme.lightTheme,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(a11y.textScale.factor),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: isAuthenticated ? const HomePage() : const AuthPage(),
    );
  }
}
