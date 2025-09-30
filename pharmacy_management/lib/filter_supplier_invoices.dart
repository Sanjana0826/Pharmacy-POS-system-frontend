import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'home_screen.dart';
import 'add_supplier_screen.dart';
import 'invoices_screen.dart';
import 'total_due_screen.dart';
import 'bottom_nav_bar.dart';
import 'single_invoice_view_page.dart';

class FilterSupplierInvoices extends StatefulWidget {
  final String supplierId;

  const FilterSupplierInvoices({required this.supplierId});

  @override
  _FilterSupplierInvoicesState createState() => _FilterSupplierInvoicesState();
}

class _FilterSupplierInvoicesState extends State<FilterSupplierInvoices> {
  List<Map<String, dynamic>> _invoices = [];
  List<Map<String, dynamic>> _filteredInvoices = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _supplierName;

  // Filter states
  String? _selectedDateRange;
  double? _minAmount;
  double? _maxAmount;
  DateTime? _selectedDate;
  String? _selectedStatus;

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  @override
  void initState() {
    super.initState();
    _fetchSupplierDetails();
    _fetchInvoices();
  }

  Future<void> _fetchSupplierDetails() async {
    http.Response? response;
    try {
      response = await http.get(
        Uri.parse('$_apiBaseUrl/distributors/${widget.supplierId}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _supplierName = data['name'].toString();
        });
      } else {
        debugPrint('Error response (supplier): ${response.body}');
        final responseData = jsonDecode(response.body);
        throw Exception('Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch supplier details'}');
      }
    } catch (e) {
      debugPrint('Error fetching supplier details: $e');
      setState(() {
        _errorMessage = 'Failed to fetch supplier details. Please try again.';
      });
    }
  }

  Future<void> _fetchInvoices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    http.Response? response;
    try {
      response = await http.get(
        Uri.parse('$_apiBaseUrl/invoices/distributor/${widget.supplierId}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _invoices = data.map((item) => {
                '_id': item['_id'].toString(),
                'distributorName': item['distributor']['name'].toString(),
                'amount': item['amount'].toDouble(),
                'toPayAmount': item['toPayAmount'].toDouble(),
                'status': item['status'].toString(),
                'invoiceImage': item['invoiceImage']?['url']?.toString() ?? null,
                'createdAt': DateTime.parse(item['createdAt']),
              }).toList();
          _filteredInvoices = _invoices;
          _isLoading = false;
        });
      } else {
        debugPrint('Error response (invoices): ${response.body}');
        final responseData = jsonDecode(response.body);
        throw Exception('Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch invoices'}');
      }
    } on FormatException catch (e) {
      debugPrint('FormatException (invoices): $e, Response: ${response?.body ?? 'No response'}');
      setState(() {
        _errorMessage = 'Invalid response from server. Please try again.';
        _isLoading = false;
      });
    } on TimeoutException catch (e) {
      debugPrint('TimeoutException (invoices): $e');
      setState(() {
        _errorMessage = 'Request timed out. Please check your server and try again.';
        _isLoading = false;
      });
    } on SocketException catch (e) {
      debugPrint('SocketException (invoices): $e');
      setState(() {
        _errorMessage = 'Network error: Unable to reach server. Check your connection.';
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Unexpected error (invoices): $e');
      setState(() {
        _errorMessage = 'Unexpected error: $e. Please try again.';
        _isLoading = false;
      });
    }
  }

  void _onNavItemTapped(int index) {
    if (index == 0) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => HomeScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: Duration(milliseconds: 500),
        ),
      );
    } else if (index == 1) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => AddSupplierScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: Duration(milliseconds: 500),
        ),
      );
    } else if (index == 2) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => InvoicesScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: Duration(milliseconds: 500),
        ),
      );
    } else if (index == 3) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => TotalDueScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: Duration(milliseconds: 500),
        ),
      );
    }
  }

  void _showFilterModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _FilterModal(
        selectedDateRange: _selectedDateRange,
        minAmount: _minAmount,
        maxAmount: _maxAmount,
        selectedDate: _selectedDate,
        selectedStatus: _selectedStatus,
        onApplyFilters: (dateRange, minAmount, maxAmount, date, status) {
          setState(() {
            _selectedDateRange = dateRange;
            _minAmount = minAmount;
            _maxAmount = maxAmount;
            _selectedDate = date;
            _selectedStatus = status;
            _applyFilters();
          });
        },
        onClearFilters: () {
          setState(() {
            _selectedDateRange = null;
            _minAmount = null;
            _maxAmount = null;
            _selectedDate = null;
            _selectedStatus = null;
            _filteredInvoices = _invoices;
          });
        },
      ),
    );
  }

  void _applyFilters() {
    setState(() {
      _filteredInvoices = _invoices.where((invoice) {
        bool passes = true;

        // Date Range Filter
        if (_selectedDateRange != null && _selectedDateRange != 'All') {
          final now = DateTime.now();
          DateTime? startDate;
          switch (_selectedDateRange) {
            case 'Last Week':
              startDate = now.subtract(Duration(days: 7));
              break;
            case 'Last Month':
              startDate = now.subtract(Duration(days: 30));
              break;
            case 'Last 3 Months':
              startDate = now.subtract(Duration(days: 90));
              break;
            case 'Last 6 Months':
              startDate = now.subtract(Duration(days: 180));
              break;
            case 'Last Year':
              startDate = now.subtract(Duration(days: 365));
              break;
            case 'Last 2 Years':
              startDate = now.subtract(Duration(days: 730));
              break;
          }
          if (startDate != null) {
            final invoiceDate = invoice['createdAt'] as DateTime;
            passes = passes && invoiceDate.isAfter(startDate);
          }
        }

        // Amount Filter
        if (_minAmount != null) {
          passes = passes && invoice['amount'] >= _minAmount!;
        }
        if (_maxAmount != null) {
          passes = passes && invoice['amount'] <= _maxAmount!;
        }

        // Exact Date Filter
        if (_selectedDate != null) {
          final invoiceDate = invoice['createdAt'] as DateTime;
          passes = passes &&
              invoiceDate.year == _selectedDate!.year &&
              invoiceDate.month == _selectedDate!.month &&
              invoiceDate.day == _selectedDate!.day;
        }

        // Status Filter
        if (_selectedStatus != null) {
          passes = passes && invoice['status'] == _selectedStatus;
        }

        return passes;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 80.0,
            floating: true,
            pinned: false,
            backgroundColor: Theme.of(context).primaryColor,
            actions: [
              IconButton(
                icon: Icon(Icons.filter_list, color: Colors.white),
                onPressed: _showFilterModal,
              ).animate().scale(duration: 600.ms, delay: 1000.ms),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                _supplierName != null ? 'Search Invoices - $_supplierName' : 'Search Invoices',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ).animate().fadeIn(duration: 600.ms),
            ),
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: _isLoading
                    ? Center(
                        child: CircularProgressIndicator(
                          color: Theme.of(context).primaryColor,
                        ),
                      )
                    : _errorMessage != null
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _errorMessage!,
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.red,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 8),
                                ElevatedButton(
                                  onPressed: _fetchInvoices,
                                  style: ElevatedButton.styleFrom(
                                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  ),
                                  child: Text(
                                    'Retry',
                                    style: GoogleFonts.poppins(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : _filteredInvoices.isEmpty
                            ? Center(
                                child: Text(
                                  'No invoices found',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                itemCount: _filteredInvoices.length,
                                itemBuilder: (context, index) {
                                  final invoice = _filteredInvoices[index];
                                  return Card(
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    margin: EdgeInsets.symmetric(vertical: 4),
                                    child: ListTile(
                                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      title: Text(
                                        invoice['distributorName'],
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(height: 2),
                                          Text(
                                            'Total: LKR ${invoice['amount'].toStringAsFixed(2)}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          Text(
                                            'To Pay: LKR ${invoice['toPayAmount'].toStringAsFixed(2)}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          Text(
                                            'Status: ${invoice['status']}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: invoice['status'] == 'done' ? Colors.green : Colors.red,
                                            ),
                                          ),
                                          if (invoice['invoiceImage'] != null)
                                            Text(
                                              'Image: Available',
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                        ],
                                      ),
                                      trailing: Icon(
                                        Icons.arrow_forward_ios,
                                        color: Theme.of(context).primaryColor,
                                        size: 14,
                                      ),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          PageRouteBuilder(
                                            pageBuilder: (context, animation, secondaryAnimation) => SingleInvoiceViewPage(
                                              invoiceId: invoice['_id'],
                                            ),
                                            transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                              return FadeTransition(opacity: animation, child: child);
                                            },
                                            transitionDuration: Duration(milliseconds: 500),
                                          ),
                                        );
                                      },
                                    ),
                                  ).animate().fadeIn(duration: 600.ms, delay: (100 * index + 300).ms);
                                },
                              ),
              ),
            ]),
          ),
        ],
      ),
      bottomNavigationBar: PharmacyBottomNavBar(
        selectedIndex: 2, // Highlight Invoices tab
        onItemTapped: _onNavItemTapped,
      ),
    );
  }
}

class _FilterModal extends StatefulWidget {
  final String? selectedDateRange;
  final double? minAmount;
  final double? maxAmount;
  final DateTime? selectedDate;
  final String? selectedStatus;
  final Function(String?, double?, double?, DateTime?, String?) onApplyFilters;
  final VoidCallback onClearFilters;

  const _FilterModal({
    this.selectedDateRange,
    this.minAmount,
    this.maxAmount,
    this.selectedDate,
    this.selectedStatus,
    required this.onApplyFilters,
    required this.onClearFilters,
  });

  @override
  __FilterModalState createState() => __FilterModalState();
}

class __FilterModalState extends State<_FilterModal> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedDateRange;
  TextEditingController _minAmountController = TextEditingController();
  TextEditingController _maxAmountController = TextEditingController();
  DateTime? _selectedDate;
  List<bool> _statusSelections = [false, false]; // [To Pay, Done]

  @override
  void initState() {
    super.initState();
    _selectedDateRange = widget.selectedDateRange;
    _minAmountController.text = widget.minAmount?.toString() ?? '';
    _maxAmountController.text = widget.maxAmount?.toString() ?? '';
    _selectedDate = widget.selectedDate;
    if (widget.selectedStatus == 'topay') {
      _statusSelections = [true, false];
    } else if (widget.selectedStatus == 'done') {
      _statusSelections = [false, true];
    }
  }

  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16.0,
        right: 16.0,
        top: 16.0,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter Invoices',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms),
              SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedDateRange,
                decoration: InputDecoration(
                  labelText: 'Date Range',
                  prefixIcon: Icon(Icons.calendar_today, color: Theme.of(context).primaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: [
                  'Last Week',
                  'Last Month',
                  'Last 3 Months',
                  'Last 6 Months',
                  'Last Year',
                  'Last 2 Years',
                  'All',
                ].map((range) => DropdownMenuItem(
                      value: range,
                      child: Text(range, style: GoogleFonts.poppins(fontSize: 14)),
                    )).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedDateRange = value;
                  });
                },
              ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _minAmountController,
                      decoration: InputDecoration(
                        labelText: 'Min Amount (LKR)',
                        prefixIcon: Icon(Icons.attach_money, color: Theme.of(context).primaryColor),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value != null && value.isNotEmpty) {
                          final amount = double.tryParse(value);
                          if (amount == null || amount < 0) {
                            return 'Invalid amount';
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _maxAmountController,
                      decoration: InputDecoration(
                        labelText: 'Max Amount (LKR)',
                        prefixIcon: Icon(Icons.attach_money, color: Theme.of(context).primaryColor),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value != null && value.isNotEmpty) {
                          final amount = double.tryParse(value);
                          if (amount == null || amount < 0) {
                            return 'Invalid amount';
                          }
                          if (_minAmountController.text.isNotEmpty) {
                            final minAmount = double.tryParse(_minAmountController.text);
                            if (minAmount != null && amount < minAmount) {
                              return 'Max must be >= Min';
                            }
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 600.ms, delay: 400.ms),
              SizedBox(height: 16),
              TextFormField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Exact Date',
                  prefixIcon: Icon(Icons.date_range, color: Theme.of(context).primaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  hintText: _selectedDate == null
                      ? 'Select a date'
                      : '${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}',
                ),
                onTap: () => _pickDate(context),
              ).animate().fadeIn(duration: 600.ms, delay: 600.ms),
              SizedBox(height: 16),
              Text(
                'Status',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms, delay: 800.ms),
              SizedBox(height: 8),
              ToggleButtons(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text('To Pay', style: GoogleFonts.poppins(fontSize: 14)),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text('Done', style: GoogleFonts.poppins(fontSize: 14)),
                  ),
                ],
                isSelected: _statusSelections,
                onPressed: (index) {
                  setState(() {
                    for (int i = 0; i < _statusSelections.length; i++) {
                      _statusSelections[i] = i == index ? !_statusSelections[i] : false;
                    }
                  });
                },
                borderRadius: BorderRadius.circular(12),
                selectedColor: Colors.white,
                fillColor: Theme.of(context).primaryColor,
                borderColor: Theme.of(context).primaryColor,
                selectedBorderColor: Theme.of(context).primaryColor,
              ).animate().fadeIn(duration: 600.ms, delay: 1000.ms),
              SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: widget.onClearFilters,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey.shade600,
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      child: Text(
                        'Clear Filters',
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          final minAmount = _minAmountController.text.isEmpty ? null : double.parse(_minAmountController.text);
                          final maxAmount = _maxAmountController.text.isEmpty ? null : double.parse(_maxAmountController.text);
                          final status = _statusSelections[0] ? 'topay' : _statusSelections[1] ? 'done' : null;
                          widget.onApplyFilters(_selectedDateRange, minAmount, maxAmount, _selectedDate, status);
                          Navigator.pop(context);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      child: Text(
                        'Apply Filters',
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 600.ms, delay: 1200.ms),
              SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _minAmountController.dispose();
    _maxAmountController.dispose();
    super.dispose();
  }
}