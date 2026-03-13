import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../controllers/auth_controller.dart';
import '../controllers/manufacturing_controller.dart';
import '../utils/app_localizations.dart';
import '../utils/constants.dart';
import '../main.dart';
import 'login_screen.dart';
import 'department_selection_screen.dart';
import 'workorders_screen.dart';
import '../models/manufacturing_order_model.dart';

class ManufacturingOrdersScreen extends StatefulWidget {
  const ManufacturingOrdersScreen({Key? key}) : super(key: key);

  @override
  State<ManufacturingOrdersScreen> createState() =>
      _ManufacturingOrdersScreenState();
}

class _ManufacturingOrdersScreenState extends State<ManufacturingOrdersScreen> {
  late ManufacturingController _manufacturingController;
  String? _password;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _departmentName = '';
  String _stateFilter = 'all';

  @override
  void initState() {
    super.initState();
    _manufacturingController = ManufacturingController();
    _loadPassword();
    _loadDepartmentName();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  Future<void> _loadPassword() async {
    final prefs = await SharedPreferences.getInstance();
    _password = prefs.getString(AppConstants.keyPassword);
    if (_password != null) {
      _manufacturingController.loadManufacturingOrdersWithPassword(_password!);
    }
  }

  Future<void> _loadDepartmentName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _departmentName = prefs.getString(AppConstants.keyDepartmentName) ?? '';
    });
  }

  Future<void> _refreshData() async {
    if (_password != null) {
      await _manufacturingController.refreshOrders(
        _password!,
        stateFilter: _stateFilter,
      );
    }
  }

  Future<void> _applyStateFilter(String filter) async {
    setState(() {
      _stateFilter = filter;
    });
    if (_password != null) {
      await _manufacturingController.loadManufacturingOrdersWithPassword(
        _password!,
        stateFilter: filter,
      );
    }
  }

  void _handleChangeDepartment() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => const DepartmentSelectionScreen(),
      ),
    );
  }

  void _handleLogout() async {
    final localizations = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.logout,
                  size: 40,
                  color: Colors.orange[700],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                localizations.translate('logout_title'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                localizations.translate('logout_message'),
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[700],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey[400]!),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      localizations.translate('no'),
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    child: Text(
                      localizations.translate('yes'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final authController = Provider.of<AuthController>(context, listen: false);
      await authController.logout();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const LoginScreen(),
          ),
        );
      }
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr;
    }
  }

  Color _getStateColor(String? state) {
    switch (state) {
      case 'confirmed':
        return Colors.green;
      case 'progress':
        return Colors.orange;
      case 'done':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getStateLabel(String? state, AppLocalizations localizations) {
    if (state == null) return 'Unknown';
    return localizations.translate(state);
  }

  List<ManufacturingOrderModel> _filterOrders(List<ManufacturingOrderModel> orders) {
    if (_searchQuery.isEmpty) return orders;

    return orders.where((order) {
      final name = order.name.toLowerCase();
      final productName = order.productName.toLowerCase();
      final state = order.state?.toLowerCase() ?? '';
      return name.contains(_searchQuery) ||
          productName.contains(_searchQuery) ||
          state.contains(_searchQuery);
    }).toList();
  }

  Widget _buildFilterButton({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _stateFilter == value;
    return InkWell(
      onTap: () => _applyStateFilter(value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? Colors.white : Colors.grey[600],
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final currentLocale = Localizations.localeOf(context);

    return ChangeNotifierProvider.value(
      value: _manufacturingController,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                localizations.translate('manufacturing_orders'),
                style: const TextStyle(fontSize: 18),
              ),
              if (_departmentName.isNotEmpty)
                Text(
                  _departmentName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.normal,
                  ),
                ),
            ],
          ),
          backgroundColor: Colors.black87,
          foregroundColor: Colors.white,
          actions: [
            Consumer<ManufacturingController>(
              builder: (context, controller, child) {
                return IconButton(
                  icon: controller.isLoading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(Icons.refresh),
                  onPressed: controller.isLoading ? null : _refreshData,
                  tooltip: localizations.translate('refresh'),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.business),
              tooltip: localizations.translate('change_department'),
              onPressed: _handleChangeDepartment,
            ),
            PopupMenuButton<Locale>(
              icon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    currentLocale.languageCode.toUpperCase(),
                    style: const TextStyle(fontSize: 12),
                  ),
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
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _handleLogout,
            ),
          ],
        ),
        body: Consumer<ManufacturingController>(
          builder: (context, controller, child) {
            if (controller.isLoading && controller.orders.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(localizations.translate('loading')),
                  ],
                ),
              );
            }

            if (controller.errorMessage != null) {
              return Column(
                children: [
                  _buildSearchAndFilters(localizations, currentLocale),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 80, color: Colors.red[300]),
                            const SizedBox(height: 16),
                            Text(
                              controller.errorMessage!,
                              style: TextStyle(color: Colors.red[700], fontSize: 16),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            ElevatedButton.icon(
                              onPressed: _refreshData,
                              icon: const Icon(Icons.refresh),
                              label: Text(localizations.translate('refresh')),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black87,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }

            final filteredOrders = _filterOrders(controller.orders);

            return Column(
              children: [
                _buildSearchAndFilters(localizations, currentLocale),
                Expanded(
                  child: controller.orders.isEmpty
                      ? _buildEmptyState(localizations, 'no_manufacturing_orders', Icons.inbox_outlined)
                      : filteredOrders.isEmpty
                      ? _buildEmptyState(localizations, 'no_results', Icons.search_off)
                      : RefreshIndicator(
                    onRefresh: _refreshData,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredOrders.length,
                      itemBuilder: (context, index) {
                        final order = filteredOrders[index];
                        return _buildOrderCard(order, localizations, currentLocale);
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(AppLocalizations localizations, Locale currentLocale) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: localizations.translate('search_hint'),
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear, color: Colors.grey),
                onPressed: () => _searchController.clear(),
              )
                  : null,
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildFilterButton(
                  label: currentLocale.languageCode == 'ar' ? 'الكل' : 'Tous',
                  value: 'all',
                  icon: Icons.list,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildFilterButton(
                  label: currentLocale.languageCode == 'ar' ? 'عاجل' : 'Urgent',
                  value: 'urgent',
                  icon: Icons.priority_high,
                  color: Colors.red,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildFilterButton(
                  label: currentLocale.languageCode == 'ar' ? 'جاري' : 'En cours',
                  value: 'progress',
                  icon: Icons.refresh,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildFilterButton(
                  label: currentLocale.languageCode == 'ar' ? 'مؤكد' : 'Confirmé',
                  value: 'confirmed',
                  icon: Icons.check_circle,
                  color: Colors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AppLocalizations localizations, String messageKey, IconData icon) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView(
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height - 250,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: icon == Icons.inbox_outlined ? 100 : 80, color: Colors.grey[400]),
                  const SizedBox(height: 20),
                  Text(
                    localizations.translate(messageKey),
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(ManufacturingOrderModel order, AppLocalizations localizations, Locale currentLocale) {
    final isUrgent = order.isUrgent;

    return Card(
      elevation: isUrgent ? 4 : 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isUrgent ? Colors.red : Colors.transparent,
          width: isUrgent ? 2 : 0,
        ),
      ),
      color: isUrgent ? Colors.red[50] : Colors.white,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => WorkOrdersScreen(manufacturingOrder: order),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Priority + Name + Badges
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (isUrgent)
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.priority_high, color: Colors.white, size: 20),
                          ),
                        if (isUrgent) const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            order.name,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isUrgent ? Colors.red[900] : Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      if (order.hasWorkOrders)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: isUrgent ? Colors.red[100] : Colors.blue[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.work_outline,
                                size: 14,
                                color: isUrgent ? Colors.red[700] : Colors.blue[700],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${order.workOrdersCount}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isUrgent ? Colors.red[700] : Colors.blue[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (order.state != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _getStateColor(order.state).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _getStateColor(order.state)),
                          ),
                          child: Text(
                            _getStateLabel(order.state, localizations),
                            style: TextStyle(
                              color: _getStateColor(order.state),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Row 2: Product
              Row(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 18,
                    color: isUrgent ? Colors.red[700] : Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      order.productName,
                      style: TextStyle(
                        fontSize: 14,
                        color: isUrgent ? Colors.red[700] : Colors.grey[700],
                        fontWeight: isUrgent ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Row 3: Date
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 18,
                    color: isUrgent ? Colors.red[700] : Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatDate(order.datePlannedStart),
                    style: TextStyle(
                      fontSize: 14,
                      color: isUrgent ? Colors.red[700] : Colors.grey[700],
                      fontWeight: isUrgent ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              // ✅ NEW: Row 4: Source & Quantity (same line)
              const SizedBox(height: 8),
              Row(
                children: [
                  // Source part
                  if (order.origin != null && order.origin!.isNotEmpty) ...[
                    Icon(Icons.link, size: 18, color: isUrgent ? Colors.red[700] : Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      '${currentLocale.languageCode == 'ar' ? 'المصدر' : 'Source'}: ${order.origin}',
                      style: TextStyle(
                        fontSize: 14,
                        color: isUrgent ? Colors.red[700] : Colors.grey[700],
                        fontWeight: isUrgent ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],

                  // Spacer between Source and Quantity
                  if (order.origin != null && order.origin!.isNotEmpty && order.productQty != null)
                    const SizedBox(width: 16),

                  // Quantity part
                  if (order.productQty != null) ...[
                    Icon(Icons.production_quantity_limits, size: 18, color: isUrgent ? Colors.red[700] : Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      '${currentLocale.languageCode == 'ar' ? 'الكمية' : 'Quantité'}: ${order.productQty!.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: isUrgent ? Colors.red[700] : Colors.grey[700],
                        fontWeight: isUrgent ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _manufacturingController.dispose();
    super.dispose();
  }
}
