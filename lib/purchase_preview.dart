import 'package:flutter/material.dart';

Future<void> showPurchasePreview(BuildContext context, String packageName) async {
  final proceed = await showDialog<bool>(context: context, builder: (dialog) =>
    AlertDialog(title: Text(packageName),
      content: const Text('این بخش در پکیج پولی قرار دارد. برای دیدن بخش‌های رایگان نیازی به حساب نیست.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('فعلاً نه')),
        FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('ادامهٔ خرید')),
      ]));
  if (proceed != true || !context.mounted) return;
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
  bool signUp = true;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(signUp ? 'ثبت‌نام' : 'ورود')),
    body: ListView(padding: const EdgeInsets.all(24), children: [
      Text('پکیج انتخابی: ${widget.packageName}'),
      const Text('نسخهٔ نمایشی: اطلاعات واقعی وارد نکنید. ثبت حساب و خرید هنوز متصل نیستند.'),
      const SizedBox(height: 16),
      if (signUp) ...const [
        TextField(key: ValueKey('first-name'), decoration: InputDecoration(labelText: 'نام')),
        TextField(key: ValueKey('last-name'), decoration: InputDecoration(labelText: 'نام خانوادگی')),
      ],
      const TextField(key: ValueKey('phone'), keyboardType: TextInputType.phone,
        decoration: InputDecoration(labelText: 'شماره موبایل')),
      const TextField(key: ValueKey('password'), obscureText: true, autocorrect: false,
        enableSuggestions: false, decoration: InputDecoration(labelText: 'رمز عبور')),
      const SizedBox(height: 16),
      FilledButton(onPressed: null, child: Text(signUp ? 'ثبت‌نام' : 'ورود')),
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
      TextButton(onPressed: () => setState(() => signUp = !signUp),
        child: Text(signUp ? 'قبلاً حساب ساخته‌ام' : 'ساخت حساب')),
    ]),
  );
}
