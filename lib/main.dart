import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'bazaar_purchase.dart';

const hyundaiKia = 'هیوندا و کیا';
const systems = [
  'ماکس فاز صفر', 'مالتی‌پلکس فرانسه', 'مالتی‌پلکس سازه پویش',
  'مالتی‌پلکس اکوماکس کروز', 'مالتی‌پلکس SMS', 'تک‌نود کروز',
  'تک‌نود سازه پویش', 'سیستم هوشمند CEC', 'مالتی‌پلکس سایپا', hyundaiKia,
];
const titles = ['معرفی', 'عیب‌یابی', 'نقشه‌ها', 'عیوب شایع', 'تعمیر نود', 'جعبه فیوز', 'پیکره‌بندی'];
const icons = [Icons.menu_book_outlined, Icons.monitor_heart_outlined,
  Icons.account_tree_outlined, Icons.warning_amber_rounded, Icons.memory_outlined,
  Icons.electrical_services, Icons.settings_outlined];
const sectionColors = [Color(0xFF24569B), Color(0xFF007561), Color(0xFF6041A1),
  Color(0xFF995107), Color(0xFF9B365D), Color(0xFF275F91), Color(0xFF11665C)];
const gold = Color(0xFFFFCD65);
const frenchDiagnostics = [
  'استارت', 'برف‌پاک‌کن عقب', 'چراغ ترمز', 'چراغ دنده عقب (گیربکس دستی)',
  'نور پایین', 'نور بالا', 'گرم‌کن شیشه عقب',
  'شیشه‌بالابر عقب', 'قفل مرکزی', 'کولر', 'راهنما و فلاشر',
  'شیشه‌بالابر جلو', 'چراغ کوچک', 'مه‌شکن عقب',
  'فن خنک‌کننده J34 و J35', 'مه‌شکن جلو',
  'فن خنک‌کننده S2000 و Bosch ME744', 'برف‌پاک‌کن جلو', 'شیشه‌شور', 'بوق',
  'شناور داخل باک',
];

const diagnosticIcons = <IconData>[
  Icons.bolt, Icons.wash, Icons.stop_circle_outlined, Icons.keyboard_return,
  Icons.south_east, Icons.east, Icons.waves, Icons.arrow_upward,
  Icons.lock_outline, Icons.ac_unit, Icons.swap_horiz, Icons.swap_vert,
  Icons.lightbulb_outline, Icons.blur_on, Icons.air, Icons.foggy,
  Icons.toys, Icons.cleaning_services, Icons.water_drop_outlined,
  Icons.campaign_outlined, Icons.local_gas_station_outlined,
];

class PartSketch extends CustomPainter {
  const PartSketch(this.index, this.color);
  final int index;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32, size.height / 32);
    final p = Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = 1.8..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    void line(double x, double y, double a, double b) =>
      canvas.drawLine(Offset(x, y), Offset(a, b), p);
    void box(double x, double y, double w, double h) => canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), const Radius.circular(2)), p);
    if (index == 0) {
      box(3, 14, 17, 11); box(7, 8, 12, 6); box(20, 16, 5, 7);
      line(25, 19.5, 29, 19.5); line(29, 17, 29, 22);
      line(7, 8, 7, 5); line(6, 24, 6, 15);
    } else if (index == 1 || index == 17) {
      final windshield = Path()..moveTo(3, 24)..lineTo(6, 10)
        ..quadraticBezierTo(16, 5, 26, 10)..lineTo(29, 24)..close();
      canvas.drawPath(windshield, p);
      line(16, 24, index == 1 ? 12 : 20, 16);
      line(9, 18, 23, 14);
      if (index == 17) line(9, 23, 12, 19);
    } else if (index == 2 || index == 3) {
      box(4, 11, 24, 11);
      line(16, 11, 16, 22);
      if (index == 2) {
        line(8, 15, 12, 15); line(8, 18, 12, 18);
        line(20, 15, 24, 15); line(20, 18, 24, 18);
      } else {
        line(10, 16, 23, 16); line(10, 16, 13, 13); line(10, 16, 13, 19);
      }
    }
  }
  @override
  bool shouldRepaint(covariant PartSketch oldDelegate) =>
    index != oldDelegate.index || color != oldDelegate.color;
}

void main() => runApp(MaterialApp(
  locale: const Locale('fa'), supportedLocales: const [Locale('fa')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  title: 'کارپلکس', debugShowCheckedModeBanner: false,
  theme: ThemeData(fontFamily: 'BTitr', colorScheme: ColorScheme.fromSeed(seedColor: gold,
    brightness: Brightness.dark), scaffoldBackgroundColor: const Color(0xFF111318)),
  builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
  home: const Startup(),
));

class Startup extends StatefulWidget {
  const Startup({super.key});
  @override
  State<Startup> createState() => _StartupState();
}

class _StartupState extends State<Startup> {
  bool ready = false;
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 950), () {
      if (mounted) setState(() => ready = true);
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ready || MediaQuery.of(context).disableAnimations) return const Home();
    return Scaffold(
      backgroundColor: const Color(0xFF151922),
      body: Center(child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.42, end: 1.0),
        duration: const Duration(milliseconds: 780),
        curve: Curves.easeOutCubic,
        builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
        child: Image.asset('assets/carplex-launch.webp', width: 176, height: 176),
      )),
    );
  }
}

bool isFreeArticle(String system, String section, String title) =>
  system == systems[1] && (switch (section) {
    'عیب‌یابی' => title.trim() == 'استارت',
    'نقشه‌ها' => const {'توپولوژی شبکه', 'برف پاک کن جلو و عقب'}.contains(title.trim()),
    'عیوب شایع' => title.trim() == 'کولر با پنل دستی',
    _ => false,
  });

Future<void> showSubscriptionNotice(BuildContext context, {bool restoreOnly = false}) async {
  final buy = restoreOnly ? false : await showDialog<bool>(context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('دسترسی دائمی کارپلکس'),
      content: const Text('یک‌بار خرید کنید. اگر قبلاً خرید کرده‌اید، با همان حساب بازار خریدتان را بازیابی کنید.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('بستن')),
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('بازیابی خرید')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('خرید از بازار')),
      ],
    ));
  if (buy == null || !context.mounted) return;
  String message;
  try {
    final owned = await BazaarPurchase.check(buy: buy);
    message = owned ? 'دسترسی ویژه فعال شد.' : 'خریدی در حساب فعلی بازار پیدا نشد.';
  } catch (error) {
    final rawCode = error is PlatformException ? error.code : '';
    final code = error is TimeoutException ? 'TIMEOUT'
        : error is StateError ? 'STATE_ERROR'
        : RegExp(r'^[a-zA-Z0-9_.-]{1,40}$').hasMatch(rawCode) ? rawCode : 'UNKNOWN';
    message = 'خطای پرداخت | مرحله: ${BazaarPurchase.stage} | کد: $code';
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class Home extends StatelessWidget {
  const Home({super.key});
  void openSystem(BuildContext context, String system) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => system == hyundaiKia
        ? const LocalPage(title: hyundaiKia, body: Center(child: Text('به‌زودی ...')))
        : Details(system: system),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F7FA),
    appBar: AppBar(title: const Text('Carplex', style: TextStyle(
      fontFamily: 'Roboto', fontWeight: FontWeight.w800, letterSpacing: 1.2)), centerTitle: true,
      backgroundColor: const Color(0xFFFFD32A), foregroundColor: const Color(0xFF292000)),
    drawer: Drawer(
      backgroundColor: const Color(0xFFF0F6FC),
      surfaceTintColor: Colors.transparent,
      child: SafeArea(child: ListView(padding: const EdgeInsets.all(12), children: [
        Card(color: const Color(0xFF103B67), child: ListTile(
          leading: const Icon(Icons.bolt, color: gold),
          title: const Text('کارپلکس', style: TextStyle(color: Colors.white)),
        )),
        const SizedBox(height: 8),
        ListTile(
          textColor: const Color(0xFF182D44),
          title: const Text('بازیابی خرید'),
          onTap: () => showSubscriptionNotice(context, restoreOnly: true),
        ),
        for (final system in systems) Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: ListTile(
            tileColor: Colors.white,
            textColor: const Color(0xFF182D44),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: Text(system), onTap: () {
              Navigator.of(context).pop();
              openSystem(context, system);
            },
          ),
        ),
      ])),
    ),
    body: SafeArea(top: false, child: CustomScrollView(slivers: [
      const SliverToBoxAdapter(child: HomeSlides()),
      SliverToBoxAdapter(child: Card(
        color: Colors.white,
        margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        child: ListTile(
          iconColor: const Color(0xFF103B67),
          textColor: const Color(0xFF103B67),
          leading: const Icon(Icons.contact_phone_outlined),
          title: const Text('راه‌های ارتباطی'),
          trailing: const Icon(Icons.chevron_left),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const LocalPage(title: 'راه‌های ارتباطی', body: ContactDetails()),
          )),
        ),
      )),
      const SliverToBoxAdapter(child: HomeFeatures()),
      SliverPadding(padding: const EdgeInsets.fromLTRB(14, 14, 14, 28), sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12,
          mainAxisExtent: 122.0 + MediaQuery.textScalerOf(context).scale(40)),
        itemCount: systems.length,
        itemBuilder: (context, i) => SystemCard(index: i,
          onTap: () => openSystem(context, systems[i])),
      )),
    ])),
  );
}

class ContactDetails extends StatelessWidget {
  const ContactDetails({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      for (final (label, value) in const [
        ('شماره تماس بهادری', '09378160679'),
        ('شماره تماس کرمی', '09354004049'),
        ('آیدی اینستاگرام', 'miladcarplex'),
      ]) Card(color: Colors.white, child: ListTile(
        title: Text(label, style: const TextStyle(color: Color(0xFF182D44))),
        subtitle: SelectableText(value, textDirection: TextDirection.ltr,
          textAlign: TextAlign.right, style: const TextStyle(color: Color(0xFF103B67))),
      )),
    ],
  );
}

class LocalPage extends StatelessWidget {
  const LocalPage({required this.title, this.body, this.latinTitle = false});
  final String title;
  final Widget? body;
  final bool latinTitle;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F7FA),
    appBar: AppBar(title: Text(title, textDirection: latinTitle ? TextDirection.ltr : null,
      style: latinTitle ? const TextStyle(fontFamily: 'sans-serif') : null), centerTitle: true,
      backgroundColor: const Color(0xFFFFD32A), foregroundColor: const Color(0xFF292000)),
    body: body == null ? null : SafeArea(child: body!),
  );
}

class FrenchConfiguration extends StatelessWidget {
  const FrenchConfiguration({super.key});

  static const sections = <String, List<(String, String)>>{
    'قفل درها': [
      ('قفل کردن درها توسط ریموت کنترل', 'این گزینه فعال انتخاب شود.'),
      ('قفل اتوماتیک', 'در صورت فعال بودن، بعد از باز کردن قفل درها با ریموت، اگر راننده دری را باز نکند، درها به‌صورت اتوماتیک قفل می‌شوند.'),
      ('قفل شدن درها در زمان حرکت', 'در صورت فعال بودن، درهای خودرو پس از شروع حرکت قفل می‌شوند.'),
    ],
    'اطلاعات سوخت': [
      ('نوع سوخت', 'گزینهٔ بنزین (Petrol) انتخاب شود.'),
      ('نوع موتور', 'کدهای موتور: \u20667LZ\u2069، \u2066RFN\u2069، \u2066NFU\u2069 و \u2066N6A\u2069.'),
      ('درجهٔ مربوط به موتورهای الکل‌سوز', 'این گزینه غیرفعال انتخاب شود.'),
      ('ظرفیت باک', 'با توجه به ظرفیت باک، گزینهٔ 50 لیتر انتخاب شود.'),
      ('گاز CNG', 'برای پژو 206 صندوق‌دار دوگانه‌سوز J35 این گزینه فعال انتخاب شود. در صورت انتخاب اشتباه، خودرو روی گاز نمی‌رود.'),
    ],
    'گوناگون و متفرقه': [
      ('سمت غربیلک فرمان', 'گزینهٔ سمت چپ (Left hand) انتخاب شود.'),
      ('تعداد درها', 'برای هاچ‌بک (HB)، گزینهٔ saloon 5 door و برای صندوق‌دار (SD)، گزینهٔ saloon 4 door انتخاب شود.'),
      ('نوع شیشهٔ جلو', 'گزینهٔ tinted windscreen saloon or estate انتخاب شود.'),
      ('خودروی آموزش رانندگی', 'این گزینه غیرفعال انتخاب شود.'),
      ('مد کارخانه', 'این گزینه فعال انتخاب شود.'),
      ('دزدگیر اصلی پژو', 'این گزینه غیرفعال انتخاب شود.'),
      ('سیستم ثابت نگه‌دارندهٔ سرعت خودرو', 'اگر کروز کنترل روی خودرو نصب شده، این گزینه فعال انتخاب شود؛ در غیر این صورت، کروز کنترل عمل نمی‌کند.'),
      ('آموزش کلید', 'گزینهٔ Type texton (نوع کام 2000) انتخاب شود.'),
    ],
    'دزدگیر': [
      ('وجود دزدگیر', 'این گزینه غیرفعال انتخاب شود.'),
    ],
    'مد نمایشگاهی': [
      ('مد نمایشگاهی', 'در صورت فعال بودن، خودرو به حالت اقتصادی (ECO MODE) نمی‌رود و اگر سوئیچ باز بماند و چراغ‌ها روشن باشند، چراغ‌ها خاموش نمی‌شوند. این گزینه غیرفعال (Inactive) انتخاب شود.'),
    ],
    'کد شناسایی خودرو': [
      ('VIN', 'کد شناسایی 17 رقمیِ مختص هر خودرو که طبق متن منبع، در کنار پلاک شاسی نصب می‌شود.'),
    ],
  };

  static final _latin = RegExp(r'[A-Za-z0-9]+(?:[ -]+[A-Za-z0-9]+)*');

  Widget _text(String value, TextStyle style) {
    final normalized = value.replaceAll('هٔ', 'ه‌ی').replaceAll('ۀ', 'ه‌ی');
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in _latin.allMatches(normalized)) {
      if (match.start > start) {
        spans.add(TextSpan(text: normalized.substring(start, match.start)));
      }
      spans.add(TextSpan(text: match.group(0),
        style: const TextStyle(fontFamily: 'Roboto')));
      start = match.end;
    }
    if (start < normalized.length) {
      spans.add(TextSpan(text: normalized.substring(start)));
    }
    return Text.rich(TextSpan(children: spans), style: style);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? const Color(0xFF87DEC8) : const Color(0xFF006452);
    final ink = dark ? const Color(0xFFEEE8DB) : const Color(0xFF182D44);
    final body = TextStyle(fontFamily: 'BNazanin', fontWeight: FontWeight.bold,
      fontSize: 20, height: 1.7, color: ink);
    final heading = body.copyWith(color: accent, fontSize: 26, height: 1.4);
    return ColoredBox(
      color: dark ? const Color(0xFF151619) : const Color(0xFFF6F7FA),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: accent.withAlpha(22),
              border: Border.all(color: accent.withAlpha(65)),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('مالتی‌پلکس فرانسه', style: heading.copyWith(fontSize: 19)),
                _text('راهنمای پیکره‌بندی پژو 206', heading.copyWith(fontSize: 29)),
                const SizedBox(height: 8),
                Text('پیش از تغییر تنظیمات، گزینه‌ها را با نسخه و تجهیزات خودرو تطبیق دهید.',
                  style: body),
              ],
            ),
          ),
          for (final section in sections.entries) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: accent.withAlpha(16),
                border: Border(right: BorderSide(color: accent, width: 3))),
              child: Text(section.key, style: heading),
            ),
            for (final (label, detail) in section.value) ...[
              const SizedBox(height: 12),
              _text(label, heading.copyWith(fontSize: 22)),
              _text(detail, body),
            ],
          ],
        ],
      ),
    );
  }
}

class FuseBoxes extends StatelessWidget {
  const FuseBoxes({required this.system});
  final String system;

  @override
  Widget build(BuildContext context) => LocalPage(
    title: 'جعبه فیوز',
    body: system != systems[1] ? null : ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final node in ['BSI', 'BM34']) Card(
          color: Colors.white, surfaceTintColor: Colors.transparent,
          margin: const EdgeInsets.only(bottom: 14),
          child: ListTile(
          minTileHeight: 96,
          leading: const CircleAvatar(backgroundColor: Color(0xFFE5F0FF),
            foregroundColor: Color(0xFF125CA8), child: Icon(Icons.memory)),
          title: Text(node, textAlign: TextAlign.right, textDirection: TextDirection.ltr,
            style: const TextStyle(fontFamily: 'sans-serif', fontSize: 27,
              fontWeight: FontWeight.bold, color: Color(0xFF182D44))),
          trailing: const Icon(Icons.chevron_left, color: Color(0xFF125CA8)),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => FuseMapPage(node: node),
          )),
        )),
      ],
    ),
  );
}

class FuseMapPage extends StatefulWidget {
  const FuseMapPage({required this.node});
  final String node;

  @override
  State<FuseMapPage> createState() => _FuseMapPageState();
}

class _FuseMapPageState extends State<FuseMapPage> {
  WebViewController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _loadMap();
  }

  Future<void> _loadMap() async {
    try {
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setBackgroundColor(const Color(0xFF0B1522));
      await controller.setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) => request.url.startsWith('file:///') ||
                request.url == 'about:blank'
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
        onWebResourceError: (error) {
          if (mounted && error.isForMainFrame == true) {
            setState(() => _failed = true);
          }
        },
      ));
      if (!mounted) return;
      setState(() => _controller = controller);
      await controller.loadFlutterAsset(
        'assets/fuse_maps/${widget.node}-interactive.html',
      );
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => LocalPage(
    title: widget.node,
    latinTitle: true,
    body: _failed
        ? const Center(child: Text('نقشهٔ جعبه فیوز باز نشد.'))
        : _controller == null
            ? const Center(child: CircularProgressIndicator())
            : WebViewWidget(controller: _controller!),
  );
}

class SystemCard extends StatelessWidget {
  const SystemCard({required this.index, required this.onTap});
  final int index;
  final VoidCallback onTap;

  static const marks = <(String, IconData, Color)>[
    ('MUX 0', Icons.directions_car_outlined, Color(0xFF264E88)),
    ('FR', Icons.electric_car, Color(0xFF275F91)),
    ('SP', Icons.memory, Color(0xFF11665C)),
    ('ECOMAX', Icons.bolt, Color(0xFF8B4B14)),
    ('SMS', Icons.hub, Color(0xFF674198)),
    ('CRUISE', Icons.speed, Color(0xFF973C59)),
    ('SP 1', Icons.developer_board, Color(0xFF32643C)),
    ('CEC', Icons.settings_input_component, Color(0xFF3D4D91)),
    ('SAIPA', Icons.directions_car_filled, Color(0xFF9C442E)),
    ('HYUNDAI / KIA', Icons.directions_car_outlined, Color(0xFF305B7A)),
  ];

  @override
  Widget build(BuildContext context) {
    final (mark, icon, accent) = marks[index];
    return Card(
      color: Colors.white, surfaceTintColor: Colors.transparent,
      elevation: 1, shadowColor: accent.withAlpha(55), margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(21),
        side: BorderSide(color: accent.withAlpha(46))),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [accent.withAlpha(22), Colors.white])),
        child: InkWell(onTap: onTap, child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            ExcludeSemantics(child: Container(
              width: 72, height: 66,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(19),
                gradient: LinearGradient(begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [accent, Color.lerp(accent, Colors.black, .32)!]),
                border: Border.all(color: Colors.white.withAlpha(165)),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 28, color: Colors.white),
                const SizedBox(height: 3),
                SizedBox(width: 63, height: 15, child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(mark, textDirection: TextDirection.ltr,
                    style: const TextStyle(fontFamily: 'Roboto', fontSize: 10,
                      letterSpacing: 1, fontWeight: FontWeight.w800, color: Colors.white)),
                )),
              ]),
            )),
            const SizedBox(height: 9),
            Flexible(child: Text(systems[index], textAlign: TextAlign.center,
              maxLines: 3, overflow: TextOverflow.ellipsis,
              style: TextStyle(inherit: false, fontFamily: 'sans-serif',
                fontSize: 15, height: 1.35, fontWeight: FontWeight.w700,
                color: Color.lerp(accent, const Color(0xFF172438), .55)))),
          ]),
        )),
      ),
    );
  }
}

class Details extends StatefulWidget {
  const Details({required this.system, super.key});
  final String system;

  @override
  State<Details> createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  String get system => widget.system;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F7FA),
    appBar: AppBar(title: Text(system), centerTitle: true,
      backgroundColor: const Color(0xFFFFD32A), foregroundColor: const Color(0xFF292000)),
    body: SafeArea(child: ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: titles.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, i) => Card(
        color: Colors.white,
        elevation: 2,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: sectionColors[i].withAlpha(42))),
        child: ListTile(
          minTileHeight: 88,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(radius: 25, backgroundColor: sectionColors[i].withAlpha(24),
            foregroundColor: sectionColors[i], child: Icon(icons[i], size: 29)),
          title: Text(titles[i], style: const TextStyle(
            color: Color(0xFF182D44), fontSize: 22, fontWeight: FontWeight.bold)),
          trailing: Icon(i >= 5 && !BazaarPurchase.owned ? Icons.lock_outline : Icons.chevron_left, color: sectionColors[i]),
          onTap: () async {
            if (i >= 5 && !BazaarPurchase.owned) {
              await showSubscriptionNotice(context);
              if (!context.mounted || !BazaarPurchase.owned) return;
              setState(() {});
            }
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => titles[i] == 'تعمیر نود'
                ? const LocalPage(title: 'تعمیر نود', body: Center(child: Text('به‌زودی ...',
                    style: TextStyle(color: Color(0xFF182D44)))))
                : SectionPage(system: system, title: titles[i]),
            ));
          },
        ),
      ),
    )),
  );
}

class SectionPage extends StatefulWidget {
  const SectionPage({required this.system, required this.title, super.key});
  final String system;
  final String title;

  @override
  State<SectionPage> createState() => _SectionPageState();
}

class _SectionPageState extends State<SectionPage> {
  late Future<Map<String, dynamic>> content;

  @override
  void initState() {
    super.initState();
    content = load();
  }

  Future<Map<String, dynamic>> load() async {
    const base = String.fromEnvironment('CARPLEX_API');
    if (base.isEmpty) throw StateError('Missing CARPLEX_API');
    final root = Uri.parse(base.endsWith('/') ? base : '$base/');
    final system = systems.indexOf(widget.system);
    final section = titles.indexOf(widget.title);
    final staticSite = root.host.endsWith('.github.io');
    final uri = staticSite
      ? root.resolve('content/$system/$section.json')
      : root.resolve('/api/content').replace(queryParameters: {
          'system': '$system', 'section': '$section',
        });
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final result = await request.close().timeout(const Duration(seconds: 12));
      if (staticSite && result.statusCode == 404) return {};
      if (result.statusCode != 200) throw HttpException('Request failed');
      final text = await result.transform(utf8.decoder).join().timeout(const Duration(seconds: 15));
      return jsonDecode(text) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }

  void refresh() => setState(() => content = load());

  bool get isFrenchDiagnostics => widget.system == systems[1] && widget.title == titles[1];
  bool get isFrenchMaps => widget.system == systems[1] && widget.title == 'نقشه‌ها';
  bool get isCommonFaults => widget.title == titles[3];
  bool get lightSection => isFrenchDiagnostics || isFrenchMaps || isCommonFaults;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: lightSection ? const Color(0xFFF0F6FC) : null,
    appBar: AppBar(title: Text(widget.title),
      backgroundColor: lightSection ? const Color(0xFFFFDA55) : null,
      foregroundColor: lightSection ? const Color(0xFF182D44) : null,
      actions: [
      IconButton(onPressed: refresh, icon: const Icon(Icons.refresh), tooltip: 'دریافت دوباره'),
    ]),
    body: SafeArea(top: false, child: FutureBuilder<Map<String, dynamic>>(
      future: content,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(
            const String.fromEnvironment('CARPLEX_API') == ''
              ? 'آدرس سرور در تنظیمات ساخت APK وارد نشده است.'
              : 'ارتباط با سایت برقرار نشد. اینترنت گوشی را بررسی کن و دوباره بزن.',
            textAlign: TextAlign.center,
          )));
        }
        final data = snapshot.data!;
        if (isFrenchDiagnostics || isCommonFaults) {
          final published = data['articles'] is List
            ? (data['articles'] as List).whereType<Map<String, dynamic>>().toList()
            : <Map<String, dynamic>>[if (data.isNotEmpty) data];
          final byTitle = {for (final row in published) (row['title'] as String).trim(): row};
          final rows = <Map<String, dynamic>>[
            if (isCommonFaults) ...published else ...[
              for (final title in frenchDiagnostics) byTitle[title] ?? {'title': title},
              for (final entry in byTitle.entries)
                if (!frenchDiagnostics.contains(entry.key)) entry.value,
            ],
          ];
          if (rows.isEmpty) return const Center(child: Text('هنوز مطلبی منتشر نشده است.'));
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), itemCount: rows.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final title = rows[i]['title'] as String;
              final free = BazaarPurchase.owned || isFreeArticle(widget.system, widget.title, title);
              final index = frenchDiagnostics.indexOf(title);
              const accents = [Color(0xFF125CA8), Color(0xFF006D65),
                Color(0xFF9D3744), Color(0xFF67419A), Color(0xFF805200)];
              final accent = accents[i % accents.length];
              return Card(
                elevation: 0,
                margin: EdgeInsets.zero,
                color: Colors.white,
                surfaceTintColor: Colors.transparent,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFD8E6F4))),
                child: ListTile(
                  minTileHeight: 68,
                  leading: Container(
                    width: 46, height: 46, alignment: Alignment.center,
                    decoration: BoxDecoration(color: accent.withAlpha(24),
                      borderRadius: BorderRadius.circular(12)),
                    child: isCommonFaults
                      ? Icon(switch (rows[i]['icon']) {
                          'ac' => Icons.ac_unit,
                          'auto_ac' => Icons.thermostat,
                          'headlight' => Icons.light_mode_outlined,
                          'engine' => Icons.car_repair,
                          'battery' => Icons.battery_alert,
                          'horn' => Icons.campaign_outlined,
                          'rear_light' => Icons.turn_right,
                          'gauge' => Icons.speed,
                          'wiper' => Icons.water_drop_outlined,
                          _ => Icons.build_outlined,
                        }, color: accent)
                      : index == 0 || index == 1 || index == 2 || index == 3 || index == 17
                      ? CustomPaint(size: const Size.square(30), painter: PartSketch(index, accent))
                      : Icon(index < 0 ? Icons.build_outlined : diagnosticIcons[index], color: accent),
                  ),
                  title: Text(title, style: TextStyle(color: const Color(0xFF182D44),
                    fontFamily: isCommonFaults ? 'BNazanin' : null,
                    fontSize: isCommonFaults ? 22 : null, fontWeight: FontWeight.bold)),
                  trailing: Icon(free ? Icons.chevron_left : Icons.lock_outline, color: accent),
                  onTap: () async {
                    if (!free) {
                      await showSubscriptionNotice(context);
                      if (mounted) setState(() {});
                      return;
                    }
                    Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        backgroundColor: isCommonFaults ? const Color(0xFFF0F6FC) : null,
                        appBar: AppBar(title: Text(title, style: isCommonFaults
                          ? const TextStyle(fontFamily: 'BNazanin', fontWeight: FontWeight.bold) : null),
                          backgroundColor: isCommonFaults ? gold : null,
                          foregroundColor: isCommonFaults ? const Color(0xFF182D44) : null),
                        body: SafeArea(top: false, child: rows[i]['body'] is String
                          ? ArticleView(data: rows[i], system: widget.system, section: widget.title)
                          : const Center(child: Text('هنوز مطلبی منتشر نشده است.')))),
                    ));
                  },
                ),
              );
            },
          );
        }
        if (data.isEmpty) return const Center(child: Text('هنوز مطلبی منتشر نشده است.'));
        if (isFrenchMaps && data['articles'] is List) {
          final maps = (data['articles'] as List).whereType<Map<String, dynamic>>().toList();
          if (maps.isEmpty) return const Center(child: Text('هنوز نقشه‌ای منتشر نشده است.',
            style: TextStyle(color: Color(0xFF182D44))));
          return ListView.separated(padding: const EdgeInsets.all(16), itemCount: maps.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final map = maps[index];
              final title = map['title'] as String;
              final free = BazaarPurchase.owned || isFreeArticle(widget.system, widget.title, title);
              final url = map['image'] as String? ?? '';
              return Card(color: Colors.white, surfaceTintColor: Colors.transparent,
                margin: EdgeInsets.zero, child: ListTile(
                minTileHeight: 66,
                leading: CircleAvatar(backgroundColor: const Color(0xFFE5F0FF),
                  foregroundColor: const Color(0xFF125CA8), child: _mapIcon(title)),
                title: Text(title, style: const TextStyle(color: Color(0xFF182D44))),
                trailing: Icon(free ? Icons.chevron_left : Icons.lock_outline, color: const Color(0xFF125CA8)),
                onTap: () async {
                  if (!free) {
                    await showSubscriptionNotice(context);
                    if (mounted) setState(() {});
                    return;
                  }
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => LocalPage(title: 'نقشه‌ها', body: MapPhoto(
                      url: url, fallbackUrl: map['fallbackImage'] as String?,
                      isTopology: title.trim() == 'توپولوژی شبکه',
                    )),
                  ));
                },
              ));
            },
          );
        }
        if (!BazaarPurchase.owned && widget.title != 'معرفی' &&
            !isFreeArticle(widget.system, widget.title, data['title']?.toString() ?? '')) {
          return Center(child: FilledButton.icon(
            onPressed: () async {
              await showSubscriptionNotice(context);
              if (mounted) setState(() {});
            },
            icon: const Icon(Icons.lock_outline), label: const Text('دسترسی ویژه'),
          ));
        }
        return ArticleView(data: data, system: widget.system, section: widget.title);
      },
    )),
  );
}

Widget _mapIcon(String title) {
  if (title.contains('برف')) {
    return CustomPaint(size: const Size.square(27),
      painter: const PartSketch(1, Color(0xFF125CA8)));
  }
  bool has(String text) => title.contains(text);
  return Icon(
    has('بوق') ? Icons.campaign_outlined :
    has('ترمز') ? Icons.warning_amber_rounded :
    has('استارت') ? Icons.bolt :
    has('فلاشر') || has('دنده عقب') ? Icons.swap_horiz :
    has('خنک') || has('دمای') ? Icons.thermostat :
    has('تهویه') ? Icons.ac_unit :
    has('شیشه‌بالابر') ? Icons.open_in_new :
    has('فندک') ? Icons.local_fire_department_outlined :
    has('قفل') ? Icons.lock_outline :
    has('لامپ') || has('چراغ') ? Icons.lightbulb_outline :
    has('روغن') ? Icons.water_drop_outlined :
    has('سوخت') ? Icons.local_gas_station_outlined :
    has('کیسه') ? Icons.airline_seat_recline_normal :
    has('گرمکن') ? Icons.waves : Icons.account_tree_outlined,
  );
}

class MapPhoto extends StatelessWidget {
  const MapPhoto({required this.url, this.fallbackUrl, this.isTopology = false, super.key});
  final String url;
  final String? fallbackUrl;
  final bool isTopology;

  @override
  Widget build(BuildContext context) => isTopology
    ? SizedBox.expand(
        child: ColoredBox(
          color: Colors.white,
          child: InteractiveViewer(
            minScale: 1, maxScale: 7,
            child: Center(child: SizedBox(width: double.infinity,
              child: _articleImage(url, fallbackUrl: fallbackUrl))),
          ),
        ),
      )
    : ListView(
    padding: const EdgeInsets.fromLTRB(6, 8, 6, 32),
    children: [
      GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => LocalPage(title: 'نقشه برق', body: ColoredBox(
            color: Colors.white, child: SizedBox.expand(child: InteractiveViewer(
              minScale: 1, maxScale: 7,
              child: Center(child: _articleImage(url, fallbackUrl: fallbackUrl)),
            )),
          )),
        )),
        child: ColoredBox(color: Colors.white, child: _articleImage(url, fallbackUrl: fallbackUrl)),
      ),
      const SizedBox(height: 28),
      const Padding(padding: EdgeInsets.symmetric(horizontal: 12),
        child: Card(color: Colors.white, surfaceTintColor: Colors.transparent,
          child: Padding(padding: EdgeInsets.all(14), child: DefaultTextStyle(
            style: TextStyle(fontFamily: 'BTitr', fontSize: 16, color: Color(0xFF182D44)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('راهنمای رنگ سیم‌ها', style: TextStyle(fontSize: 19)),
              _WireLabel(Color(0xFFE02020), 'قرمز: برق دائم باتری'),
              _WireLabel(Color(0xFF1768CA), 'آبی: برق با سوئیچ'),
              _WireLabel(Color(0xFF158347), 'سبز: شبکه'),
              _WireLabel(Colors.black, 'مشکی: بدنه'),
            ]),
          )),
        ),
      ),
    ],
  );
}

class _WireLabel extends StatelessWidget {
  const _WireLabel(this.color, this.label);
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: Row(children: [
      Container(width: 26, height: 5, color: color),
      const SizedBox(width: 10),
      Flexible(child: Text(label)),
    ]),
  );
}

class ArticleView extends StatelessWidget {
  const ArticleView({required this.data, required this.system, required this.section});
  final Map<String, dynamic> data;
  final String system;
  final String section;
  @override
  Widget build(BuildContext context) {
    final image = data['image'] as String? ?? '';
    final theme = Theme.of(context);
    final commonFault = section == titles[3];
    final dark = !commonFault && theme.brightness == Brightness.dark;
    final palette = dark
        ? const [Color(0xFFF3CE82), Color(0xFF87DEC8), Color(0xFFCDBAF9)]
        : const [Color(0xFF765000), Color(0xFF006452), Color(0xFF614097)];
    final index = titles.indexOf(section);
    final accent = palette[(index < 0 ? 0 : index) % palette.length];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: accent.withAlpha(22),
              border: Border.all(color: accent.withAlpha(65)),
              borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(system, style: theme.textTheme.labelLarge?.copyWith(color: accent,
                fontFamily: commonFault ? 'BNazanin' : null,
                fontWeight: commonFault ? FontWeight.bold : null)),
              if ((data['title'] as String).isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(data['title'] as String, style: theme.textTheme.titleLarge?.copyWith(
                  height: 1.4, fontSize: 28, color: accent,
                  fontFamily: commonFault ? 'BNazanin' : null,
                  fontWeight: commonFault ? FontWeight.bold : null)),
              ],
            ]),
          ),
          const SizedBox(height: 18),
          for (final block in (data['body'] as String).split(RegExp(r'\n\s*\n')))
            if (block.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: block.trim().startsWith('## ')
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: accent.withAlpha(16),
                        border: Border(right: BorderSide(color: accent, width: 3))),
                      child: Text(block.trim().substring(3), textDirection: TextDirection.rtl,
                        textAlign: TextAlign.start,
                        style: TextStyle(fontFamily: commonFault ? 'BNazanin'
                            : section == 'عیب‌یابی' ? 'sans-serif' : null,
                          fontWeight: commonFault ? FontWeight.bold : null,
                          fontSize: 24, color: accent, height: 1.5)),
                    )
                  : commonFault
                    ? Text(block.trim(), textDirection: TextDirection.rtl,
                        style: const TextStyle(fontFamily: 'BNazanin', fontWeight: FontWeight.bold,
                          fontSize: 23, height: 1.55, color: Color(0xFF182D44)))
                    : _diagnosticParagraph(block.trim(), theme, accent, section == 'عیب‌یابی'),
              ),
          if (image.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFE3F4FF), gold]),
                borderRadius: BorderRadius.circular(17),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 300,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(builder: (_) => Scaffold(
                        backgroundColor: Colors.black,
                        appBar: AppBar(title: Text(section == 'نقشه‌ها' ? 'نقشه برق' : 'تصویر عیب‌یابی')),
                        body: SizedBox.expand(
                          child: InteractiveViewer(
                            minScale: 1,
                            maxScale: 5,
                            child: _articleImage(image),
                          ),
                        ),
                      )),
                    ),
                    child: _articleImage(image),
                  ),
                ),
              ),
            ),
          ),
              if (section == 'نقشه‌ها' && system == systems[1] && image.isNotEmpty)
            Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('راهنمای رنگ سیم‌ها', style: theme.textTheme.titleMedium),
                for (final (color, label) in const [
                  (Color(0xFFE02020), 'قرمز: برق دائم باتری'),
                  (Color(0xFF1768CA), 'آبی: برق با سوئیچ'),
                  (Color(0xFF158347), 'سبز: شبکه'),
                  (Colors.black, 'مشکی: بدنه'),
                ]) Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    Container(width: 28, height: 5, decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: theme.colorScheme.outline.withAlpha(120)),
                    )),
                    const SizedBox(width: 10),
                    Flexible(child: Text(label)),
                  ]),
                ),
              ]),
            )),
    ]);
  }
}

Widget _articleImage(String source, {String? fallbackUrl}) {
  const fallback = ColoredBox(
    color: Colors.white,
    child: Text('عکس قابل نمایش نیست.',
      style: TextStyle(color: Color(0xFF182D44))),
  );
  final value = source.trim();
  final uri = Uri.tryParse(value);
  if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty) {
    return Image.network(value, width: double.infinity, fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      loadingBuilder: (context, child, progress) => progress == null
        ? child
        : const Center(child: CircularProgressIndicator()),
      errorBuilder: (_, __, ___) => fallbackUrl == null ? fallback : _articleImage(fallbackUrl));
  }
  try {
    return Image.memory(base64Decode(value), width: double.infinity, fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) => fallback);
  } on FormatException {
    return fallback;
  }
}

Widget _diagnosticParagraph(String text, ThemeData theme, Color accent, bool highlight) {
  final spans = <TextSpan>[];
  final heading = RegExp(r'^(?:روش|روشن|آموزش)\s+عیب[‌ ]?یابی[^:\n]{0,36}:');
  final keywords = RegExp(
    r'(?:سوکت\s+[0-9۰-۹٠-٩]+\s*پایه(?:\s*[‌ ]?ی)?(?:\s+(?:مشکی|خاکستری|سفید|سبز|قهوه‌ای|آبی))?|پایه(?:‌های| های|ٔ)?\s+[0-9۰-۹٠-٩]+(?:\s*و\s*[0-9۰-۹٠-٩]+)?|[0-9۰-۹٠-٩]+\s*ولت|لامپ\s+تست|دستگاه\s+دیاگ|BSI|BM[0-9۰-۹]+|BSM|ECU|COM\s*[0-9۰-۹٠-٩]+)',
    caseSensitive: false,
  );
  var end = 0;
  final title = highlight ? heading.firstMatch(text) : null;
  if (title != null) {
    spans.add(TextSpan(text: title[0], style: TextStyle(color: accent, fontSize: 22)));
    end = title.end;
  }
  if (highlight) {
    for (final match in keywords.allMatches(text, end)) {
      spans.add(TextSpan(text: text.substring(end, match.start)));
      spans.add(TextSpan(text: match[0], style: TextStyle(
        color: theme.brightness == Brightness.dark ? gold : const Color(0xFF765000),
      )));
      end = match.end;
    }
  }
  spans.add(TextSpan(text: text.substring(end)));
  return Text.rich(TextSpan(children: spans), textDirection: TextDirection.rtl,
    textAlign: TextAlign.start, style: TextStyle(fontFamily: highlight ? 'sans-serif' : null,
      fontSize: 16, height: 1.85, color: theme.colorScheme.onSurface));
}

class HomeFeatures extends StatefulWidget {
  const HomeFeatures({super.key});

  @override
  State<HomeFeatures> createState() => _HomeFeaturesState();
}

class _HomeFeaturesState extends State<HomeFeatures> {
  static const features = <(String, IconData)>[
    ('عیب‌یابی حرفه‌ای', Icons.build_outlined),
    ('نقشه‌های رنگی و ساده', Icons.account_tree_outlined),
    ('عیوب شایع', Icons.warning_amber_rounded),
    ('جعبه فیوز', Icons.memory),
    ('پیکره‌بندی', Icons.settings_outlined),
  ];
  int index = 0;
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) {
        setState(() => index = (index + 1) % features.length);
      }
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (label, icon) = features[index];
    const ink = Color(0xFF103B67);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFEAF3FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD0E1F4))),
      child: AnimatedSwitcher(
        duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero : const Duration(milliseconds: 280),
        child: Column(key: ValueKey(label), crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(11), child: AspectRatio(
              aspectRatio: 1024 / (1792 / 5),
              child: LayoutBuilder(builder: (context, box) => OverflowBox(
                alignment: Alignment(0, index / 2 - 1),
                minWidth: box.maxWidth, maxWidth: box.maxWidth,
                minHeight: box.maxHeight * 5, maxHeight: box.maxHeight * 5,
                child: Image.asset('assets/features/carplex-banners.webp', fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => Icon(icon, color: ink, size: 48),
                ),
              )),
            )),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(
              fontFamily: 'sans-serif', color: ink, fontSize: 24,
              fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class HomeSlides extends StatefulWidget {
  const HomeSlides({super.key});
  @override
  State<HomeSlides> createState() => _HomeSlidesState();
}

class _HomeSlidesState extends State<HomeSlides> {
  int index = 0;
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) setState(() => index = (index + 1) % 3);
    });
  }
  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 16 / 9,
    child: ClipRect(child: ColoredBox(
      color: const Color(0xFF103B67),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [
          ...previous,
          if (current != null) current,
        ]),
        child: Image.asset('assets/slide$index.webp', key: ValueKey(index),
          fit: BoxFit.cover),
      ),
    )),
  );
}
