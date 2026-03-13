class WorkOrderModel {
  final int id;
  final int sequence;
  final String operationName;
  final String state;

  WorkOrderModel({
    required this.id,
    required this.sequence,
    required this.operationName,
    required this.state,
  });

  factory WorkOrderModel.fromJson(Map<String, dynamic> json) {
    String normalizeWorkcenterName(String name) {
      var s = name.trim();

      // Special mappings (حسب اللي طلبتو)
      if (s == 'COUPE MOUSSE / COLLAGE') return 'COUPE MOUSSE';

      // Remove trailing number: "XXXX 1" => "XXXX"
      s = s.replaceAll(RegExp(r'\s+\d+$'), '');

      // Fix double spaces
      s = s.replaceAll(RegExp(r'\s+'), ' ');

      return s;
    }

    String parseName(dynamic operationId, dynamic workcenterId) {
      // 1) إذا العملية موجودة: خذ اسم العملية (أفضل)
      if (operationId is List && operationId.length > 1 && operationId[1] != null) {
        return operationId[1].toString();
      }

      // 2) إذا العملية false: خذ اسم مركز العمل ولكن مطبّع
      if (workcenterId is List && workcenterId.length > 1 && workcenterId[1] != null) {
        return normalizeWorkcenterName(workcenterId[1].toString());
      }

      return 'No Operation';
    }

    return WorkOrderModel(
      id: json['id'] ?? 0,
      sequence: json['sequence'] ?? 0,
      operationName: parseName(json['operation_id'], json['workcenter_id']),
      state: json['state'] ?? '',
    );
  }


  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sequence': sequence,
      'operation_name': operationName,
      'state': state,
    };
  }
}
