class DepartmentModel {
  final int id;
  final String name;
  final String completeName;

  DepartmentModel({
    required this.id,
    required this.name,
    required this.completeName,
  });

  factory DepartmentModel.fromJson(Map<String, dynamic> json) {
    return DepartmentModel(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      completeName: json['complete_name'] as String? ?? json['name'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'complete_name': completeName,
    };
  }
}
