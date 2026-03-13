import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../controllers/workorder_controller.dart';
import '../models/manufacturing_order_model.dart';
import '../models/work_order_model.dart';
import '../utils/app_localizations.dart';
import '../utils/constants.dart';
import '../main.dart';
import 'workorder_detail_screen.dart';

class WorkOrdersScreen extends StatefulWidget {
  final ManufacturingOrderModel manufacturingOrder;

  const WorkOrdersScreen({
    Key? key,
    required this.manufacturingOrder,
  }) : super(key: key);

  @override
  State<WorkOrdersScreen> createState() => _WorkOrdersScreenState();
}

class _WorkOrdersScreenState extends State<WorkOrdersScreen> {
  late WorkOrderController _workOrderController;
  String? _password;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _workOrderController = WorkOrderController();
    _loadPassword();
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
      _workOrderController.loadWorkOrders(widget.manufacturingOrder.id, _password!);
    }
  }

  Future<void> _refreshData() async {
    if (_password != null) {
      await _workOrderController.refreshWorkOrders(
        widget.manufacturingOrder.id,
        _password!,
      );
    }
  }

  List<WorkOrderModel> _filterWorkOrders(List<WorkOrderModel> workOrders) {
    if (_searchQuery.isEmpty) {
      return workOrders;
    }

    return workOrders.where((workOrder) {
      final operationName = workOrder.operationName.toLowerCase();
      final state = workOrder.state.toLowerCase();
      final sequence = workOrder.sequence.toString();

      return operationName.contains(_searchQuery) ||
          state.contains(_searchQuery) ||
          sequence.contains(_searchQuery);
    }).toList();
  }

  Color _getStateColor(String state) {
    switch (state) {
      case 'pending':
      case 'waiting':
        return Colors.grey;
      case 'ready':
        return Colors.orange;
      case 'progress':
        return Colors.blue;
      case 'done':
        return Colors.green;
      case 'cancel':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStateLabel(String state, AppLocalizations localizations) {
    return localizations.translate(state);
  }

  IconData _getStateIcon(String state) {
    switch (state) {
      case 'pending':
      case 'waiting':
        return Icons.schedule;
      case 'ready':
        return Icons.play_circle_outline;
      case 'progress':
        return Icons.sync;
      case 'done':
        return Icons.check_circle;
      case 'cancel':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final currentLocale = Localizations.localeOf(context);

    return ChangeNotifierProvider.value(
      value: _workOrderController,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.manufacturingOrder.name),
          backgroundColor: Colors.black87,
          foregroundColor: Colors.white,
          actions: [
            Consumer<WorkOrderController>(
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
          ],
        ),
        body: Column(
          children: [
            // Header with Manufacturing Order info
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border(
                  bottom: BorderSide(color: Colors.grey[300]!),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 20,
                    color: Colors.black87,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.manufacturingOrder.productName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Search Bar
            Container(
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
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: localizations.translate('search_work_order'),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey),
                    onPressed: () {
                      _searchController.clear();
                    },
                  )
                      : null,
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),

            // Work Orders List
            Expanded(
              child: Consumer<WorkOrderController>(
                builder: (context, controller, child) {
                  if (controller.isLoading && controller.workOrders.isEmpty) {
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
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 80,
                              color: Colors.red[300],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              controller.errorMessage!,
                              style: TextStyle(
                                color: Colors.red[700],
                                fontSize: 16,
                              ),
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
                    );
                  }

                  if (controller.workOrders.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: _refreshData,
                      child: ListView(
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height - 200,
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.work_outline,
                                    size: 100,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    localizations.translate('no_work_orders'),
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final filteredWorkOrders = _filterWorkOrders(controller.workOrders);

                  if (filteredWorkOrders.isEmpty) {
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
                                  Icon(
                                    Icons.search_off,
                                    size: 80,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    localizations.translate('no_results'),
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _refreshData,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredWorkOrders.length,
                      itemBuilder: (context, index) {
                        final workOrder = filteredWorkOrders[index];
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: _getStateColor(workOrder.state).withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => WorkOrderDetailScreen(
                                    workOrderId: workOrder.id,
                                    workOrderName: workOrder.operationName,
                                  ),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  // Sequence Badge
                                  Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: Colors.black87,
                                      borderRadius: BorderRadius.circular(25),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${workOrder.sequence}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),

                                  // Operation Name
                                  Expanded(
                                    child: Text(
                                      workOrder.operationName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),

                                  // State Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _getStateColor(workOrder.state).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _getStateColor(workOrder.state),
                                        width: 2,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _getStateIcon(workOrder.state),
                                          size: 16,
                                          color: _getStateColor(workOrder.state),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          _getStateLabel(workOrder.state, localizations),
                                          style: TextStyle(
                                            color: _getStateColor(workOrder.state),
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Arrow indicator
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    size: 16,
                                    color: Colors.grey[400],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _workOrderController.dispose();
    super.dispose();
  }
}
