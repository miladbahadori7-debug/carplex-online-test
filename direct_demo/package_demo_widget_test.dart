import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carplex_demo_ci/package_demo_page.dart';
import 'package:carplex_demo_ci/purchase_preview.dart';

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

  testWidgets('Purchase form registers and signs in without granting packages', (tester) async {
    final previous = HttpOverrides.current;
    HttpOverrides.global = LocalHttp();
    addTearDown(() => HttpOverrides.global = previous);
    await tester.binding.setSurfaceSize(const Size(900, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const number = '09000000061';
    const password = 'carplex-widget-demo-password';
    final success = find.text('وارد حساب شدید. ثبت و پرداخت سفارش هنوز راه‌اندازی نشده است.');
    Finder field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label);
    Future<void> submit(String title, Finder result) async {
      final button = find.widgetWithText(FilledButton, title);
      await tester.ensureVisible(button);
      await tester.runAsync(() => tester.tap(button));
      for (var i = 0; i < 140 && result.evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(result, findsOneWidget, reason: 'Unexpected result after $title');
    }

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
        onPressed: () => showPurchasePreview(context, 'مالتی‌پلکس فرانسه'),
        child: const Text('باز کردن پکیج'),
      ),
    ))));
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('باز کردن پکیج'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ادامهٔ خرید'));
    await tester.pumpAndSettle();
    await tester.enterText(field('نام'), 'کاربر');
    await tester.enterText(field('نام خانوادگی'), 'آزمایشی');
    await tester.enterText(field('شماره موبایل'), '۰۹۰۰۰۰۰۰۰۶۱');
    await tester.enterText(field('رمز عبور'), password);
    await submit('ثبت‌نام', success);

    final signOut = find.text('خروج از حساب آزمایشی');
    await tester.ensureVisible(signOut);
    await tester.tap(signOut);
    await tester.pump();
    expect(success, findsNothing);
    expect(field('نام'), findsNothing);
    await tester.enterText(field('رمز عبور'), 'incorrect-demo-password');
    await submit('ورود', find.text('شماره یا رمز عبور درست نیست.'));
    await tester.enterText(field('رمز عبور'), password);
    await submit('ورود', success);

    final accountToken = await tester.runAsync(() async {
      final base = Uri.parse('http://127.0.0.1:8765');
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      try {
        final login = await client.postUrl(base.replace(path: '/login'));
        final data = utf8.encode(jsonEncode({'account': number, 'password': password}));
        login.headers.contentType = ContentType.json;
        login.contentLength = data.length;
        login.add(data);
        final response = await login.close().timeout(const Duration(seconds: 5));
        final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 5));
        expect(response.statusCode, 200);
        final token = (jsonDecode(body) as Map)['token'] as String;
        for (final entry in {'/my-packages': 200, '/content/france': 403}.entries) {
          final request = await client.getUrl(base.replace(path: entry.key));
          request.headers.set('Authorization', 'Bearer $token');
          final result = await request.close().timeout(const Duration(seconds: 5));
          final text = await result.transform(utf8.decoder).join().timeout(const Duration(seconds: 5));
          expect(result.statusCode, entry.value);
          if (entry.key == '/my-packages') expect(jsonDecode(text), isEmpty);
        }
        return token;
      } finally {
        client.close(force: true);
      }
    });
    expect(accountToken, isNotNull);

    Future<void> waitForAccess(Finder finder) async {
      for (var i = 0; i < 140 && finder.evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(finder, findsOneWidget, reason: 'Expected state on the package access screen');
    }

    // Dispose the purchase navigator and its pushed form before opening
    // the standalone package screen in this test.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() => tester.pumpWidget(const MaterialApp(home: PackageDemoPage())));
    await waitForAccess(find.text('حالت مهمان'));
    await tester.enterText(find.byType(TextField), accountToken!);
    final refresh = find.widgetWithText(FilledButton, 'بررسی / تازه‌سازی دسترسی');
    await tester.runAsync(() => tester.tap(refresh));
    await tester.pump();
    await waitForAccess(find.text('حساب آزمایشی متصل است'));
    expect(find.text('قفل'), findsNWidgets(3));
    expect(find.text('فعال'), findsNothing);

    final tokens = jsonDecode(File(Platform.environment['DEMO_LOG']!).readAsLinesSync()[1]) as Map;
    final activated = await tester.runAsync(() async {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      try {
        final request = await client.postUrl(Uri.parse('http://127.0.0.1:8765/admin/activate'));
        request.headers.set('Authorization', 'Bearer ${tokens['admin']}');
        request.headers.contentType = ContentType.json;
        final data = utf8.encode(jsonEncode({'account': number, 'package': 'france'}));
        request.contentLength = data.length;
        request.add(data);
        final response = await request.close().timeout(const Duration(seconds: 5));
        final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 5));
        expect(response.statusCode, 200, reason: 'Activating France: $body');
        return true;
      } finally {
        client.close(force: true);
      }
    });
    expect(activated, isTrue);

    await tester.runAsync(() => tester.tap(refresh));
    await tester.pump();
    final france = find.widgetWithText(ListTile, 'مالتی‌پلکس فرانسه');
    await waitForAccess(find.descendant(of: france, matching: find.text('فعال')));
    expect(find.text('فعال'), findsOneWidget);
    expect(find.text('قفل'), findsNWidgets(2));
    final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect(tiles.where((tile) => tile.onTap == null), hasLength(2));
    await tester.runAsync(() => tester.tap(france));
    await tester.pump();
    await waitForAccess(find.text('نمونهٔ آزمایشی؛ بدون فایل واقعی'));

    final recovered = await tester.runAsync(() async {
      final base = Uri.parse('http://127.0.0.1:8765');
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      Future<dynamic> call(String path, int expected, {Map<String, String>? data, String? token}) async {
        final uri = base.replace(path: path);
        final request = data == null ? await client.getUrl(uri) : await client.postUrl(uri);
        if (token != null) request.headers.set('Authorization', 'Bearer $token');
        if (data != null) {
          final bytes = utf8.encode(jsonEncode(data));
          request.headers.contentType = ContentType.json;
          request.contentLength = bytes.length;
          request.add(bytes);
        }
        final response = await request.close().timeout(const Duration(seconds: 5));
        final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 5));
        expect(response.statusCode, expected, reason: 'Recovery flow: $path');
        return jsonDecode(body);
      }

      try {
        final link = await call('/admin/reset-link', 200,
          data: {'account': number}, token: tokens['admin'] as String) as Map;
        final resetToken = Uri.parse(link['link'] as String).fragment;
        expect(resetToken, isNotEmpty);
        const newPassword = 'carplex-recovered-demo-password';
        final reset = {'token': resetToken, 'password': newPassword};
        await call('/reset', 200, data: reset);
        await call('/reset', 400, data: reset);
        await call('/my-packages', 401, token: accountToken);
        await call('/login', 401, data: {'account': number, 'password': password});
        final login = await call('/login', 200,
          data: {'account': number, 'password': newPassword}) as Map;
        final freshToken = login['token'] as String;
        expect(await call('/my-packages', 200, token: freshToken), ['france']);
        await call('/content/france', 200, token: freshToken);
        await call('/content/max3', 403, token: freshToken);
        return true;
      } finally {
        client.close(force: true);
      }
    });
    expect(recovered, isTrue, reason: 'The registered account must keep its package after password recovery');
  });
}
