enum PaymentMethod { moncash, whatsapp }

enum OrderStatus {
  received('new'),
  awaitingPayment('awaiting_payment'),
  paid('paid'),
  paymentFailed('payment_failed');

  const OrderStatus(this.code);

  /// The name the server uses.
  final String code;
}

class OrderItem {
  const OrderItem({
    required this.id,
    required this.name,
    required this.size,
    required this.quantity,
    required this.price,
  });

  OrderItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      size = json['size'] as String,
      quantity = json['quantity'] as int,
      price = json['price'] as int;

  final String id;
  final String name;
  final String size;
  final int quantity;
  final int price;

  int get total => price * quantity;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'size': size,
    'quantity': quantity,
    'price': price,
  };
}

class Order {
  const Order({
    required this.token,
    required this.name,
    required this.phone,
    required this.address,
    required this.items,
    required this.total,
    required this.payment,
    required this.status,
    this.number,
    this.totalHtg,
    this.payUrl,
    this.notified = false,
  });

  Order.fromJson(Map<String, dynamic> json)
    : number = json['number'] as int?,
      token = json['token'] as String,
      name = json['name'] as String,
      phone = json['phone'] as String,
      address = json['address'] as String,
      items = [
        for (final item in json['items'] as List)
          OrderItem.fromJson(item as Map<String, dynamic>),
      ],
      total = json['total'] as int,
      totalHtg = json['totalHtg'] as int?,
      payment = PaymentMethod.values.byName(json['payment'] as String),
      status = OrderStatus.values.firstWhere((s) => s.code == json['status']),
      payUrl = json['payUrl'] as String?,
      notified = json['notified'] as bool;

  /// Null when the order only exists on this device (see [notified]).
  final int? number;

  /// Secret key of this order. It lets a guest see their own order.
  final String token;
  final String name;
  final String phone;
  final String address;
  final List<OrderItem> items;

  /// In US dollars.
  final int total;

  /// What MonCash charges, in gourdes.
  final int? totalHtg;
  final PaymentMethod payment;
  final OrderStatus status;

  /// The MonCash page, while the order still has to be paid.
  final String? payUrl;

  /// Whether the shop already got this order by email. If not, the customer
  /// should send it on WhatsApp.
  final bool notified;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  String get title => number == null ? 'Kòmand ou' : 'Kòmand #$number';

  String get statusLabel => switch (status) {
    OrderStatus.received =>
      notified ? 'Nou resevwa l' : 'Pou voye sou WhatsApp',
    OrderStatus.awaitingPayment => 'Poko peye',
    OrderStatus.paid => 'Peye',
    OrderStatus.paymentFailed => 'Peman an pa pase',
  };

  Map<String, dynamic> toJson() => {
    'number': number,
    'token': token,
    'name': name,
    'phone': phone,
    'address': address,
    'items': items,
    'total': total,
    'totalHtg': totalHtg,
    'payment': payment.name,
    'status': status.code,
    'payUrl': payUrl,
    'notified': notified,
  };
}
