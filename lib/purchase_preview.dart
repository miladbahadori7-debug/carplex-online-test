import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

String _session = '';
String get demoAccountSession => _session;
const _base = String.fromEnvironment('CARPLEX_DEMO_URL', defaultValue: 'http://127.0.0.1:8765');

Future<void> showPurchasePreview(BuildContext context, String packageName) async {
  final proceed = await showDialog<bool>(context: context, builder: (dialog) =>
    AlertDialog(title: Text(packageName),
      content: const Text('این بخش در پکیج پولی قرار دارد. برای دیدن بخش‌های رایگان نیازی به حساب نیست.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('فعلاً نه')),
        FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('ادامهٔ خرید')),
      ]));
  if (proceed != true || !context.mounted) return;
  if (_session.isNotEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('وارد حساب هستید. خرید واقعی هنوز راه‌اندازی نشده است.')));
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => _AccountPreview(packageName: packageName),
  ));
}

class _AccountPreview extends StatefulWidget {
  const _AccountPreview({required this.packageName});
  final String packageName;
  @override
  State<_AccountPreview> createState() => _AccountPreviewState();
}

class _AccountPreviewState extends State<_AccountPreview> {
  bool signUp = true, busy = false;
  String status = '';
  final first = TextEditingController(), last = TextEditingController(),
      phone = TextEditingController(), password = TextEditingController();

  @override
  void dispose() {
    for (final controller in [first, last, phone, password]) { controller.dispose(); }
    super.dispose();
  }

  Future<void> submit() async {
    var number = phone.text.trim();
    for (var i = 0; i < 10; i++) {
      number = number.replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i').replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
    }
    if (!RegExp(r'^09[0-9]{9}$').hasMatch(number) || password.text.runes.length < 12 ||
        (signUp && (first.text.trim().isEmpty || last.text.trim().isEmpty))) {
      setState(() => status = 'اطلاعات را کامل وارد کنید. رمز باید حداقل ۱۲ نویسه باشد.');
      return;
    }
    setState(() { busy = true; status = ''; });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final base = Uri.parse(_base);
      if (base.scheme != 'http' || !['127.0.0.1', '10.0.2.2'].contains(base.host)) {
        throw const FormatException('Local demo only');
      }
      final request = await client.postUrl(base.replace(path: signUp ? '/register' : '/login'));
      request.followRedirects = false;
      request.headers.contentType = ContentType.json;
      final data = utf8.encode(jsonEncode({'account': number, 'password': password.text,
        if (signUp) 'first': first.text.trim(), if (signUp) 'last': last.text.trim()}));
      request.contentLength = data.length;
      request.add(data);
      final response = await request.close().timeout(const Duration(seconds: 5));
      final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 5));
      if (!mounted) return;
      if (response.statusCode == (signUp ? 201 : 200)) {
        _session = (jsonDecode(body) as Map)['token'] as String;
        password.clear();
        setState(() => status = 'وارد حساب شدید. ثبت و پرداخت سفارش هنوز راه‌اندازی نشده است.');
      } else {
        setState(() => status = response.statusCode == 409 ? 'این شماره قبلاً ثبت شده؛ گزینهٔ ورود را بزنید.'
          : response.statusCode == 401 ? 'شماره یا رمز عبور درست نیست.' : 'اطلاعات ثبت‌نام پذیرفته نشد.');
      }
    } catch (_) {
      if (mounted) setState(() => status = 'ارتباط با سرور آزمایشی برقرار نشد.');
    } finally {
      client.close(force: true);
      if (mounted) setState(() => busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(signUp ? 'ثبت‌نام' : 'ورود')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      Text('پکیج انتخابی: ${widget.packageName}'),
      const Text('نسخهٔ محلی آزمایشی؛ شماره و رمز واقعی وارد نکنید. شماره تأیید پیامکی نمی‌شود.'),
      const SizedBox(height: 16),
      if (signUp) ...[
        TextField(controller: first, enabled: !busy, maxLength: 60, decoration: const InputDecoration(labelText: 'نام')),
        TextField(controller: last, enabled: !busy, maxLength: 60, decoration: const InputDecoration(labelText: 'نام خانوادگی')),
      ],
      TextField(controller: phone, enabled: !busy, keyboardType: TextInputType.phone,
        decoration: const InputDecoration(labelText: 'شماره موبایل')),
      TextField(controller: password, enabled: !busy, obscureText: true, autocorrect: false,
        enableSuggestions: false, maxLength: 128, decoration: const InputDecoration(labelText: 'رمز عبور')),
      const SizedBox(height: 16),
      FilledButton(onPressed: busy || _session.isNotEmpty ? null : submit, child: Text(signUp ? 'ثبت‌نام' : 'ورود')),
      Text(status),
      if (_session.isNotEmpty)
        TextButton(onPressed: () => setState(() {
          _session = '';
          signUp = false;
          status = '';
          password.clear();
        }), child: const Text('خروج از حساب آزمایشی')),
      if (!signUp)
        TextButton(onPressed: () => showDialog<void>(context: context, builder: (dialog) => AlertDialog(
          title: const Text('بازیابی رمز عبور'),
          content: const Column(mainAxisSize: MainAxisSize.min, children: [
            Text('اگر رمز عبور را فراموش کرده‌اید، با مهندس بهادری (پشتیبانی کارپلکس) تماس بگیرید.'),
            SizedBox(height: 8),
            SelectableText('09378160679', textDirection: TextDirection.ltr),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('بستن'))],
        )), child: const Text('رمز عبور را فراموش کرده‌ام')),
      TextButton(onPressed: busy || _session.isNotEmpty ? null : () => setState(() { signUp = !signUp; status = ''; password.clear(); }),
        child: Text(signUp ? 'قبلاً حساب ساخته‌ام' : 'ساخت حساب')),
    ]),
  );
}
