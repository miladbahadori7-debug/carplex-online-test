import 'dart:async';

import 'package:flutter/services.dart';

import 'package:flutter_poolakey/flutter_poolakey.dart';
import 'package:flutter_poolakey/purchase_info.dart';

class BazaarPurchase {
  static const _channel = MethodChannel('ir.cafebazaar.flutter_poolakey');
  static const sku = 'carplex_premium';
  static const _key = String.fromEnvironment('BAZAAR_BILLING_RSA_KEY');
  static bool _busy = false;
  // Never persist or transfer entitlement with the APK or app data.
  static bool _owned = false;
  static bool get owned => _owned;
  static String stage = 'تنظیمات پرداخت';

  static bool _valid(PurchaseInfo? item) => item != null &&
      item.productId == sku && item.packageName == 'ir.carplex.app' &&
      item.purchaseToken.isNotEmpty && item.purchaseState == PurchaseState.PURCHASED;

  static Future<bool> check({required bool buy}) async {
    if (_busy) throw StateError('Billing busy');
    _owned = false;
    stage = 'تنظیمات پرداخت';
    if (_key.trim().isEmpty) throw StateError('Billing unavailable');
    _busy = true;
    try {
      stage = 'اتصال به بازار';
      final connected = Completer<String?>();
      _channel.setMethodCallHandler((call) async {
        if (!connected.isCompleted) {
          if (call.method == 'connectionSucceed') {
            connected.complete(null);
          } else if (call.method == 'connectionFailed') {
            final reason = call.arguments;
            final kind = reason is String
                ? RegExp(r'^(?:[A-Za-z0-9_$]+\.)*([A-Za-z_$][A-Za-z0-9_$]{0,39})(?=:|$)')
                    .firstMatch(reason)?.group(1)
                : null;
            connected.complete(kind?.replaceAll(r'$', '_') ?? 'CONNECT_FAILED');
          } else if (call.method == 'disconnected') {
            connected.complete('DISCONNECTED');
          }
        }
        return true;
      });
      // This plugin version reports connection status via callbacks but
      // does not complete the native connect method result.
      unawaited(FlutterPoolakey.connect(_key.trim()).then<void>((_) {},
          onError: (Object error, StackTrace stack) {
        if (!connected.isCompleted) connected.completeError(error, stack);
      }));
      final failure = await connected.future.timeout(const Duration(seconds: 15));
      if (failure != null) throw PlatformException(code: failure);
      stage = 'استعلام خریدهای قبلی';
      final purchases = await FlutterPoolakey.getAllPurchasedProducts()
          .timeout(const Duration(seconds: 20));
      _owned = purchases.any(_valid);
      if (!_owned && buy) {
        stage = 'درخواست خرید';
        final result = await FlutterPoolakey.purchase(sku);
        stage = 'بررسی پاسخ خرید';
        if (!_valid(result)) throw StateError('Purchase could not be verified');
        stage = 'تأیید مالکیت در بازار';
        final confirmed = await FlutterPoolakey.getAllPurchasedProducts()
            .timeout(const Duration(seconds: 20));
        _owned = confirmed.any(_valid);
        if (!_owned) throw StateError('Ownership could not be verified');
      }
      return _owned;
    } finally {
      try {
        await FlutterPoolakey.disconnect().timeout(const Duration(seconds: 5));
      } catch (_) {
        // Connection cleanup must not hide the purchase result.
      }
      _channel.setMethodCallHandler(null);
      _busy = false;
    }
  }
}
