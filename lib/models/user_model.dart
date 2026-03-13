class UserModel {
  final int? userId;
  final String username;
  final String database;
  final String? sessionId;

  UserModel({
    this.userId,
    required this.username,
    required this.database,
    this.sessionId,
  });

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'username': username,
      'database': database,
      'session_id': sessionId,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      userId: json['user_id'],
      username: json['username'],
      database: json['database'],
      sessionId: json['session_id'],
    );
  }
}
