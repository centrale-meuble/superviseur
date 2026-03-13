import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'controllers/auth_controller.dart';
import 'controllers/manufacturing_controller.dart';
import 'utils/app_localizations.dart';
import 'utils/constants.dart';
import 'views/login_screen.dart';
import 'views/department_selection_screen.dart';
import 'views/manufacturing_orders_screen.dart';
import 'controllers/workorder_controller.dart';
import 'controllers/workorder_detail_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  static _MyAppState? of(BuildContext context) {
    return context.findAncestorStateOfType<_MyAppState>();
  }

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale _locale = const Locale('fr');
  bool _isChecking = true;
  bool _isLoggedIn = false;
  bool _hasDepartment = false;

  @override
  void initState() {
    super.initState();
    _loadSavedSettings();
  }

  Future<void> _loadSavedSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // Load saved language
    final savedLanguage = prefs.getString(AppConstants.keyLanguage);
    if (savedLanguage != null) {
      setState(() {
        _locale = Locale(savedLanguage);
      });
    }

    // Check if user should be auto-logged in
    final rememberMe = prefs.getBool(AppConstants.keyRememberMe) ?? false;
    final userId = prefs.getInt(AppConstants.keyUserId);
    final departmentId = prefs.getInt(AppConstants.keyDepartmentId);

    setState(() {
      _isLoggedIn = rememberMe && userId != null;
      _hasDepartment = departmentId != null;
      _isChecking = false;
    });

    print('🔵 Auto-login check:');
    print('   Remember Me: $rememberMe');
    print('   User ID: $userId');
    print('   Department ID: $departmentId');
    print('   Is Logged In: $_isLoggedIn');
    print('   Has Department: $_hasDepartment');
  }

  void changeLanguage(Locale locale) async {
    setState(() {
      _locale = locale;
    });

    // Save language preference
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.keyLanguage, locale.languageCode);
    print('✅ Language saved: ${locale.languageCode}');
  }

  Widget _getInitialScreen() {
    if (!_isLoggedIn) {
      print('➡️ Navigating to: LoginScreen');
      return const LoginScreen();
    } else if (!_hasDepartment) {
      print('➡️ Navigating to: DepartmentSelectionScreen');
      return const DepartmentSelectionScreen();
    } else {
      print('➡️ Navigating to: ManufacturingOrdersScreen');
      return const ManufacturingOrdersScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                Image.asset(
                  AppConstants.companyLogo,
                  height: 120,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 120,
                      width: 120,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.business,
                        size: 60,
                        color: Colors.grey,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 32),
                const CircularProgressIndicator(
                  color: Colors.black87,
                ),
                const SizedBox(height: 16),
                Text(
                  'Centrale Meuble',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Chargement...',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => ManufacturingController()),
        ChangeNotifierProvider(create: (_) => WorkOrderController()),
        ChangeNotifierProvider(create: (_) => WorkOrderDetailController()),
      ],
      child: MaterialApp(
        title: 'Centrale Meuble',
        debugShowCheckedModeBanner: false,
        locale: _locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('fr', ''),
          Locale('ar', ''),
        ],
        theme: ThemeData(
          primarySwatch: Colors.grey,
          fontFamily: 'Cairo',
          useMaterial3: true,
        ),
        home: Directionality(
          textDirection: _locale.languageCode == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: _getInitialScreen(),
        ),
      ),
    );
  }
}
