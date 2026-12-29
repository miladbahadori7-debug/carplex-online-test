import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import 'purchase_preview.dart' show demoAccountSession;

// Loopback for desktop; Android Emulator reaches its host at 10.0.2.2.
const _base = String.fromEnvironment('CARPLEX_DEMO_URL');

class PackageDemoPage extends StatefulWidget {
  const PackageDemoPage({super.key});
  @override
  State<PackageDemoPage> createState() => _PackageDemoPageState();
}

class _PackageDemoPageState extends State<PackageDemoPage> {
  final _token = TextEditingController();
  Map<String, dynamic> _catalog = {};
  Set<String> _owned = {};
  String _session = '';
  String _status = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh(demoAccountSession);
  }

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  Future<dynamic> _get(String path, String token) async {
    final base = Uri.parse(_base.isEmpty ? 'http://127.0.0.1:8765' : _base);
    if (base.scheme != 'http' || !['127.0.0.1', '10.0.2.2'].contains(base.host)) {
      throw const FormatException('Only local demo hosts are allowed');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final request = await client.getUrl(base.replace(path: path));
      request.followRedirects = false;
      if (token.isNotEmpty) request.headers.set('Authorization', 'Bearer $token');
      final response = await request.close().timeout(const Duration(seconds: 5));
      final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) throw HttpException('HTTP ${response.statusCode}');
      return jsonDecode(body);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _refresh(String token) async {
    setState(() { _busy = true; _owned = {}; _session = ''; _status = ''; });
    try {
      final catalog = Map<String, dynamic>.from(await _get('/packages', '') as Map);
      if (!mounted) return;
      setState(() => _catalog = catalog);
      final owned = token.isEmpty ? <String>{} : Set<String>.from(await _get('/my-packages', token) as List);
      if (!mounted) return;
      setState(() { _owned = owned; _session = token; _status = token.isEmpty ? 'حالت مهمان' : 'حساب آزمایشی متصل است'; });
    } catch (error) {
      final reason = switch (error) {
        SocketException() => 'ارتباط برنامه با سرور برقرار نشد.',
        HttpException(message: 'HTTP 401' || 'HTTP 403') => 'سرور دسترسی را رد کرد.',
        HttpException(:final message) => 'خطای درخواست به سرور (${RegExp(r"^HTTP [0-9]{3}$").hasMatch(message) ? message : "HTTP"}).',
        FormatException() || TypeError() => 'آدرس یا قالب پاسخ سرور معتبر نیست.',
        TimeoutException() => 'سرور در زمان تعیین‌شده پاسخ نداد.',
        _ => 'درخواست برنامه ناموفق بود.',
      };
      if (mounted) setState(() => _status = reason);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(String id, String title) async {
    setState(() => _busy = true);
    try {
      final data = await _get('/content/${Uri.encodeComponent(id)}', _session) as Map;
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (dialog) => AlertDialog(
        title: Text(title), content: Text(data['content'].toString()),
        actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('بستن'))],
      ));
    } catch (_) {
      if (mounted) setState(() => _status = 'محتوا باز نشد؛ وضعیت دسترسی را به‌روزرسانی کنید.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تست دسترسی پکیج‌ها')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('دسترسی حساب پس از ورود خودکار بررسی می‌شود. کادر زیر فقط برای کلید حساب آزمایشی است.'),
      TextField(controller: _token, enabled: !_busy, obscureText: true, autocorrect: false,
        enableSuggestions: false, decoration: const InputDecoration(labelText: 'کلید حساب آزمایشی')),
      FilledButton(onPressed: _busy ? null : () {
        final manualToken = _token.text.trim();
        _refresh(manualToken.isEmpty ? demoAccountSession : manualToken);
      }, child: const Text('بررسی / تازه‌سازی دسترسی')),
      TextButton(onPressed: _busy ? null : () { _token.clear(); _refresh(''); }, child: const Text('نمایش به‌عنوان مهمان')),
      if (_busy) const LinearProgressIndicator(),
      Text(_status),
      for (final entry in _catalog.entries) ListTile(
        title: Text(entry.value.toString()),
        leading: Icon(_owned.contains(entry.key) ? Icons.lock_open : Icons.lock_outline),
        subtitle: Text(_owned.contains(entry.key) ? 'فعال' : 'قفل'),
        onTap: !_busy && _owned.contains(entry.key) ? () => _open(entry.key, entry.value.toString()) : null,
      ),
    ]),
  );
}
