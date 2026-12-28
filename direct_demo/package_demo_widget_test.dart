import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carplex_demo_ci/package_demo_page.dart';

class LocalHttp extends HttpOverrides {}

void main() {
  testWidgets('Guest and two accounts see the actual server grants', (tester) async {
    final previous = HttpOverrides.current;
    HttpOverrides.global = LocalHttp();
    addTearDown(() => HttpOverrides.global = previous);
    final tokens = jsonDecode(File(Platform.environment['DEMO_LOG']!).readAsLinesSync()[1]) as Map;
    final seeded = await tester.runAsync(() async {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      try {
        for (final package in ['france', 'max3']) {
          final req = await client.postUrl(Uri.parse('http://127.0.0.1:8765/admin/activate'));
          req.headers.set('Authorization', 'Bearer ${tokens['admin']}');
          final payload = utf8.encode(jsonEncode({'account': 'test-a', 'package': package}));
          req.headers.contentType = ContentType.json;
          req.contentLength = payload.length;
          req.add(payload);
          final response = await req.close().timeout(const Duration(seconds: 5));
          final body = await response.transform(utf8.decoder).join();
          expect(response.statusCode, 200, reason: 'Activating $package: $body');
        }
        return true;
      } finally {
        client.close(force: true);
      }
    });
    expect(seeded, isTrue, reason: 'Package activation must succeed before testing the UI');
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 20));
        if (finder.evaluate().isNotEmpty) return;
      }
      expect(finder, findsOneWidget);
    }
    await tester.runAsync(() => tester.pumpWidget(const MaterialApp(home: PackageDemoPage())));
    await waitFor(find.text('حالت مهمان'));
    expect(find.text('قفل'), findsNWidgets(3));
    Future<void> signIn(String account) async {
      await tester.enterText(find.byType(TextField), tokens[account] as String);
      await tester.runAsync(() => tester.tap(find.text('بررسی / تازه‌سازی دسترسی')));
      await tester.pump();
      await waitFor(find.text('حساب آزمایشی متصل است'));
    }
    await signIn('test-a');
    expect(find.text('فعال'), findsNWidgets(2));
    expect(find.text('قفل'), findsOneWidget);
    await tester.runAsync(() => tester.tap(find.text('مالتی‌پلکس فرانسه')));
    await tester.pump();
    await waitFor(find.text('نمونهٔ آزمایشی؛ بدون فایل واقعی'));
    await tester.runAsync(() => tester.tap(find.text('بستن')));
    await waitFor(find.byWidgetPredicate((widget) =>
      widget is FilledButton && widget.enabled &&
      widget.child is Text &&
      (widget.child as Text).data == 'بررسی / تازه‌سازی دسترسی',
    ));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(AlertDialog), findsNothing);
    await signIn('test-b');
    expect(find.text('قفل'), findsNWidgets(3));
    expect(find.text('فعال'), findsNothing);
  });
}
