import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';
import '../models/manufacturing_order_model.dart';
import '../models/work_order_model.dart';
import '../models/work_order_detail_model.dart';
import '../models/department_model.dart';

class OdooService {
  final String baseUrl = AppConstants.baseUrl;

  // Get list of databases
  Future<List<String>> getDatabases() async {
    try {
      print('🔵 Requesting databases from: $baseUrl');
      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "db",
          "method": "list",
          "args": []
        },
        "id": 1
      };

      print('🔵 Request body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Connection timeout - Cannot reach server');
        },
      );

      print('🔵 Response status: ${response.statusCode}');
      print('🔵 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['error'] != null) {
          print('🔴 Error from server: ${data['error']}');
          throw Exception('Server error: ${data['error']['message'] ?? data['error']}');
        }

        if (data['result'] != null) {
          final databases = List<String>.from(data['result']);
          print('✅ Databases found: $databases');
          return databases;
        } else {
          print('🔴 No result field in response');
          throw Exception('No databases found in response');
        }
      } else {
        print('🔴 HTTP Error: ${response.statusCode}');
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('🔴 Exception in getDatabases: $e');
      rethrow;
    }
  }

  // Authenticate user
  Future<int?> authenticate({
    required String database,
    required String username,
    required String password,
  }) async {
    try {
      print('🔵 Authenticating user: $username on database: $database');
      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "common",
          "method": "authenticate",
          "args": [database, username, password, {}]
        },
        "id": 2
      };

      print('🔵 Request body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Connection timeout');
        },
      );

      print('🔵 Response status: ${response.statusCode}');
      print('🔵 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['error'] != null) {
          print('🔴 Auth error: ${data['error']}');
          throw Exception('Auth error: ${data['error']['message'] ?? data['error']}');
        }

        if (data['result'] != null && data['result'] != false) {
          print('✅ Authentication successful, user ID: ${data['result']}');
          return data['result'] as int;
        } else {
          print('🔴 Authentication failed - Invalid credentials');
          return null;
        }
      } else {
        print('🔴 HTTP Error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('🔴 Exception in authenticate: $e');
      rethrow;
    }
  }

  // Get Manufacturing Orders with optional state filter
  Future<List<ManufacturingOrderModel>> getManufacturingOrders({
    required String database,
    required int userId,
    required String password,
    int limit = 0,
    String? stateFilter, // ✅ Changed from priorityFilter to stateFilter
  }) async {
    try {
      print('🔵 Fetching manufacturing orders with state filter: $stateFilter');

      // ✅ Build domain based on state filter
      List<dynamic> domain;
      if (stateFilter == 'urgent') {
        // ✅ Urgent only - priority 1, any state (confirmed or progress)
        domain = [
          "&",
          "&",
          "|",
          ["state", "=", "confirmed"],
          ["state", "=", "progress"],
          ["is_planned", "=", true],
          "&",
          ["picking_type_id.active", "=", true],
          ["priority", "=", "1"]
        ];
      } else if (stateFilter == 'progress') {
        // ✅ En cours only - state = progress
        domain = [
          "&",
          "&",
          ["state", "=", "progress"],
          ["is_planned", "=", true],
          ["picking_type_id.active", "=", true]
        ];
      } else if (stateFilter == 'confirmed') {
        // ✅ Confirmé only - state = confirmed
        domain = [
          "&",
          "&",
          ["state", "=", "confirmed"],
          ["is_planned", "=", true],
          ["picking_type_id.active", "=", true]
        ];
      } else {
        // All (both confirmed and progress, any priority, AND is_planned = true)
        domain = [
          "&",
          "&",
          "|",
          ["state", "=", "confirmed"],
          ["state", "=", "progress"],
          ["is_planned", "=", true],
          ["picking_type_id.active", "=", true]
        ];
      }

      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "mrp.production",
            "search_read",
            [domain],  // ✅ Wrapped in brackets
            {
              "fields": [
                "name",
                "id",
                "product_id",
                "date_planned_start",
                "state",
                "workorder_ids",
                "priority",
                "is_planned"
              ],
              "order": "priority desc, date_planned_start desc", // ✅ Priority 1 first, then newest
              "limit": limit
            }
          ]
        },
        "id": 1
      };

      print('🔵 Request body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Connection timeout');
        },
      );

      print('🔵 Response status: ${response.statusCode}');
      print('🔵 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['error'] != null) {
          print('🔴 Error from server: ${data['error']}');
          throw Exception('Server error: ${data['error']['message'] ?? data['error']}');
        }

        if (data['result'] != null) {
          final List results = data['result'];
          final orders = results
              .map((json) => ManufacturingOrderModel.fromJson(json))
              .toList();
          print('✅ Found ${orders.length} manufacturing orders (planned only)');
          return orders;
        } else {
          print('🔴 No result field in response');
          return [];
        }
      } else {
        print('🔴 HTTP Error: ${response.statusCode}');
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('🔴 Exception in getManufacturingOrders: $e');
      rethrow;
    }
  }

  // Get Work Orders for a Manufacturing Order
  Future<List<WorkOrderModel>> getWorkOrders({
    required String database,
    required int userId,
    required String password,
    required int productionId,
    required int departmentId,
  }) async {
    try {
      print('🔵 Fetching work orders for production: $productionId, department: $departmentId');

      // Get filtered operations based on department
      final filteredOperations = AppConstants.getOperationsByDepartment(departmentId);
      print('🔵 Filtered operations: $filteredOperations');

      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "mrp.workorder",
            "search_read",
            [
              [
                ["production_id", "=", productionId],
                "|",
                ["operation_id", "=", false],
                ["operation_id.name", "in", filteredOperations],
              ]
            ],
            {
              "fields": [
                "id",
                "name",
                "sequence",
                "operation_id",
                "workcenter_id",
                "employee_id",
                "duration_expected",
                "duration",
                "state",
                "remarque_id"
              ],
              "order": "sequence asc"
            }
          ]
        },
        "id": 3
      };

      print('🔵 Request body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(AppConstants.baseUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Connection timeout');
        },
      );

      print('🔵 Response status: ${response.statusCode}');
      print('🔵 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['error'] != null) {
          print('🔴 Error from server: ${data['error']}');
          throw Exception('Server error: ${data['error']['message'] ?? data['error']}');
        }

        if (data['result'] != null) {
          final List results = data['result'];
          final workOrders = results
              .map((json) => WorkOrderModel.fromJson(json))
              .toList();
          print('✅ Found ${workOrders.length} work orders');
          return workOrders;
        } else {
          print('🔴 No result field in response');
          return [];
        }
      } else {
        print('🔴 HTTP Error: ${response.statusCode}');
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('🔴 Exception in getWorkOrders: $e');
      rethrow;
    }
  }

  // Get Work Order Details
  Future<WorkOrderDetailModel?> getWorkOrderDetails({
    required String database,
    required int userId,
    required String password,
    required int workOrderId,
  }) async {
    try {
      print('🔵 Fetching work order details for ID: $workOrderId');

      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "mrp.workorder",
            "read",
            [
              [workOrderId]
            ],
            {
              "fields": [
                "operation_id",
                "name",
                "workcenter_id",
                "product_id",
                "production_id",
                "date_planned_start",
                "date_planned_finished",
                "date_start",
                "date_finished",
                "duration_expected",
                "duration",
                "progress",
                "next_work_order_id",
                "employee_id",
                "state"
              ]
            }
          ]
        },
        "id": 1
      };

      print('🔵 Request body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Connection timeout');
        },
      );

      print('🔵 Response status: ${response.statusCode}');
      print('🔵 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['error'] != null) {
          print('🔴 Error from server: ${data['error']}');
          throw Exception('Server error: ${data['error']['message'] ?? data['error']}');
        }

        if (data['result'] != null && data['result'].isNotEmpty) {
          final result = data['result'][0];
          final workOrder = WorkOrderDetailModel.fromJson(result);
          print('✅ Work order details loaded');
          return workOrder;
        } else {
          print('🔴 No result field in response');
          return null;
        }
      } else {
        print('🔴 HTTP Error: ${response.statusCode}');
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('🔴 Exception in getWorkOrderDetails: $e');
      rethrow;
    }
  }

  // Get Departments (filtered)
  Future<List<DepartmentModel>> getDepartments({
    required String database,
    required int userId,
    required String password,
  }) async {
    try {
      print('🔵 Fetching departments...');

      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "hr.department",
            "search_read",
            [
              [
                ["id", "in", [3, 4, 5, 7]]
              ]
            ],
            {
              "fields": ["id", "name", "complete_name"],
              "order": "name asc"
            }
          ]
        },
        "id": 1
      };

      print('🔵 Request: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(AppConstants.baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 15));

      print('🔵 Response status: ${response.statusCode}');
      print('🔵 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['error'] != null) {
          print('🔴 Error: ${data['error']}');
          throw Exception(data['error']['message'] ?? 'Error fetching departments');
        }

        if (data['result'] != null) {
          final List results = data['result'];
          final departments = results
              .map((json) => DepartmentModel.fromJson(json))
              .toList();
          print('✅ Found ${departments.length} departments');
          return departments;
        }

        return [];
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('🔴 Exception in getDepartments: $e');
      rethrow;
    }
  }

  // Get all Employees with full details
  Future<List<Map<String, dynamic>>> getEmployees({
    required String database,
    required int userId,
    required String password,
    required int departmentId,
  }) async {
    try {
      print('🔵 Fetching employees for department: $departmentId');

      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "hr.employee",
            "search_read",
            [
              [
                ["department_id", "=", departmentId]
              ]
            ],
            {
              "fields": [
                "id",
                "name",
                "job_title",
                "work_email",
                "work_phone",
                "mobile_phone",
                "user_id",
                "department_id",
                "company_id",
                "active"
              ],
              "limit": 200,
              "offset": 0,
              "order": "name asc"
            }
          ]
        },
        "id": 1
      };

      final response = await http.post(
        Uri.parse(AppConstants.baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 15));

      print('🔵 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['result'] != null) {
          final List results = data['result'];
          print('✅ Found ${results.length} employees');
          return results.map((e) => {
            'id': e['id'] as int,
            'name': e['name'] as String,
            'job_title': e['job_title'] ?? '',
            'work_email': e['work_email'] ?? '',
            'work_phone': e['work_phone'] ?? '',
            'mobile_phone': e['mobile_phone'] ?? '',
            'user_id': e['user_id'],
            'department_id': e['department_id'],
            'active': e['active'] ?? true,
          }).toList();
        }

        return [];
      } else {
        return [];
      }
    } catch (e) {
      print('🔴 Exception in getEmployees: $e');
      return [];
    }
  }

  // Get all Workcenters filtered by department
  Future<List<Map<String, dynamic>>> getWorkcenters({
    required String database,
    required int userId,
    required String password,
    int? departmentId,
  }) async {
    try {
      print('🔵 Fetching workcenters for department: $departmentId');

      // Get workcenter IDs for this department
      List<int> workcenterIds = [];
      if (departmentId != null) {
        workcenterIds = AppConstants.getWorkcentersByDepartment(departmentId);
        print('🔵 Workcenter IDs for department $departmentId: $workcenterIds');
      }

      // Build domain
      List<dynamic> domain = [
        ["active", "=", true],
        ["working_state", "!=", "blocked"]
      ];

      // Add workcenter IDs filter if available
      if (workcenterIds.isNotEmpty) {
        domain.add(["id", "in", workcenterIds]);
      }

      print('🔵 Domain: $domain');

      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "mrp.workcenter",
            "search_read",
            [domain],
            {
              "fields": ["id", "name", "code", "working_state", "capacity", "company_id"],
              "order": "name asc"
            }
          ]
        },
        "id": 2
      };

      print('🔵 Request body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 15));

      print('🔵 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['error'] != null) {
          print('🔴 Error from server: ${data['error']}');
          throw Exception('Server error: ${data['error']['message'] ?? data['error']}');
        }

        if (data['result'] != null) {
          final List results = data['result'];
          print('✅ Found ${results.length} workcenters');
          return results.map((e) => {
            'id': e['id'] as int,
            'name': e['name'] as String,
            'code': e['code'] ?? '',
            'working_state': e['working_state'] ?? '',
            'capacity': e['capacity'] ?? 0,
          }).toList();
        }

        print('🔴 No results found');
        return [];
      } else {
        return [];
      }
    } catch (e) {
      print('🔴 Exception in getWorkcenters: $e');
      return [];
    }
  }

  // Check if employee is available (disponible or occupé)
  Future<bool> isEmployeeAvailable({
    required String database,
    required int userId,
    required String password,
    required int employeeUserId,
  }) async {
    try {
      print('🔵 Checking availability for user ID: $employeeUserId');

      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "mrp.workcenter.productivity",
            "search_count",
            [
              [
                ["user_id", "=", employeeUserId],
                ["date_end", "=", false],
                ["loss_type", "in", ["productive", "performance"]]
              ]
            ]
          ]
        },
        "id": 10
      };

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['result'] != null) {
          final count = data['result'] as int;
          print('✅ Employee availability count: $count');
          return count == 0; // true = disponible, false = occupé
        }

        return true; // Default to available if error
      } else {
        return true;
      }
    } catch (e) {
      print('🔴 Exception in isEmployeeAvailable: $e');
      return true;
    }
  }

  // Update Work Order Employee
  Future<bool> updateWorkOrderEmployee({
    required String database,
    required int userId,
    required String password,
    required int workOrderId,
    required int employeeId,
  }) async {
    try {
      print('🔵 Updating work order $workOrderId with employee $employeeId');

      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "mrp.workorder",
            "write",
            [
              [workOrderId],
              {"employee_id": employeeId}
            ]
          ]
        },
        "id": 1
      };

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 15));

      print('🔵 Response status: ${response.statusCode}');
      print('🔵 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['result'] == true) {
          print('✅ Work order employee updated successfully');
          return true;
        }

        return false;
      } else {
        return false;
      }
    } catch (e) {
      print('🔴 Exception in updateWorkOrderEmployee: $e');
      return false;
    }
  }

  // Update Work Order Workcenter
  Future<bool> updateWorkOrderWorkcenter({
    required String database,
    required int userId,
    required String password,
    required int workOrderId,
    required int workcenterId,
  }) async {
    try {
      print('🔵 Updating work order $workOrderId with workcenter $workcenterId');

      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "mrp.workorder",
            "write",
            [
              [workOrderId],
              {"workcenter_id": workcenterId}
            ]
          ]
        },
        "id": 1
      };

      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['result'] == true) {
          print('✅ Work order workcenter updated successfully');
          return true;
        }

        return false;
      } else {
        return false;
      }
    } catch (e) {
      print('🔴 Exception in updateWorkOrderWorkcenter: $e');
      return false;
    }
  }

  // Finish Work Order
  Future<bool> finishWorkOrder({
    required String database,
    required int userId,
    required String password,
    required int workOrderId,
  }) async {
    try {
      final requestBody = {
        "jsonrpc": "2.0",
        "method": "call",
        "params": {
          "service": "object",
          "method": "execute_kw",
          "args": [
            database,
            userId,
            password,
            "mrp.workorder",
            "button_finish",
            [[workOrderId]]
          ]
        },
        "id": 7
      };

      print('🔵 Finishing work order: $workOrderId');
      print('🔵 URL: ${AppConstants.baseUrl}');
      print('🔵 Request: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse(AppConstants.baseUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      print('🔵 Response status: ${response.statusCode}');
      print('🔵 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['error'] != null) {
          print('🔴 Error: ${data['error']}');
          final errorMessage = data['error']['data']?['message'] ??
              data['error']['message'] ??
              'Error finishing work order';
          throw Exception(errorMessage);
        }

        print('✅ Work order finished successfully');
        return true;
      } else {
        throw Exception('Failed to finish work order: ${response.statusCode}');
      }
    } catch (e) {
      print('🔴 Error finishing work order: $e');
      rethrow;
    }
  }
}
