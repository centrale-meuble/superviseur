import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/manufacturing_order_model.dart';
import '../services/odoo_service.dart';
import '../utils/constants.dart';

class ManufacturingController extends ChangeNotifier {
  final OdooService _odooService = OdooService();
  List<ManufacturingOrderModel> _orders = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<ManufacturingOrderModel> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // ✅ Changed from priorityFilter to stateFilter
  Future<void> loadManufacturingOrdersWithPassword(
      String password, {
        String? stateFilter,
        int limit = 100, // ✅ Add limit parameter with default value
      }) async {
    print('🔵 Starting loadManufacturingOrdersWithPassword with filter: $stateFilter, limit: $limit');
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt(AppConstants.keyUserId);
      final database = prefs.getString(AppConstants.keyDatabase);

      if (userId == null || database == null) {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return;
      }

      _orders = await _odooService.getManufacturingOrders(
        database: database,
        userId: userId,
        password: password,
        stateFilter: stateFilter,
        limit: limit, // ✅ Pass limit parameter
      );

      // ✅ Filter: Remove MOs with less than 2 work orders
      _orders = _orders.where((order) => order.workOrdersCount >= 2).toList();

      print('✅ Loaded ${_orders.length} manufacturing orders (with 2+ work orders)');
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error loading manufacturing orders: ${e.toString()}';
      print('🔴 Error: $_errorMessage');
      _isLoading = false;
      notifyListeners();
    }
  }

  // ✅ Refresh with state filter
  Future<void> refreshOrders(
      String password, {
        String? stateFilter,
        int limit = 100, // ✅ Add limit parameter
      }) async {
    await loadManufacturingOrdersWithPassword(
      password,
      stateFilter: stateFilter,
      limit: limit, // ✅ Pass limit
    );
  }

  // Clear orders
  void clear() {
    _orders = [];
    _errorMessage = null;
    notifyListeners();
  }
}
