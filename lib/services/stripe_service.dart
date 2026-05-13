import 'dart:convert';

import 'package:http/http.dart' as http;
import '../config/stripe_config.dart';


class StripeService {

  static const Map<String, String> _testTokens = {
    '1313131313131313' : 'tok_visa',
    '1313131313131331' : 'tok_visa_debit',
    '1313131313131332' : 'tok_mastercard',
    '1313131313131333' : 'tok_mastercard_debit',
    '1313131313131334' : 'tok_chargeDeclined',
    '1313131313131335' : 'tok_chargeDeclinedInsufficientFunds',
  };

  static Future <Map<String, dynamic>> processPayment({
    required double amount,
    required String cardNumber,
    required String expMonth,
    required String expYear,
    required String cvc,
}) async {
    final amountInCentavos = (amount * 100).round().toString();
    final cleanCard = cardNumber.replaceAll(' ', '');
    final token = _testTokens[cleanCard];

    if (token == null) {
      return <String, dynamic>{
        'success': false,
        'error': 'unknown test card'
      };
    }

    try {
      final response = await http.post (
        Uri.parse('${StripeConfig.apiUrl}/payment_intents'),
        headers : <String, String> {
          'Authorization' : 'Bearer${StripeConfig.secretKey}',
          'Content-Type' : 'application/x-www-form-urlencoded',
        },
        body: <String, String> {
          'amount' : amountInCentavos,
          'currency' : 'php',
          'payment_method_types[]': 'card',
          'payment_method_data[type]': 'card',
          'payment_method_data[card][token]': token,
          'confirm': 'true',
        }
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && data['status'] == 'succeeded') {
        final paidAmount = (data['amount'] as num) / 100;
        return <String, dynamic> {
          'success' : true,
          'id' : data['id'].toString(),
          'amount' : paidAmount,
          'status' : data['status'].toString(),
        };
      } else {
        final errorMsg = data ['error'] is Map
            ? (data['error'] as Map) ['message']?.toString() ?? 'Payment failed'
        : 'payment failed';
        return <String, dynamic> {
          'success' : false,
          'error' : errorMsg,
        };
      }
    } catch (e) {
      return <String, dynamic> {
        'success' : false,
        'error' : e.toString(),
      };
    }
  }
}