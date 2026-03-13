class AppConstants {
  static const String baseUrl = 'http://odoo.exploit-consult.com:9000/jsonrpc';
  static const String companyLogo = 'assets/images/company_logo.png';

  // Department IDs
  static const int departmentConfection = 3;
  static const int departmentCoupeDivers = 4;
  static const int departmentMenuiserie = 7;
  static const int departmentTapisserie = 5;

  // Filtered Operations per Department
  static const List<String> filteredOperationsConfection = [
    'COUPE TISSU',
    'COUTURE SURPICURE',
    'MONTAGE COUTURE',
    'MONATGE COUTURE',
    'SURJET',
    'SURPICURE COUTURE',
  ];

  static const List<String> filteredOperationsCoupeDivers = [
    'COUPE DIVERS',
    'COUPE MOUSSE',
    'COUSSINAGE',
    'COUPE TNT+OUAT',
  ];

  static const List<String> filteredOperationsTapisserie = [
    'TAPISSERIE'
  ];

  static const List<String> filteredOperationsMenuiserie = [
    'ASSEMBLAGE CARCASSE',
    'CIRCULAIRE',
    'CNC',
    'RABOTEUSE',
    'SCIE A PANNEAUX',
    'SCIE A RUBAN',
    'TOUPIE',
    'SCIE A TABLE',
    'COUPE SALBA',

  ];

  // Helper method to get operations by department
  static List<String> getOperationsByDepartment(int departmentId) {
    switch (departmentId) {
      case departmentConfection:
        return filteredOperationsConfection;
      case departmentCoupeDivers:
        return filteredOperationsCoupeDivers;
      case departmentTapisserie:
        return filteredOperationsTapisserie;
      case departmentMenuiserie:
        return filteredOperationsMenuiserie;
      default:
        return [];
    }
  }



  // Workcenter IDs per Department
  static const Map<int, List<int>> departmentWorkcenters = {
    departmentConfection: [25, 26, 30, 31, 32, 33, 34, 35],
    departmentCoupeDivers: [40, 42],
    departmentMenuiserie: [28, 29, 36, 37, 38, 39, 58, 59, 61, 62, 63],
    departmentTapisserie: [41, 44, 45, 48, 49, 50, 52],
  };

// Helper method to get workcenters by department
  static List<int> getWorkcentersByDepartment(int departmentId) {
    return departmentWorkcenters[departmentId] ?? [];
  }




  // SharedPreferences Keys
  static const String keyUserId = 'user_id';
  static const String keyUsername = 'username';
  static const String keyPassword = 'user_password';
  static const String keyDatabase = 'database';
  static const String keySessionId = 'session_id';
  static const String keyLanguage = 'language';
  static const String keyRememberMe = 'remember_me';
  static const String keySavedUsername = 'saved_username';
  static const String keySavedPassword = 'saved_password';
  static const String keySavedDatabase = 'saved_database';
  static const String keyDepartmentId = 'department_id';  // ✅ New
  static const String keyDepartmentName = 'department_name';  // ✅ New


  // App Version
  static const String appVersionFull = 'v1.0.4';

}
