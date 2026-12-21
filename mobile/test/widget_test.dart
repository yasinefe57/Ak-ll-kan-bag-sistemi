import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/features/auth/presentation/auth_page.dart';
import 'package:akilli_kan_bagisi/main.dart';

void main() {
  testWidgets('Uygulama duman testi: açılışta AuthPage sorunsuz yüklenir',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AkilliKanBagisiApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AuthPage), findsOneWidget);
    expect(find.text('Hesabınıza Giriş Yapın'), findsOneWidget);
  });
}
