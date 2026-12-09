import 'package:flutter_test/flutter_test.dart';
import 'package:fifund/services/esewa_service.dart';

void main() {
  test('builds the eSewa sandbox form with the documented signature', () {
    final fields = EsewaService.formFields(
      amount: 110,
      transactionUuid: 'ab14a8f2b02c3',
    );

    expect(fields['product_code'], 'EPAYTEST');
    expect(fields['total_amount'], '110');
    expect(
      fields['signed_field_names'],
      'total_amount,transaction_uuid,product_code',
    );
    expect(fields['signature'], '0Gh9pc1fiZDZH7OKOBdn42QMx8drH7tOeMPdRQhI83g=');
  });
}
