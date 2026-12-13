import 'dart:async';

import 'package:flutter_poolakey/flutter_poolakey.dart';
import 'package:flutter_poolakey/purchase_info.dart';

class BazaarPurchase {
  static const sku = 'carplex_premium';
  static const _key = String.fromEnvironment('BAZAAR_BILLING_RSA_KEY');
  static bool _busy = false;
  static bool owned = false;
  static String stage = 'تنظیمات پرداخت';

  static bool _valid(PurchaseInfo? item) => item != null &&
      item.productId == sku && item.packageName == 'ir.carplex.app' &&
      item.purchaseToken.isNotEmpty && item.purchaseState == PurchaseState.PURCHASED;

  static Future<bool> check({required bool buy}) async {
    if (_busy) throw StateError('Billing busy');
    stage = 'تنظیمات پرداخت';
    if (_key.trim().isEmpty) throw StateError('Billing unavailable');
    _busy = true;
    try {
      stage = 'اتصال به بازار';
      final connected = Completer<bool>();
      void signal(bool ok) {
        if (!connected.isCompleted) connected.complete(ok);
      }
      await FlutterPoolakey.connect(_key.trim(), onSucceed: () => signal(true),
        onFailed: () => signal(false), onDisconnected: () => signal(false))
        .timeout(const Duration(seconds: 15));
      if (!await connected.future.timeout(const Duration(seconds: 15))) {
        throw StateError('Bazaar not connected');
      }
      stage = 'استعلام خریدهای قبلی';
      final purchases = await FlutterPoolakey.getAllPurchasedProducts()
          .timeout(const Duration(seconds: 20));
      owned = purchases.any(_valid);
      if (!owned && buy) {
        stage = 'درخواست خرید';
        final result = await FlutterPoolakey.purchase(sku);
        stage = 'بررسی پاسخ خرید';
        owned = _valid(result);
        if (!owned) throw StateError('Purchase could not be verified');
      }
      return owned;
    } finally {
      try {
        await FlutterPoolakey.disconnect().timeout(const Duration(seconds: 5));
      } catch (_) {
        // Connection cleanup must not hide the purchase result.
      }
      _busy = false;
    }
  }
}
