import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:thae_nge_lay/features/gifting/domain/models/gift_package.dart';

/// Model representing the result captured from an external payment callback
class PaymentCallbackResult {
  final String status; // 'success', 'cancel', 'failed'
  final String? orderId;
  final String? transactionRef;
  final PaymentProvider? provider;
  final String? rawQuery;

  const PaymentCallbackResult({
    required this.status,
    this.orderId,
    this.transactionRef,
    this.provider,
    this.rawQuery,
  });

  bool get isSuccess => status.toLowerCase() == 'success' || status.toLowerCase() == 'paid';
  bool get isCancelled => status.toLowerCase() == 'cancel' || status.toLowerCase() == 'cancelled';
}

/// Service handling Myanmar mobile wallet deep linking (KBZPay & WavePay)
class GiftingPaymentIntentService {
  static const String callbackScheme = 'believeus';
  static const String callbackHost = 'payment';
  static const String callbackPath = '/callback';

  /// Standard deep link return URL registered in AndroidManifest.xml and Info.plist
  static String get defaultCallbackUrl => '$callbackScheme://$callbackHost$callbackPath';

  /// Constructs the intent/deep link URI for KBZPay or WavePay
  static String buildPaymentIntentUrl({
    required PaymentProvider provider,
    required String orderId,
    required int amountMmK,
    required String packageTitle,
    String? callbackUrl,
  }) {
    final effectiveCallback = callbackUrl ?? defaultCallbackUrl;
    final encodedTitle = Uri.encodeComponent(packageTitle);
    final encodedCallback = Uri.encodeComponent(effectiveCallback);

    if (provider == PaymentProvider.kbzPay) {
      // KBZPay app custom URI scheme
      return 'kbzpay://pay?orderId=$orderId&amount=$amountMmK&orderTitle=$encodedTitle&callbackUrl=$encodedCallback&merchantName=ThaeThaeGifting';
    } else {
      // WavePay app custom URI scheme
      return 'wavepay://payment?orderId=$orderId&amount=$amountMmK&orderTitle=$encodedTitle&callbackUrl=$encodedCallback&merchantName=ThaeThaeGifting';
    }
  }

  /// Constructs the fallback web merchant payment URL
  static String buildFallbackWebUrl({
    required PaymentProvider provider,
    required String orderId,
    required int amountMmK,
    required String packageTitle,
    String? callbackUrl,
  }) {
    final effectiveCallback = callbackUrl ?? defaultCallbackUrl;
    final encodedTitle = Uri.encodeComponent(packageTitle);
    final encodedCallback = Uri.encodeComponent(effectiveCallback);

    if (provider == PaymentProvider.kbzPay) {
      return 'https://payment.kbzpay.com/pay?orderId=$orderId&amount=$amountMmK&orderTitle=$encodedTitle&callbackUrl=$encodedCallback';
    } else {
      return 'https://pay.wavemoney.com.mm/payment?orderId=$orderId&amount=$amountMmK&orderTitle=$encodedTitle&callbackUrl=$encodedCallback';
    }
  }

  /// Securely launches the external payment mobile app or fallback URL via url_launcher
  static Future<bool> launchPaymentApp({
    required String intentUrl,
    required String fallbackWebUrl,
  }) async {
    final intentUri = Uri.parse(intentUrl);
    try {
      if (await canLaunchUrl(intentUri)) {
        return await launchUrl(intentUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[PaymentIntent] Native app scheme launch failed: $e');
    }

    final webUri = Uri.parse(fallbackWebUrl);
    try {
      if (await canLaunchUrl(webUri)) {
        return await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[PaymentIntent] Web fallback URL launch failed: $e');
    }

    return false;
  }

  /// Parses an incoming deep link URI into a structured [PaymentCallbackResult]
  static PaymentCallbackResult parseCallbackUri(Uri uri) {
    final params = uri.queryParameters;
    final status = params['status'] ?? 'success';
    final orderId = params['orderId'];
    final txnRef = params['txnRef'] ?? params['transactionRef'] ?? params['ref'];
    final providerStr = params['provider']?.toUpperCase();

    PaymentProvider? provider;
    if (providerStr != null) {
      if (providerStr.contains('WAVE')) {
        provider = PaymentProvider.wavePay;
      } else if (providerStr.contains('KBZ') || providerStr.contains('KPAY')) {
        provider = PaymentProvider.kbzPay;
      }
    }

    return PaymentCallbackResult(
      status: status,
      orderId: orderId,
      transactionRef: txnRef,
      provider: provider,
      rawQuery: uri.query,
    );
  }
}
