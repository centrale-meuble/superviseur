import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/auth_controller.dart';
import '../utils/app_localizations.dart';
import '../utils/constants.dart';
import '../main.dart';
import 'department_selection_screen.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeScreen();
    });
  }

  Future<void> _initializeScreen() async {
    final authController = Provider.of<AuthController>(context, listen: false);

    // Load databases
    await authController.loadDatabases();

    // Load saved credentials
    final savedCredentials = await authController.loadSavedCredentials();
    if (savedCredentials.isNotEmpty) {
      setState(() {
        _usernameController.text = savedCredentials['username'] ?? '';
        _passwordController.text = savedCredentials['password'] ?? '';
        _rememberMe = true;
      });
      authController.setRememberMe(true);
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final localizations = AppLocalizations.of(context);
    final authController = Provider.of<AuthController>(context, listen: false);

    // Get selected database
    final selectedDatabase = authController.selectedDatabase;
    if (selectedDatabase == null || selectedDatabase.isEmpty) {
      setState(() {
        _errorMessage = localizations.translate('select_database');
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final success = await authController.login(
        username: _usernameController.text.trim(),
        password: _passwordController.text.trim(),
        database: selectedDatabase,
        rememberMe: _rememberMe,
      );

      if (!mounted) return;

      if (success) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const DepartmentSelectionScreen(),
          ),
        );
      } else {
        setState(() {
          _errorMessage = authController.errorMessage ??
              localizations.translate('login_failed');
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final authController = Provider.of<AuthController>(context);
    final currentLocale = Localizations.localeOf(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey[300]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: PopupMenuButton<Locale>(
                icon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.language, size: 20, color: Colors.black87),
                    const SizedBox(width: 4),
                    Text(
                      currentLocale.languageCode.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
                onSelected: (locale) {
                  MyApp.of(context)?.changeLanguage(locale);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: Locale('fr', ''),
                    child: Row(
                      children: [
                        Icon(Icons.language),
                        SizedBox(width: 8),
                        Text('Français'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: Locale('ar', ''),
                    child: Row(
                      children: [
                        Icon(Icons.language),
                        SizedBox(width: 8),
                        Text('العربية'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ✅ المحتوى القابل للتمرير
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Form(
                    key: _formKey,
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
                              child: const Icon(Icons.business, size: 60, color: Colors.grey),
                            );
                          },
                        ),
                        const SizedBox(height: 32),

                        // Title
                        Text(
                          localizations.translate('connection'),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Système de Gestion de Fabrication',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 40),

                        // Error Message
                        if (_errorMessage != null || authController.errorMessage != null)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red[300]!),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.error_outline, color: Colors.red[700], size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMessage ?? authController.errorMessage ?? '',
                                    style: TextStyle(
                                      color: Colors.red[700],
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Database Dropdown
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonFormField<String>(
                            value: authController.databases.contains(authController.selectedDatabase)
                                ? authController.selectedDatabase
                                : null,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.storage),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              suffixIcon: authController.isLoading
                                  ? const Padding(
                                padding: EdgeInsets.all(12.0),
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                                  : IconButton(
                                icon: const Icon(Icons.refresh),
                                onPressed: () {
                                  authController.loadDatabases();
                                },
                                tooltip: localizations.translate('refresh'),
                              ),
                            ),
                            hint: Text(localizations.translate('select_database')),
                            isExpanded: true,
                            items: authController.databases.isEmpty
                                ? null
                                : authController.databases
                                .map((db) => DropdownMenuItem(
                              value: db,
                              child: Text(db),
                            ))
                                .toList(),
                            onChanged: authController.isLoading
                                ? null
                                : authController.setSelectedDatabase,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return localizations.translate('select_database');
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Username Field
                        TextFormField(
                          controller: _usernameController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.person),
                            hintText: localizations.translate('username'),
                            filled: true,
                            fillColor: Colors.grey[100],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return localizations.translate('username');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Password Field
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.lock),
                            hintText: localizations.translate('password'),
                            filled: true,
                            fillColor: Colors.grey[100],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                color: Colors.grey[600],
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return localizations.translate('password');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Remember Me Checkbox
                        Row(
                          children: [
                            Checkbox(
                              value: _rememberMe,
                              onChanged: (value) {
                                setState(() {
                                  _rememberMe = value ?? false;
                                });
                              },
                              activeColor: Colors.black87,
                            ),
                            Text(
                              currentLocale.languageCode == 'ar'
                                  ? 'تذكرني'
                                  : 'Se souvenir de moi',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Login Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: (_isLoading || authController.isLoading) ? null : _handleLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black87,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey[400],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: (_isLoading || authController.isLoading)
                                ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                                : Text(
                              localizations.translate('login'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ✅ NEW: App Version في الأسفل تماماً
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                AppConstants.appVersionFull,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
