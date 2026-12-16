import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/features/profile_dasboard/data/models/payment_history_response_model.dart';

PaymentTransaction _payment(String? currency) => PaymentTransaction.fromJson({
  '_id': 'p1',
  'amount': 195.99,
  if (currency != null) 'currency': currency,
});

void main() {
  test('payments show the currency they were taken in', () {
    expect(_payment('GBP').formattedAmount, '£195.99');
    expect(_payment('gbp').formattedAmount, '£195.99');
    expect(_payment('USD').formattedAmount, r'$195.99');
    expect(_payment('EUR').formattedAmount, '€195.99');
    expect(_payment('CAD').formattedAmount, r'CA$195.99');
    expect(_payment('CHF').formattedAmount, '195.99 CHF');
  });

  test('older payments without a currency are dollars', () {
    expect(_payment(null).formattedAmount, r'$195.99');
  });
}
