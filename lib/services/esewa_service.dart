import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

/// What a finished eSewa payment gives back to the app.
class EsewaResult {
  final String transactionUuid; // our own unique id for this payment
  final String transactionCode; // eSewa's reference for it
  final double amount;
  const EsewaResult({
    required this.transactionUuid,
    required this.transactionCode,
    required this.amount,
  });
}

/// The outcome of one payment attempt: success with a result, or a message.
class EsewaOutcome {
  final bool success;
  final String message;
  final EsewaResult? result;

  const EsewaOutcome._(this.success, this.message, this.result);

  factory EsewaOutcome.ok(EsewaResult result) =>
      EsewaOutcome._(true, 'Payment successful.', result);

  factory EsewaOutcome.failure(String message) =>
      EsewaOutcome._(false, message, null);
}

/// eSewa ePay v2 (web form) helper.
///
/// HOW IT WORKS
///  1. The app POSTs a signed form to eSewa inside a WebView.
///  2. The user pays on eSewa's own page.
///  3. eSewa redirects to success_url with a base64 "data" parameter.
///     The app checks the signature and the amounts before trusting it.
///
/// !!! TEST MODE ONLY !!!
/// The secret key below is eSewa's public TEST key. A LIVE secret key must
/// never be placed in the app, because anyone can extract it from the app and
/// forge payments. Before using real money, move the signing and the
/// verification into a server (for example a Cloud Function).
class EsewaService {
  // ---------- test configuration (from developer.esewa.com.np) ----------
  static const String productCode = 'EPAYTEST';
  static const String secretKey = '8gBm/:&EnhH.1/q';

  static const String formUrl =
      'https://rc-epay.esewa.com.np/api/epay/main/v2/form';
  static const String statusUrl =
      'https://uat.esewa.com.np/api/epay/transaction/status/';

  // eSewa redirects here when the payment ends. The app catches these
  // addresses inside the WebView before they load, so they never need to exist.
  static const String successUrl = 'https://fifund.app/esewa/success';
  static const String failureUrl = 'https://fifund.app/esewa/failure';

  /// Largest single pledge, in Rs (must match maxPledge() in firestore.rules).
  static const int maxAmount = 1000000;

  // ---------- building the request ----------

  /// A unique id for one payment. eSewa allows only letters, digits, hyphens.
  static String newTransactionUuid() {
    final random = Random.secure().nextInt(1 << 30).toRadixString(36);
    return 'fifund-${DateTime.now().millisecondsSinceEpoch}-$random';
  }

  static String _sign(String message) {
    final hmac = Hmac(sha256, utf8.encode(secretKey));
    return base64.encode(hmac.convert(utf8.encode(message)).bytes);
  }

  /// The form fields eSewa expects, including the signature.
  static Map<String, String> formFields({
    required int amount,
    required String transactionUuid,
  }) {
    final total = amount.toString();
    final message =
        'total_amount=$total,transaction_uuid=$transactionUuid,product_code=$productCode';

    return {
      'amount': total,
      'tax_amount': '0',
      'total_amount': total,
      'transaction_uuid': transactionUuid,
      'product_code': productCode,
      'product_service_charge': '0',
      'product_delivery_charge': '0',
      'success_url': successUrl,
      'failure_url': failureUrl,
      'signed_field_names': 'total_amount,transaction_uuid,product_code',
      'signature': _sign(message),
    };
  }

  // ---------- checking the result ----------

  /// Checks the "data" value eSewa sent to success_url.
  static Future<EsewaOutcome> verifySuccess(
    String dataParam, {
    required String expectedUuid,
    required int expectedAmount,
  }) async {
    // 1) decode the base64 JSON. A "+" in a URL can arrive as a space.
    Map<String, dynamic> decoded;
    try {
      final normalized = base64.normalize(dataParam.replaceAll(' ', '+'));
      decoded = jsonDecode(utf8.decode(base64.decode(normalized)))
          as Map<String, dynamic>;
    } catch (_) {
      return EsewaOutcome.failure('Could not read the eSewa response.');
    }

    // 2) the signature must cover the fields we rely on
    final signedNames =
        (decoded['signed_field_names'] ?? '').toString().split(',');
    for (final name in [
      'status',
      'total_amount',
      'transaction_uuid',
      'product_code',
    ]) {
      if (!signedNames.contains(name)) {
        return EsewaOutcome.failure('The eSewa response could not be trusted.');
      }
    }

    // 3) recompute the signature from the response and compare
    final message = signedNames.map((f) => '$f=${decoded[f]}').join(',');
    if (_sign(message) != decoded['signature']) {
      return EsewaOutcome.failure('The eSewa response could not be trusted.');
    }

    // 4) it must be a completed payment for exactly what we asked for
    if (decoded['status'] != 'COMPLETE') {
      return EsewaOutcome.failure(
          'The payment was not completed (${decoded['status']}).');
    }
    if (decoded['transaction_uuid'] != expectedUuid ||
        decoded['product_code'] != productCode) {
      return EsewaOutcome.failure('This payment does not match your request.');
    }
    // eSewa may write amounts like "5,000.0"
    final paid = double.tryParse(
        decoded['total_amount'].toString().replaceAll(',', ''));
    if (paid == null || paid != expectedAmount.toDouble()) {
      return EsewaOutcome.failure('The paid amount does not match.');
    }

    // 5) ask eSewa directly as a second check. If eSewa clearly says the
    //    payment is not complete we stop; if it cannot be reached we rely on
    //    the verified signature above.
    final status = await _checkStatus(expectedUuid, expectedAmount);
    if (status != null && status != 'COMPLETE') {
      return EsewaOutcome.failure('eSewa reports this payment as $status.');
    }

    return EsewaOutcome.ok(EsewaResult(
      transactionUuid: expectedUuid,
      transactionCode: (decoded['transaction_code'] ?? '').toString(),
      amount: expectedAmount.toDouble(),
    ));
  }

  /// eSewa's own record of the payment, or null if it could not be fetched.
  static Future<String?> _checkStatus(String uuid, int amount) async {
    try {
      final uri = Uri.parse(statusUrl).replace(queryParameters: {
        'product_code': productCode,
        'total_amount': amount.toString(),
        'transaction_uuid': uuid,
      });
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return json['status']?.toString();
    } catch (_) {
      return null;
    }
  }
}
