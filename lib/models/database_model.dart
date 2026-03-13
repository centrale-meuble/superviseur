class DatabaseModel {
  final String name;

  DatabaseModel({required this.name});

  factory DatabaseModel.fromJson(String name) {
    return DatabaseModel(name: name);
  }
}
