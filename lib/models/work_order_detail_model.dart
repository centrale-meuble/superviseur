class WorkOrderDetailModel {
  final int id;
  final String operationName;
  final String productName;
  final String productionName;
  final int? employeeIdValue;
  final String employeeName;
  final int? workcenterIdValue;
  final String workcenterName;
  final double durationExpected;
  final double duration;
  final double progress;
  final String? datePlannedStart;
  final String? datePlannedFinished;
  final String? dateStart;
  final String? dateFinished;
  final bool hasNextWorkOrder;
  final String nextWorkOrderName;
  final String state;

  WorkOrderDetailModel({
    required this.id,
    required this.operationName,
    required this.productName,
    required this.productionName,
    this.employeeIdValue,
    required this.employeeName,
    this.workcenterIdValue,
    required this.workcenterName,
    required this.durationExpected,
    required this.duration,
    required this.progress,
    this.datePlannedStart,
    this.datePlannedFinished,
    this.dateStart,
    this.dateFinished,
    required this.hasNextWorkOrder,
    required this.nextWorkOrderName,
    required this.state,
  });

  factory WorkOrderDetailModel.fromJson(Map<String, dynamic> json) {
    return WorkOrderDetailModel(
      id: json['id'] as int? ?? 0,

      // ✅ هنا التعديل: fallback على workcenter + normalize
      operationName: _extractOperationName(json['operation_id'], json['workcenter_id']),

      productName: _extractName(json['product_id']),
      productionName: _extractName(json['production_id']),
      employeeIdValue: _extractId(json['employee_id']),
      employeeName: _extractName(json['employee_id']),
      workcenterIdValue: _extractId(json['workcenter_id']),
      workcenterName: _extractName(json['workcenter_id']),
      durationExpected: _toDouble(json['duration_expected']),
      duration: _toDouble(json['duration']),
      progress: _toDouble(json['progress']),
      datePlannedStart: _toString(json['date_planned_start']),
      datePlannedFinished: _toString(json['date_planned_finished']),
      dateStart: _toString(json['date_start']),
      dateFinished: _toString(json['date_finished']),
      hasNextWorkOrder: _extractId(json['next_work_order_id']) != null,
      nextWorkOrderName: _extractName(json['next_work_order_id']),
      state: _toString(json['state']) ?? 'pending',
    );
  }

  // Extract ID from Odoo format [id, name] or handle false/null
  static int? _extractId(dynamic value) {
    if (value == null) return null;
    if (value == false) return null;
    if (value is bool) return null;
    if (value is int) return value;
    if (value is List && value.isNotEmpty) {
      final firstValue = value[0];
      if (firstValue is int) return firstValue;
    }
    return null;
  }

  // Extract name from Odoo format [id, name] or handle false/null
  static String _extractName(dynamic value) {
    if (value == null) return 'N/A';
    if (value == false) return 'N/A';
    if (value is bool) return 'N/A';
    if (value is String) return value;
    if (value is List && value.length > 1) {
      final secondValue = value[1];
      return secondValue?.toString() ?? 'N/A';
    }
    return 'N/A';
  }

  // ✅ normalize rules (حسب اللي طلبتو)
  static String _normalizeWorkcenterName(String name) {
    var s = name.trim();

    if (s == 'COUPE MOUSSE / COLLAGE') return 'COUPE MOUSSE';

    // remove trailing number
    s = s.replaceAll(RegExp(r'\s+\d+$'), '');

    // clean spaces
    s = s.replaceAll(RegExp(r'\s+'), ' ');

    return s;
  }

  // ✅ operation name logic:
  // - إذا operation_id موجودة => اسم العملية
  // - إذا false => اسم workcenter بعد normalize
  static String _extractOperationName(dynamic operationId, dynamic workcenterId) {
    final op = _extractName(operationId);
    if (op != 'N/A') return op;

    final wc = _extractName(workcenterId);
    if (wc != 'N/A') return _normalizeWorkcenterName(wc);

    return 'N/A';
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value == false) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static String? _toString(dynamic value) {
    if (value == null) return null;
    if (value == false) return null;
    if (value is bool) return null;
    if (value is String) return value;
    return value.toString();
  }
}
