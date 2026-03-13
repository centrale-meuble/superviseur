import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../controllers/workorder_detail_controller.dart';
import '../utils/app_localizations.dart';
import '../utils/constants.dart';
import '../main.dart';
import 'worksheet_page.dart';


class WorkOrderDetailScreen extends StatefulWidget {
  final int workOrderId;
  final String workOrderName;

  const WorkOrderDetailScreen({
    Key? key,
    required this.workOrderId,
    required this.workOrderName,
  }) : super(key: key);

  @override
  State<WorkOrderDetailScreen> createState() => _WorkOrderDetailScreenState();
}

class _WorkOrderDetailScreenState extends State<WorkOrderDetailScreen> {
  late WorkOrderDetailController _controller;
  String? _password;
  String? _database;
  int? _userId;
  String? _baseUrl;

  @override
  void initState() {
    super.initState();
    _controller = WorkOrderDetailController();
    _loadPassword();
  }

  Future<void> loadPassword() async {
    final prefs = await SharedPreferences.getInstance();

    setState(() {
      _password = prefs.getString(AppConstants.keyPassword);
      _database = prefs.getString(AppConstants.keyDatabase);
      _userId = prefs.getInt(AppConstants.keyUserId);
      _baseUrl = AppConstants.baseUrl;
    });

    // Debug logs
    print('📦 Session Data Loaded:');
    print('   Database: $_database');
    print('   User ID: $_userId');

    if (_password != null) {
      _controller.loadWorkOrderDetails(widget.workOrderId, _password!);
    }
  }


  Future<void> _showTerminateConfirmation(AppLocalizations localizations) async {
    final TextEditingController confirmController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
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
                      Icons.warning_rounded,
                      size: 40,
                      color: Colors.orange[700],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    localizations.translate('confirm_termination'),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    localizations.translate('confirm_termination_message'),
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[700],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: confirmController,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      hintText: localizations.translate('type_ok_to_confirm'),
                      hintStyle: TextStyle(
                        color: Colors.grey[400],
                        fontWeight: FontWeight.normal,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.orange[700]!, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {});
                    },
                  ),
                ],
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(context).pop(false);
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.grey[400]!),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          localizations.translate('cancel'),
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
                        onPressed: confirmController.text.toLowerCase() == 'ok'
                            ? () {
                          Navigator.of(context).pop(true);
                        }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange[700],
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey[300],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                        ),
                        child: Text(
                          localizations.translate('confirm'),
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
      },
    );

    if (confirmed == true) {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(localizations.translate('terminating')),
                ],
              ),
            ),
          ),
        ),
      );

      final success = await _controller.finishWorkOrder(
        widget.workOrderId,
        _password!,
      );

      if (mounted) {
        // Close loading
        Navigator.of(context).pop();

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      localizations.translate('operation_terminated'),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _controller.errorMessage ?? localizations.translate('error_message'),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  Future<void> _loadPassword() async {
    final prefs = await SharedPreferences.getInstance();
    _password = prefs.getString(AppConstants.keyPassword);
    if (_password != null) {
      _controller.loadWorkOrderDetails(widget.workOrderId, _password!);
    }
  }

  Future<void> _refreshData() async {
    if (_password != null) {
      await _controller.refresh(widget.workOrderId, _password!);
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr;
    }
  }

  String _formatDuration(double minutes) {
    if (minutes < 60) {
      return '${minutes.toStringAsFixed(0)} min';
    } else {
      final hours = minutes / 60;
      return '${hours.toStringAsFixed(1)} h';
    }
  }

  Future<void> _handleSave(AppLocalizations localizations) async {
    if (_password == null) return;

    final success = await _controller.saveChanges(
      widget.workOrderId,
      _password!,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _controller.successMessage ?? localizations.translate('success_message'),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _controller.errorMessage ?? localizations.translate('error_message'),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final currentLocale = Localizations.localeOf(context);

    return ChangeNotifierProvider.value(
      value: _controller,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.workOrderName),
          backgroundColor: Colors.black87,
          foregroundColor: Colors.white,
          actions: [
            Consumer<WorkOrderDetailController>(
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

        // Fixed Button at Bottom
        bottomNavigationBar: Consumer<WorkOrderDetailController>(
          builder: (context, controller, child) {
            if (controller.workOrderDetail == null) {
              return const SizedBox.shrink();
            }

            final workOrder = controller.workOrderDetail!;
            final isDone = workOrder.state == 'done';

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    spreadRadius: 1,
                    blurRadius: 5,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Save Button (أول واحد)
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: controller.isSaving ? null : () => _handleSave(localizations),
                        icon: controller.isSaving
                            ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                            : const Icon(Icons.save, size: 24),
                        label: Text(
                          controller.isSaving
                              ? localizations.translate('saving')
                              : localizations.translate('save'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.lightGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 4,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Terminate Button (تحت – فقط إذا مش done)
                    if (!isDone)
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          onPressed: controller.isSaving
                              ? null
                              : () => _showTerminateConfirmation(localizations),
                          icon: controller.isSaving
                              ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                              : const Icon(Icons.check_circle, size: 24),
                          label: Text(
                            controller.isSaving
                                ? localizations.translate('terminating')
                                : localizations.translate('terminate_operation'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blueAccent[700],
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 4,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),



        body: Consumer<WorkOrderDetailController>(
          builder: (context, controller, child) {
            if (controller.isLoading && controller.workOrderDetail == null) {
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

            if (controller.errorMessage != null && controller.workOrderDetail == null) {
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

            if (controller.workOrderDetail == null) {
              return Center(
                child: Text(localizations.translate('no_data')),
              );
            }

            final workOrder = controller.workOrderDetail!;

            return RefreshIndicator(
              onRefresh: _refreshData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Operation Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.settings, color: Colors.blue[700]),
                                const SizedBox(width: 8),
                                Text(
                                  localizations.translate('operation'),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            _buildInfoRow(
                              localizations.translate('name'),
                              workOrder.operationName,
                            ),
                            _buildInfoRow(
                              localizations.translate('product'),
                              _cleanProductName(workOrder.productName),
                            ),
                            _buildInfoRow(
                              localizations.translate('production'),
                              workOrder.productionName,
                            ),

                            const SizedBox(height: 16),

                            // ✅ NEW: Instructions Button under Operation Card
                            // ✅ Instructions Button under Operation Card
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: Consumer<WorkOrderDetailController>(
                                builder: (context, controller, child) {
                                  return ElevatedButton.icon(
                                    onPressed: () async {
                                      // Get session data from SharedPreferences directly
                                      final prefs = await SharedPreferences.getInstance();
                                      final database = prefs.getString(AppConstants.keyDatabase);
                                      final userId = prefs.getInt(AppConstants.keyUserId);
                                      final password = prefs.getString(AppConstants.keyPassword);

                                      // Validate session data
                                      if (database == null || userId == null || password == null) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Row(
                                              children: [
                                                const Icon(Icons.error, color: Colors.white),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Text(
                                                    localizations.translate('session_expired'),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            backgroundColor: Colors.red,
                                            duration: const Duration(seconds: 3),
                                          ),
                                        );
                                        return;
                                      }

                                      // Navigate to WorksheetPage
                                      if (!mounted) return;
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => WorksheetPage(
                                            workOrderId: widget.workOrderId,
                                            url: AppConstants.baseUrl,
                                            dbName: database,
                                            uid: userId,
                                            password: password,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.description, size: 22),
                                    label: Text(
                                      localizations.translate('view_instructions'),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.orange[700],
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),

                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Employee Dropdown
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.person, color: Colors.green[700]),
                                const SizedBox(width: 8),
                                Text(
                                  localizations.translate('employee'),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonFormField<int>(
                                value: controller.selectedEmployeeId,
                                decoration: const InputDecoration(
                                  prefixIcon: Icon(Icons.person_outline),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                ),
                                hint: Text(localizations.translate('select_employee')),
                                isExpanded: true,
                                items: controller.employees.map((employee) {
                                  final isAvailable = controller.employeeAvailability[employee['id']] ?? true;
                                  return DropdownMenuItem<int>(
                                    value: employee['id'],
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            employee['name'],
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isAvailable
                                                ? Colors.green[100]
                                                : Colors.red[100],
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            isAvailable
                                                ? localizations.translate('available')
                                                : localizations.translate('busy'),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: isAvailable
                                                  ? Colors.green[700]
                                                  : Colors.red[700],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  controller.setSelectedEmployee(value);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Workcenter Dropdown
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.business, color: Colors.orange[700]),
                                const SizedBox(width: 8),
                                Text(
                                  localizations.translate('workcenter'),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonFormField<int>(
                                value: controller.selectedWorkcenterId,
                                decoration: const InputDecoration(
                                  prefixIcon: Icon(Icons.business_outlined),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                ),
                                hint: Text(localizations.translate('select_workcenter')),
                                isExpanded: true,
                                items: controller.workcenters
                                    .map((workcenter) => DropdownMenuItem<int>(
                                  value: workcenter['id'],
                                  child: Text(workcenter['name']),
                                ))
                                    .toList(),
                                onChanged: (value) {
                                  controller.setSelectedWorkcenter(value);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Duration Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.timer, color: Colors.purple[700]),
                                const SizedBox(width: 8),
                                Text(
                                  localizations.translate('duration'),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildDurationBox(
                                  localizations.translate('expected'),
                                  _formatDuration(workOrder.durationExpected),
                                  Colors.blue,
                                ),
                                _buildDurationBox(
                                  localizations.translate('actual'),
                                  _formatDuration(workOrder.duration),
                                  workOrder.duration > workOrder.durationExpected
                                      ? Colors.red
                                      : Colors.green,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Progress Bar
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${localizations.translate('progress')}: ${workOrder.progress.toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                LinearProgressIndicator(
                                  value: workOrder.progress / 100,
                                  minHeight: 10,
                                  backgroundColor: Colors.grey[300],
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    workOrder.progress >= 100
                                        ? Colors.green
                                        : Colors.blue,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Dates Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.calendar_today, color: Colors.teal[700]),
                                const SizedBox(width: 8),
                                Text(
                                  localizations.translate('dates'),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            _buildInfoRow(
                              localizations.translate('planned_start'),
                              _formatDate(workOrder.datePlannedStart),
                              icon: Icons.event,
                            ),
                            _buildInfoRow(
                              localizations.translate('planned_end'),
                              _formatDate(workOrder.datePlannedFinished),
                              icon: Icons.event_available,
                            ),
                            _buildInfoRow(
                              localizations.translate('actual_start'),
                              _formatDate(workOrder.dateStart),
                              icon: Icons.play_arrow,
                              color: Colors.green,
                            ),
                            _buildInfoRow(
                              localizations.translate('actual_end'),
                              _formatDate(workOrder.dateFinished),
                              icon: Icons.stop,
                              color: Colors.red,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Next Work Order
                    if (workOrder.hasNextWorkOrder)
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(Icons.arrow_forward, color: Colors.indigo[700]),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      localizations.translate('next_work_order'),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      workOrder.nextWorkOrderName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Extra space for bottom button
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {IconData? icon, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: color ?? Colors.grey[600]),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color ?? Colors.black87,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationBox(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color, width: 2),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
  String _cleanProductName(String productName) {
    String cleaned = productName.replaceAll(RegExp(r'\[.*?\]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ');
    cleaned = cleaned.trim();
    return cleaned.isEmpty ? productName : cleaned;
  }



  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
