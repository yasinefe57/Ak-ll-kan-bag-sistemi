import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/main.dart';

void main() {
  testWidgets('Uygulama başlangıç ve tema doğrulama testi', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AkilliKanBagisiApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
