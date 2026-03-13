class ManufacturingOrderModel {
  final int id;
  final String name;
  final String productName;
  final String datePlannedStart;
  final String? state;
  final bool hasWorkOrders;
  final int workOrdersCount;
  final String priority;
  final bool? isPlanned;
  final String? origin; // ✅ Source field
  final double? productQty; // ✅ Quantité field

  ManufacturingOrderModel({
    required this.id,
    required this.name,
    required this.productName,
    required this.datePlannedStart,
    this.state,
    required this.hasWorkOrders,
    required this.workOrdersCount,
    required this.priority,
    this.isPlanned,
    this.origin,
    this.productQty,
  });

  factory ManufacturingOrderModel.fromJson(Map<String, dynamic> json) {
    final productId = json['product_id'];
    String productName = 'Unknown Product';
    if (productId is List && productId.length > 1) {
      productName = productId[1].toString();
      productName = _cleanProductName(productName);
    }

    final workorderIds = json['workorder_ids'];
    int workOrdersCount = 0;
    bool hasWorkOrders = false;
    if (workorderIds is List) {
      workOrdersCount = workorderIds.length;
      hasWorkOrders = workOrdersCount > 0;
    }

    return ManufacturingOrderModel(
      id: json['id'] as int,
      name: json['name'] as String,
      productName: productName,
      datePlannedStart: json['date_planned_start'] as String,
      state: json['state'] as String?,
      hasWorkOrders: hasWorkOrders,
      workOrdersCount: workOrdersCount,
      priority: json['priority']?.toString() ?? '0',
      isPlanned: json['is_planned'] as bool?,
      origin: json['origin'] as String?, // ✅ Parse origin
      productQty: json['product_qty'] != null
          ? (json['product_qty'] is int
          ? (json['product_qty'] as int).toDouble()
          : json['product_qty'] as double)
          : null, // ✅ Parse product_qty
    );
  }

  static String _cleanProductName(String productName) {
    String cleaned = productName.replaceAll(RegExp(r'\[.*?\]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ');
    cleaned = cleaned.trim();
    return cleaned.isEmpty ? 'Unknown Product' : cleaned;
  }

  bool get isUrgent => priority == '1';
}
