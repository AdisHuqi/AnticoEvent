import '../models/product_order.dart';
import 'api_client.dart';
import 'payment_service_backend.dart';

class ProductOrderServiceBackend {
  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static Future<bool> createOrder({
    required List<Map<String, dynamic>> items,
    required String paymentMethod,
    required String shippingMethod,
    required String shippingCountry,
    double discountPercent = 0,
    double shippingFee = 0,
    Map<String, dynamic>? shippingInfo,
    String? paymentMethodId,
  }) async {
    try {
      final response = await ApiClient.post(
        '/product-orders',
        body: {
          'items': items,
          'payment_method': paymentMethod,
          'shipping_method': shippingMethod,
          'shipping_country': shippingCountry,
          'discount_percent': discountPercent,
          'shipping_fee': shippingFee,
          if (shippingInfo != null) 'shipping_info': shippingInfo,
        },
      );

      return response['orderId'] != null;
    } catch (e) {
      throw Exception('Failed to create product order: $e');
    }
  }

  static Future<void> startStripeOrderCheckout({
    required String title,
    required List<Map<String, dynamic>> items,
    required String shippingMethod,
    required String shippingCountry,
    required double amount,
    double discountPercent = 0,
    double shippingFee = 0,
    Map<String, dynamic>? shippingInfo,
    String? paymentMethodId,
  }) async {
    await PaymentServiceBackend.startStripeCheckout(
      type: 'product',
      title: title,
      amount: amount,
      paymentMethodId: paymentMethodId,
      order: {
        'items': items,
        'payment_method': 'card',
        'shipping_method': shippingMethod,
        'shipping_country': shippingCountry,
        'discount_percent': discountPercent,
        'shipping_fee': shippingFee,
        if (shippingInfo != null) 'shipping_info': shippingInfo,
      },
    );
  }

  static Future<List<ProductOrder>> getMyOrders() async {
    try {
      final response = await ApiClient.get('/product-orders/mine');
      final ordersData = response['orders'];
      if (ordersData is! List) {
        return const [];
      }

      return ordersData.whereType<Map>().map((rawOrder) {
        final order = Map<String, dynamic>.from(rawOrder);
        final rawItems = order['items'];
        final items = rawItems is List
            ? rawItems.whereType<Map>().map((rawItem) {
                final item = Map<String, dynamic>.from(rawItem);
                return ProductOrderItem(
                  productId: item['product_id']?.toString() ?? '',
                  productTitle: item['product_title']?.toString() ?? 'Product',
                  unitPrice: _toDouble(item['unit_price']),
                  quantity: _toInt(item['quantity']),
                  lineTotal: _toDouble(item['line_total']),
                  reviewVerificationCode:
                      item['review_verification_code']?.toString(),
                );
              }).toList()
            : <ProductOrderItem>[];

        return ProductOrder(
          id: order['id']?.toString() ?? '',
          paymentMethod: order['payment_method']?.toString() ?? 'card',
          status: order['status']?.toString() ?? 'pending',
          confirmedReceivedAt: order['confirmed_received_at'] != null
              ? DateTime.tryParse(order['confirmed_received_at'].toString())
              : null,
          issueMessage: order['issue_message']?.toString(),
          issueReportedAt: order['issue_reported_at'] != null
              ? DateTime.tryParse(order['issue_reported_at'].toString())
              : null,
          ticketStatus: order['ticket_status']?.toString() ?? 'open',
          ticketAdminReply: order['ticket_admin_reply']?.toString(),
          ticketAdminRepliedAt: order['ticket_admin_replied_at'] != null
              ? DateTime.tryParse(order['ticket_admin_replied_at'].toString())
              : null,
          ticketClosedAt: order['ticket_closed_at'] != null
              ? DateTime.tryParse(order['ticket_closed_at'].toString())
              : null,
          shippingMethod: order['shipping_method']?.toString(),
          shippingCountry: order['shipping_country']?.toString(),
          subtotalAmount: _toDouble(order['subtotal_amount']),
          discountPercent: _toDouble(order['discount_percent']),
          discountAmount: _toDouble(order['discount_amount']),
          totalAmount: _toDouble(order['total_amount']),
          createdAt: order['created_at'] != null
              ? DateTime.tryParse(order['created_at'].toString()) ??
                  DateTime.now()
              : DateTime.now(),
          items: items,
        );
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch product orders: $e');
    }
  }

  static Future<bool> confirmReceived(String orderId) async {
    try {
      final response = await ApiClient.post(
        '/product-orders/$orderId/confirm-received',
        body: {},
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to confirm order receipt: $e');
    }
  }

  static Future<bool> reportIssue({
    required String orderId,
    required String issueMessage,
  }) async {
    try {
      final response = await ApiClient.post(
        '/product-orders/$orderId/report-issue',
        body: {
          'issue_message': issueMessage,
        },
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to open issue ticket: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getAllIssueTicketsAdmin() async {
    try {
      final response = await ApiClient.get('/product-orders/issues/admin');
      final tickets = response['tickets'];
      if (tickets is! List) {
        return const [];
      }
      return tickets
          .whereType<Map>()
          .map((ticket) => Map<String, dynamic>.from(ticket))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch issue tickets: $e');
    }
  }

  static Future<bool> respondToIssueTicket({
    required String orderId,
    String replyMessage = '',
    bool closeTicket = false,
  }) async {
    try {
      final response = await ApiClient.post(
        '/product-orders/issues/$orderId/respond',
        body: {
          'reply_message': replyMessage,
          'close_ticket': closeTicket,
        },
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to update issue ticket: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getAllOrdersAdmin() async {
    try {
      final response = await ApiClient.get('/product-orders/admin');
      final orders = response['orders'];
      if (orders is! List) {
        return const [];
      }
      return orders
          .whereType<Map>()
          .map((order) => Map<String, dynamic>.from(order))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch product orders: $e');
    }
  }

  static Future<bool> updateOrderStatusAdmin({
    required String orderId,
    required String status,
  }) async {
    try {
      final response = await ApiClient.patch(
        '/product-orders/admin/$orderId/status',
        body: {'status': status},
      );
      return response['message'] != null;
    } catch (e) {
      throw Exception('Failed to update product order status: $e');
    }
  }
}
