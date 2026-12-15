import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_provider.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/home/home_page.dart';

void main() {
  runApp(const ProviderScope(child: AkilliKanBagisiApp()));
}

class AkilliKanBagisiApp extends ConsumerWidget {
  const AkilliKanBagisiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuthenticated =
        ref.watch(authProvider.select((s) => s.isAuthenticated));

    return MaterialApp(
      title: 'Akıllı Kan Bağışı',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: isAuthenticated ? const HomePage() : const LoginScreen(),
    );
  }
}
