import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'api_client.dart';

class PaymentServiceBackend {
  static const String _fallbackPublishableKey = String.fromEnvironment(
    'STRIPE_PUBLISHABLE_KEY',
    defaultValue:
        'pk_test_51TdC0XARgcXe4U0ibiAqfDrZNSUpckUwFimhT6L7gXFQNpVVwGU6T2nXkmrekK1XjnM3Uh61vKOssaVaFnpq9IEH00QGGbJtu3',
  );

  static Future<void> ensureStripeConfigured() async {
    String? publishableKey;

    try {
      final response = await ApiClient.get('/payments/config');
      publishableKey = response['publishableKey']?.toString();
    } catch (_) {
      publishableKey = _fallbackPublishableKey;
    }

    if (publishableKey == null || publishableKey.isEmpty) {
      throw Exception('Stripe publishable key is not configured');
    }

    if (Stripe.publishableKey != publishableKey) {
      Stripe.publishableKey = publishableKey;
      await Stripe.instance.applySettings();
    }
  }

  static Future<String> createCardPaymentMethod({
    required String name,
    required String phone,
    required String address,
    required String country,
    required String city,
    required String zipCode,
  }) async {
    await ensureStripeConfigured();
    final paymentMethod = await Stripe.instance.createPaymentMethod(
      params: PaymentMethodParams.card(
        paymentMethodData: PaymentMethodData(
          billingDetails: BillingDetails(
            name: name,
            phone: phone,
            address: Address(
              city: city,
              country: country,
              line1: address,
              line2: null,
              postalCode: zipCode,
              state: null,
            ),
          ),
        ),
      ),
    );
    return paymentMethod.id;
  }

  static Future<void> startStripeCheckout({
    required String type,
    required String title,
    required double amount,
    String currency = 'eur',
    Map<String, dynamic>? reservation,
    Map<String, dynamic>? order,
    String? paymentMethodId,
  }) async {
    if (paymentMethodId != null && paymentMethodId.isNotEmpty) {
      await ApiClient.post(
        '/payments/card-payment',
        body: {
          'type': type,
          'title': title,
          'amount': amount,
          'currency': currency,
          'payment_method_id': paymentMethodId,
          if (reservation != null) 'reservation': reservation,
          if (order != null) 'order': order,
        },
      );
      return;
    }

    final response = await ApiClient.post(
      '/payments/payment-intent',
      body: {
        'type': type,
        'title': title,
        'amount': amount,
        'currency': currency,
        if (reservation != null) 'reservation': reservation,
        if (order != null) 'order': order,
      },
    );

    final clientSecret = response['clientSecret']?.toString();
    final paymentIntentId = response['paymentIntentId']?.toString();
    final publishableKey = response['publishableKey']?.toString();

    if (clientSecret == null || clientSecret.isEmpty) {
      throw Exception('Stripe did not return a payment client secret');
    }
    if (paymentIntentId == null || paymentIntentId.isEmpty) {
      throw Exception('Stripe did not return a payment intent ID');
    }
    if (publishableKey == null || publishableKey.isEmpty) {
      throw Exception('Stripe publishable key is not configured');
    }

    Stripe.publishableKey = publishableKey;
    await Stripe.instance.applySettings();
    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters: SetupPaymentSheetParameters(
        merchantDisplayName: 'AnticoEvent',
        paymentIntentClientSecret: clientSecret,
        style: ThemeMode.system,
        allowsDelayedPaymentMethods: false,
      ),
    );
    await Stripe.instance.presentPaymentSheet();

    await confirmStripePaymentIntent(paymentIntentId);
  }

  static Future<Map<String, dynamic>> confirmStripeCheckout(
    String sessionId,
  ) async {
    final response = await ApiClient.post(
      '/payments/confirm-session',
      body: {'session_id': sessionId},
    );

    if (response is Map<String, dynamic>) {
      return response;
    }
    return {};
  }

  static Future<Map<String, dynamic>> confirmStripePaymentIntent(
    String paymentIntentId,
  ) async {
    final response = await ApiClient.post(
      '/payments/confirm-payment-intent',
      body: {'payment_intent_id': paymentIntentId},
    );

    if (response is Map<String, dynamic>) {
      return response;
    }
    return {};
  }
}
