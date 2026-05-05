class ProductOrderItem {
  final String productId;
  final String productTitle;
  final double unitPrice;
  final int quantity;
  final double lineTotal;
  final String? reviewVerificationCode;

  ProductOrderItem({
    required this.productId,
    required this.productTitle,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
    this.reviewVerificationCode,
  });
}

class ProductOrder {
  final String id;
  final String paymentMethod;
  final String status;
  final DateTime? confirmedReceivedAt;
  final String? issueMessage;
  final DateTime? issueReportedAt;
  final String ticketStatus;
  final String? ticketAdminReply;
  final DateTime? ticketAdminRepliedAt;
  final DateTime? ticketClosedAt;
  final String? shippingMethod;
  final String? shippingCountry;
  final double subtotalAmount;
  final double discountPercent;
  final double discountAmount;
  final double totalAmount;
  final DateTime createdAt;
  final List<ProductOrderItem> items;

  ProductOrder({
    required this.id,
    required this.paymentMethod,
    required this.status,
    required this.confirmedReceivedAt,
    required this.issueMessage,
    required this.issueReportedAt,
    required this.ticketStatus,
    required this.ticketAdminReply,
    required this.ticketAdminRepliedAt,
    required this.ticketClosedAt,
    required this.shippingMethod,
    required this.shippingCountry,
    required this.subtotalAmount,
    required this.discountPercent,
    required this.discountAmount,
    required this.totalAmount,
    required this.createdAt,
    required this.items,
  });
}
