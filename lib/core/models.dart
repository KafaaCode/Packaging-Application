/// Data models mirroring the API resources.

double _d(dynamic v) => v == null ? 0 : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0);
int _i(dynamic v) => v == null ? 0 : (v is num ? v.toInt() : int.tryParse(v.toString()) ?? 0);

Map<String, String> _tr(dynamic v) =>
    v is Map ? v.map((k, x) => MapEntry(k.toString(), x?.toString() ?? '')) : <String, String>{};

class AppUser {
  AppUser({
    required this.id, required this.companyName, required this.fullName, required this.email,
    required this.role, this.avatar, this.phone, this.isActive = true, this.ordersCount,
  });
  final int id;
  final String companyName, fullName, email, role;
  final String? avatar, phone;
  final bool isActive;
  final int? ordersCount;

  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'],
        companyName: j['company_name'] ?? '',
        fullName: j['full_name'] ?? '',
        email: j['email'] ?? '',
        role: j['role'] ?? 'customer',
        avatar: j['avatar'],
        phone: j['phone'],
        isActive: j['is_active'] ?? true,
        ordersCount: j['orders_count'],
      );
}

class Category {
  Category({
    required this.id, required this.name, this.description, this.image, this.minOrder = 1, this.startingPrice,
    this.nameTr = const {}, this.descTr = const {}, this.isActive = true,
  });
  final int id;
  final String name;
  final String? description, image;
  final int minOrder;
  final double? startingPrice;
  final Map<String, String> nameTr, descTr;
  final bool isActive;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'],
        name: j['name']?.toString() ?? '',
        description: j['description']?.toString(),
        image: j['image'],
        minOrder: _i(j['min_order_quantity']),
        startingPrice: j['starting_price'] == null ? null : _d(j['starting_price']),
        nameTr: _tr(j['name_translations']),
        descTr: _tr(j['description_translations']),
        isActive: j['is_active'] ?? true,
      );
}

class Product {
  Product({
    required this.id, required this.categoryId, required this.name, required this.price, required this.minOrder,
    this.shortTitle, this.description, this.mainImage, this.images = const [], this.categoryName,
    this.nameTr = const {}, this.shortTr = const {}, this.descTr = const {},
    this.isActive = true, this.discountPercent,
  });
  final int id, categoryId, minOrder;
  final double? discountPercent;
  final String name;
  final String? shortTitle, description, mainImage, categoryName;
  final double price;
  final List<String> images;
  final Map<String, String> nameTr, shortTr, descTr;
  final bool isActive;

  bool get hasDiscount => (discountPercent ?? 0) > 0;

  /// Unit price after the discount (the server computes the same value).
  double get finalPrice => hasDiscount ? double.parse((price * (1 - discountPercent! / 100)).toStringAsFixed(2)) : price;

  /// Gallery: main image first, then the extra images.
  List<String> get gallery => [if (mainImage != null) mainImage!, ...images];

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'],
        categoryId: _i(j['category_id']),
        name: j['name']?.toString() ?? '',
        price: _d(j['price']),
        minOrder: _i(j['min_order_quantity']),
        shortTitle: j['short_title']?.toString(),
        description: j['description']?.toString(),
        mainImage: j['main_image'],
        images: (j['images'] as List? ?? []).map((e) => e['url'].toString()).toList(),
        categoryName: j['category'] is Map ? j['category']['name']?.toString() : null,
        nameTr: _tr(j['name_translations']),
        shortTr: _tr(j['short_title_translations']),
        descTr: _tr(j['description_translations']),
        isActive: j['is_active'] ?? true,
        discountPercent: j['discount_percent'] == null ? null : _d(j['discount_percent']),
      );
}

class Totals {
  Totals({this.subtotal = 0, this.taxRate = 10, this.tax = 0, this.insurance = 0, this.grand = 0});
  final double subtotal, taxRate, tax, insurance, grand;
  factory Totals.fromJson(Map<String, dynamic> j) => Totals(
        subtotal: _d(j['subtotal']), taxRate: _d(j['tax_rate']), tax: _d(j['tax_amount']),
        insurance: _d(j['insurance_amount']), grand: _d(j['grand_total']),
      );
}

class CartItem {
  CartItem({required this.id, required this.productId, required this.name, required this.quantity, required this.minOrder, required this.unitPrice, this.category, this.image, this.originalPrice, this.discountPercent});
  final int id, productId, quantity, minOrder;
  final double? originalPrice, discountPercent;
  final String name;
  final String? category, image;
  final double unitPrice;
  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
        id: j['id'], productId: j['product_id'], name: j['name']?.toString() ?? '', quantity: _i(j['quantity']),
        minOrder: _i(j['min_order_quantity']), unitPrice: _d(j['unit_price']),
        category: j['category']?.toString(), image: j['image'],
        originalPrice: j['original_price'] == null ? null : _d(j['original_price']),
        discountPercent: j['discount_percent'] == null ? null : _d(j['discount_percent']),
      );
}

class Cart {
  Cart({this.items = const [], Totals? totals}) : totals = totals ?? Totals();
  final List<CartItem> items;
  final Totals totals;
  factory Cart.fromJson(Map<String, dynamic> j) => Cart(
        items: (j['items'] as List).map((e) => CartItem.fromJson(Map<String, dynamic>.from(e))).toList(),
        totals: Totals.fromJson(Map<String, dynamic>.from(j['totals'])),
      );
}

class OrderItem {
  OrderItem({required this.name, required this.quantity, required this.unitPrice, required this.lineTotal, this.image});
  final String name;
  final String? image;
  final int quantity;
  final double unitPrice, lineTotal;
  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
        name: j['name']?.toString() ?? '', quantity: _i(j['quantity']), unitPrice: _d(j['unit_price']),
        lineTotal: _d(j['line_total']), image: j['image'],
      );
}

class StatusStep {
  StatusStep(this.status, this.at, this.note);
  final String status;
  final DateTime? at;
  final String? note;
}

class Order {
  Order({
    required this.id, required this.number, required this.status, required this.totals, required this.createdAt,
    this.paymentStatus = 'unpaid', this.deliveryTime, this.adminNote, this.customerNote,
    this.itemsCount = 0, this.items = const [], this.customer, this.history = const [],
  });
  final int id, itemsCount;
  final String number, status, paymentStatus;
  final String? deliveryTime, adminNote, customerNote;
  final Totals totals;
  final DateTime? createdAt;
  final List<OrderItem> items;
  final AppUser? customer;
  final List<StatusStep> history;

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'],
        number: j['order_number'] ?? '',
        status: j['status'] ?? 'pending',
        totals: Totals.fromJson(j),
        createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '')?.toLocal(),
        paymentStatus: j['payment_status'] ?? 'unpaid',
        deliveryTime: j['delivery_time'],
        adminNote: j['admin_note'],
        customerNote: j['customer_note'],
        itemsCount: _i(j['items_count']),
        items: (j['items'] as List? ?? []).map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e))).toList(),
        customer: j['customer'] is Map ? AppUser.fromJson(Map<String, dynamic>.from(j['customer'])) : null,
        history: (j['history'] as List? ?? [])
            .map((e) => StatusStep(e['to_status'], DateTime.tryParse(e['created_at']?.toString() ?? '')?.toLocal(), e['note']))
            .toList(),
      );
}

class Reply {
  Reply(this.id, this.body, this.isAdmin, this.at);
  final int id;
  final String body;
  final bool isAdmin;
  final DateTime? at;
}

class Ticket {
  Ticket({required this.id, required this.title, required this.content, required this.status, this.user, this.lastReply, this.replies = const [], this.updatedAt});
  final int id;
  final String title, content, status;
  final AppUser? user;
  final String? lastReply;
  final List<Reply> replies;
  final DateTime? updatedAt;

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
        id: j['id'], title: j['title'] ?? '', content: j['content'] ?? '', status: j['status'] ?? 'open',
        user: j['user'] is Map ? AppUser.fromJson(Map<String, dynamic>.from(j['user'])) : null,
        lastReply: j['last_reply'],
        updatedAt: DateTime.tryParse(j['updated_at']?.toString() ?? '')?.toLocal(),
        replies: (j['replies'] as List? ?? [])
            .map((r) => Reply(r['id'], r['body'] ?? '', r['is_admin'] ?? false, DateTime.tryParse(r['created_at']?.toString() ?? '')?.toLocal()))
            .toList(),
      );
}

class AppSettings {
  AppSettings(this.map);
  final Map<String, String> map;
  String? operator [](String k) => map[k];
  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(j.map((k, v) => MapEntry(k, v?.toString() ?? '')));
}
