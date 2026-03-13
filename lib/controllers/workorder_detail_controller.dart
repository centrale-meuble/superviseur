import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/work_order_detail_model.dart';
import '../services/odoo_service.dart';
import '../utils/constants.dart';

class WorkOrderDetailController extends ChangeNotifier {
  final OdooService _odooService = OdooService();

  WorkOrderDetailModel? _workOrderDetail;
  List<Map<String, dynamic>> _employees = [];
  List<Map<String, dynamic>> _workcenters = [];
  Map<int, bool> _employeeAvailability = {};
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;

  int? _selectedEmployeeId;
  int? _selectedWorkcenterId;

  WorkOrderDetailModel? get workOrderDetail => _workOrderDetail;
  List<Map<String, dynamic>> get employees => _employees;
  List<Map<String, dynamic>> get workcenters => _workcenters;
  Map<int, bool> get employeeAvailability => _employeeAvailability;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  int? get selectedEmployeeId => _selectedEmployeeId;
  int? get selectedWorkcenterId => _selectedWorkcenterId;

  // Load Work Order Details
  Future<void> loadWorkOrderDetails(int workOrderId, String password) async {
    print('🔵 Starting loadWorkOrderDetails for ID: $workOrderId');
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt(AppConstants.keyUserId);
      final database = prefs.getString(AppConstants.keyDatabase);
      final departmentId = prefs.getInt(AppConstants.keyDepartmentId);  // ✅ Get department

      if (userId == null || database == null || departmentId == null) {
        _errorMessage = 'User not authenticated or department not selected';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Load work order details
      _workOrderDetail = await _odooService.getWorkOrderDetails(
        database: database,
        userId: userId,
        password: password,
        workOrderId: workOrderId,
      );

      // Load employees and workcenters with department filter
      final employeesRaw = await _odooService.getEmployees(
        database: database,
        userId: userId,
        password: password,
        departmentId: departmentId,  // ✅ Pass department
      );

      final workcentersRaw = await _odooService.getWorkcenters(
        database: database,
        userId: userId,
        password: password,
        departmentId: departmentId,
      );

      // Remove duplicates using Set to ensure uniqueness
      final seenEmployeeIds = <int>{};
      _employees = [];
      for (var employee in employeesRaw) {
        final id = employee['id'] as int;
        if (!seenEmployeeIds.contains(id)) {
          seenEmployeeIds.add(id);
          _employees.add(employee);
        } else {
          print('⚠️ Duplicate employee removed: ID=$id, Name=${employee['name']}');
        }
      }

      final seenWorkcenterIds = <int>{};
      _workcenters = [];
      for (var workcenter in workcentersRaw) {
        final id = workcenter['id'] as int;
        if (!seenWorkcenterIds.contains(id)) {
          seenWorkcenterIds.add(id);
          _workcenters.add(workcenter);
        } else {
          print('⚠️ Duplicate workcenter removed: ID=$id, Name=${workcenter['name']}');
        }
      }

      print('✅ Unique employees: ${_employees.length}, Unique workcenters: ${_workcenters.length}');

      // Set selected values AFTER removing duplicates and validate they exist
      if (_workOrderDetail != null) {
        final empId = _workOrderDetail!.employeeIdValue;
        final wcId = _workOrderDetail!.workcenterIdValue;

        // Validate employee ID exists
        if (empId != null && _employees.any((e) => e['id'] == empId)) {
          _selectedEmployeeId = empId;
          print('✅ Selected employee ID: $empId');
        } else {
          _selectedEmployeeId = null;
          print('⚠️ Employee ID $empId not found in list, setting to null');
        }

        // Validate workcenter ID exists
        if (wcId != null && _workcenters.any((w) => w['id'] == wcId)) {
          _selectedWorkcenterId = wcId;
          print('✅ Selected workcenter ID: $wcId');
        } else {
          _selectedWorkcenterId = null;
          print('⚠️ Workcenter ID $wcId not found in list, setting to null');
        }
      }

      // Check availability for each employee
      for (var employee in _employees) {
        final userId = employee['user_id'];
        if (userId != null && userId != false) {
          int userIdValue;
          if (userId is List && userId.isNotEmpty) {
            userIdValue = userId[0] as int;
          } else if (userId is int) {
            userIdValue = userId;
          } else {
            continue;
          }

          final isAvailable = await _odooService.isEmployeeAvailable(
            database: database,
            userId: prefs.getInt(AppConstants.keyUserId)!,
            password: password,
            employeeUserId: userIdValue,
          );
          _employeeAvailability[employee['id']] = isAvailable;
        }
      }

      print('✅ Loaded work order details with ${_employees.length} employees and ${_workcenters.length} workcenters');
      _isLoading = false;
      notifyListeners();

    } catch (e) {
      _errorMessage = 'Error: ${e.toString()}';
      print('🔴 Error loading work order details: $_errorMessage');
      _isLoading = false;
      notifyListeners();
    }
  }




  // Set selected employee
  void setSelectedEmployee(int? employeeId) {
    _selectedEmployeeId = employeeId;
    notifyListeners();
  }

  // Set selected workcenter
  void setSelectedWorkcenter(int? workcenterId) {
    _selectedWorkcenterId = workcenterId;
    notifyListeners();
  }

  // Finish work order
  Future<bool> finishWorkOrder(int workOrderId, String password) async {
    print('🔵 Starting finishWorkOrder for ID: $workOrderId');
    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt(AppConstants.keyUserId);
      final database = prefs.getString(AppConstants.keyDatabase);

      if (userId == null || database == null) {
        _errorMessage = 'User not authenticated';
        _isSaving = false;
        notifyListeners();
        return false;
      }

      await _odooService.finishWorkOrder(
        database: database,
        userId: userId,
        password: password,
        workOrderId: workOrderId,
      );

      _successMessage = 'Operation terminated successfully';
      print('✅ Work order finished successfully');

      // Refresh the data
      await loadWorkOrderDetails(workOrderId, password);

      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error finishing work order: ${e.toString()}';
      print('🔴 Error: $_errorMessage');
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // Save changes
  Future<bool> saveChanges(int workOrderId, String password) async {
    print('🔵 Saving changes for work order: $workOrderId');
    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt(AppConstants.keyUserId);
      final database = prefs.getString(AppConstants.keyDatabase);

      if (userId == null || database == null) {
        _errorMessage = 'User not authenticated';
        _isSaving = false;
        notifyListeners();
        return false;
      }

      bool success = true;

      // Update employee if changed
      if (_selectedEmployeeId != null &&
          _selectedEmployeeId != _workOrderDetail?.employeeIdValue) {
        final employeeUpdated = await _odooService.updateWorkOrderEmployee(
          database: database,
          userId: userId,
          password: password,
          workOrderId: workOrderId,
          employeeId: _selectedEmployeeId!,
        );
        success = success && employeeUpdated;
      }

      // Update workcenter if changed
      if (_selectedWorkcenterId != null &&
          _selectedWorkcenterId != _workOrderDetail?.workcenterIdValue) {
        final workcenterUpdated = await _odooService.updateWorkOrderWorkcenter(
          database: database,
          userId: userId,
          password: password,
          workOrderId: workOrderId,
          workcenterId: _selectedWorkcenterId!,
        );
        success = success && workcenterUpdated;
      }

      if (success) {
        _successMessage = 'Modifications enregistrées avec succès';
        print('✅ Changes saved successfully');

        // Reload data
        await loadWorkOrderDetails(workOrderId, password);
      } else {
        _errorMessage = 'Erreur lors de l\'enregistrement';
      }

      _isSaving = false;
      notifyListeners();
      return success;

    } catch (e) {
      _errorMessage = 'Error: ${e.toString()}';
      print('🔴 Error saving changes: $_errorMessage');
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // Refresh
  Future<void> refresh(int workOrderId, String password) async {
    await loadWorkOrderDetails(workOrderId, password);
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }
}
