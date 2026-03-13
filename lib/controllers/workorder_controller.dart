import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/work_order_model.dart';
import '../services/odoo_service.dart';
import '../utils/constants.dart';

class WorkOrderController extends ChangeNotifier {
  final OdooService _odooService = OdooService();

  List<WorkOrderModel> _workOrders = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<WorkOrderModel> get workOrders => _workOrders;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Load Work Orders for a Manufacturing Order
  Future<void> loadWorkOrders(int productionId, String password) async {
    print('🔵 Starting loadWorkOrders for production ID: $productionId');
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt(AppConstants.keyUserId);
      final database = prefs.getString(AppConstants.keyDatabase);
      final departmentId = prefs.getInt(AppConstants.keyDepartmentId);

      if (userId == null || database == null || departmentId == null) {
        _errorMessage = 'User not authenticated or department not selected';
        _isLoading = false;
        notifyListeners();
        return;
      }

      _workOrders = await _odooService.getWorkOrders(
        database: database,
        userId: userId,
        password: password,
        productionId: productionId,
        departmentId: departmentId,
      );

      print('✅ Loaded ${_workOrders.length} work orders');
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error loading work orders: ${e.toString()}';
      print('🔴 Error: $_errorMessage');
      _isLoading = false;
      notifyListeners();
    }
  }

  // Refresh work orders
  Future<void> refreshWorkOrders(int productionId, String password) async {
    print('🔵 Refreshing work orders for production ID: $productionId');

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt(AppConstants.keyUserId);
      final database = prefs.getString(AppConstants.keyDatabase);
      final departmentId = prefs.getInt(AppConstants.keyDepartmentId);

      if (userId == null || database == null || departmentId == null) {
        _errorMessage = 'User not authenticated or department not selected';
        notifyListeners();
        return;
      }

      _workOrders = await _odooService.getWorkOrders(
        database: database,
        userId: userId,
        password: password,
        productionId: productionId,
        departmentId: departmentId,
      );

      _errorMessage = null;
      print('✅ Refreshed ${_workOrders.length} work orders');
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error refreshing work orders: ${e.toString()}';
      print('🔴 Error: $_errorMessage');
      notifyListeners();
    }
  }

  // Clear data
  void clear() {
    _workOrders = [];
    _errorMessage = null;
    notifyListeners();
  }
}
