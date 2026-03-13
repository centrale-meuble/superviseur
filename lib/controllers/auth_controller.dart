import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/odoo_service.dart';
import '../utils/constants.dart';

class AuthController extends ChangeNotifier {
  final OdooService _odooService = OdooService();

  List<String> _databases = [];
  bool _isLoading = false;
  String? _errorMessage;
  String? _selectedDatabase;
  bool _rememberMe = false;

  List<String> get databases => _databases;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get selectedDatabase => _selectedDatabase;
  bool get rememberMe => _rememberMe;

  // Load saved credentials
  Future<Map<String, String?>> loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(AppConstants.keyRememberMe) ?? false;

    if (rememberMe) {
      return {
        'username': prefs.getString(AppConstants.keySavedUsername),
        'password': prefs.getString(AppConstants.keySavedPassword),
        'database': prefs.getString(AppConstants.keySavedDatabase),
      };
    }
    return {};
  }

  // Set remember me
  void setRememberMe(bool value) {
    _rememberMe = value;
    notifyListeners();
  }

  // Load databases
  Future<void> loadDatabases() async {
    print('🔵 Starting loadDatabases...');
    _isLoading = true;
    _errorMessage = null;
    _databases = [];
    notifyListeners();

    try {
      _databases = await _odooService.getDatabases();
      print('✅ Loaded ${_databases.length} databases');

      if (_databases.isNotEmpty) {
        // Try to load saved database
        final prefs = await SharedPreferences.getInstance();
        final savedDb = prefs.getString(AppConstants.keySavedDatabase);

        if (savedDb != null && _databases.contains(savedDb)) {
          _selectedDatabase = savedDb;
          print('✅ Restored saved database: $_selectedDatabase');
        } else {
          _selectedDatabase = _databases.first;
          print('✅ Selected first database: $_selectedDatabase');
        }
      } else {
        _errorMessage = 'No databases found';
        print('⚠️ No databases available');
      }
    } catch (e) {
      _errorMessage = 'Error: ${e.toString()}';
      print('🔴 Error loading databases: $_errorMessage');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Set selected database
  void setSelectedDatabase(String? database) {
    print('🔵 Selected database: $database');
    _selectedDatabase = database;
    notifyListeners();
  }

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt(AppConstants.keyUserId);
    final rememberMe = prefs.getBool(AppConstants.keyRememberMe) ?? false;
    return userId != null && rememberMe;
  }

  // Auto login
  Future<bool> autoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(AppConstants.keyRememberMe) ?? false;

    if (!rememberMe) return false;

    final username = prefs.getString(AppConstants.keySavedUsername);
    final password = prefs.getString(AppConstants.keySavedPassword);
    final database = prefs.getString(AppConstants.keySavedDatabase);

    if (username != null && password != null && database != null) {
      print('🔵 Auto-login attempt for user: $username');
      return await login(
        username: username,
        password: password,
        database: database,
        rememberMe: true,
      );
    }
    return false;
  }

  // Login
  Future<bool> login({
    required String username,
    required String password,
    String? database,
    bool rememberMe = false,
  }) async {
    final dbToUse = database ?? _selectedDatabase;

    if (dbToUse == null) {
      _errorMessage = 'Please select a database';
      notifyListeners();
      return false;
    }

    print('🔵 Starting login for user: $username');
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final userId = await _odooService.authenticate(
        database: dbToUse,
        username: username,
        password: password,
      );

      if (userId != null) {
        final prefs = await SharedPreferences.getInstance();

        // Save session data
        await prefs.setInt(AppConstants.keyUserId, userId);
        await prefs.setString(AppConstants.keyUsername, username);
        await prefs.setString(AppConstants.keyDatabase, dbToUse);
        await prefs.setString(AppConstants.keyPassword, password);

        // Save remember me preference
        await prefs.setBool(AppConstants.keyRememberMe, rememberMe);

        if (rememberMe) {
          // Save credentials for auto-login
          await prefs.setString(AppConstants.keySavedUsername, username);
          await prefs.setString(AppConstants.keySavedPassword, password);
          await prefs.setString(AppConstants.keySavedDatabase, dbToUse);
          print('✅ Credentials saved for auto-login');
        } else {
          // Clear saved credentials
          await prefs.remove(AppConstants.keySavedUsername);
          await prefs.remove(AppConstants.keySavedPassword);
          await prefs.remove(AppConstants.keySavedDatabase);
          print('✅ Credentials cleared');
        }

        print('✅ Login successful');
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Invalid username or password';
        print('🔴 Login failed - Invalid credentials');
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Error: ${e.toString()}';
      print('🔴 Login error: $_errorMessage');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Logout
  Future<void> logout() async {
    print('🔵 Logging out...');
    final prefs = await SharedPreferences.getInstance();

    // Keep language and remember me preference
    final language = prefs.getString(AppConstants.keyLanguage);
    final rememberMe = prefs.getBool(AppConstants.keyRememberMe) ?? false;
    final savedUsername = prefs.getString(AppConstants.keySavedUsername);
    final savedPassword = prefs.getString(AppConstants.keySavedPassword);
    final savedDatabase = prefs.getString(AppConstants.keySavedDatabase);

    // Clear all
    await prefs.clear();

    // Restore language
    if (language != null) {
      await prefs.setString(AppConstants.keyLanguage, language);
    }

    // Restore saved credentials if remember me was enabled
    if (rememberMe) {
      await prefs.setBool(AppConstants.keyRememberMe, rememberMe);
      if (savedUsername != null) {
        await prefs.setString(AppConstants.keySavedUsername, savedUsername);
      }
      if (savedPassword != null) {
        await prefs.setString(AppConstants.keySavedPassword, savedPassword);
      }
      if (savedDatabase != null) {
        await prefs.setString(AppConstants.keySavedDatabase, savedDatabase);
      }
    }

    notifyListeners();
  }
}
