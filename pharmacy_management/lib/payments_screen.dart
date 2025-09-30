import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart' show debugPrint;
import 'home_screen.dart';
import 'add_supplier_screen.dart';
import 'total_due_screen.dart';
import 'bottom_nav_bar.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:flutter/services.dart' show rootBundle;

class PaymentsScreen extends StatefulWidget {
  @override
  _PaymentsScreenState createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  List<Map<String, dynamic>> _payments = [];
  List<Map<String, dynamic>> _filteredPayments = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Filter states
  String? _selectedDistributor;
  String? _selectedInvoiceNumber;
  double? _minAmount;
  double? _maxAmount;
  String? _selectedDateRange;

  // Date range options
  final Map<String, Duration> _dateRangeOptions = {
    'Last Week': Duration(days: 7),
    'Last Month': Duration(days: 30),
    'Last 3 Months': Duration(days: 90),
    'Last 6 Months': Duration(days: 180),
    'Last Year': Duration(days: 365),
    'Last 2 Years': Duration(days: 730),
  };

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  @override
  void initState() {
    super.initState();
    _fetchPayments();
  }

  Future<void> _fetchPayments() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/payments'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final sortedPayments = data.map((item) => {
              'id': item['_id'].toString(),
              'distributorName': item['distributorName'].toString(),
              'invoiceNumber': item['invoiceNumber'].toString(),
              'amount': item['amount'].toDouble(),
              'createdAt': DateTime.parse(item['createdAt']),
            }).toList()
          ..sort((a, b) => b['createdAt'].compareTo(a['createdAt'])); // Sort on initial load
        setState(() {
          _payments = sortedPayments;
          _filteredPayments = _payments;
          _isLoading = false;
        });
      } else {
        debugPrint('Error response (payments): ${response.body}');
        final responseData = jsonDecode(response.body);
        throw Exception('Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch payments'}');
      }
    } on TimeoutException catch (e) {
      debugPrint('TimeoutException (payments): $e');
      setState(() {
        _errorMessage = 'Request timed out. Please check your server and try again.';
        _isLoading = false;
      });
    } on Exception catch (e) {
      debugPrint('Unexpected error (payments): $e');
      setState(() {
        _errorMessage = 'Unexpected error: $e. Please try again.';
        _isLoading = false;
      });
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
        selectedDistributor: _selectedDistributor,
        selectedInvoiceNumber: _selectedInvoiceNumber,
        minAmount: _minAmount,
        maxAmount: _maxAmount,
        selectedDateRange: _selectedDateRange,
        dateRangeOptions: _dateRangeOptions.keys.toList(),
        onApplyFilters: (distributor, invoiceNumber, minAmount, maxAmount, dateRange) {
          setState(() {
            _selectedDistributor = distributor;
            _selectedInvoiceNumber = invoiceNumber;
            _minAmount = minAmount;
            _maxAmount = maxAmount;
            _selectedDateRange = dateRange;
            _applyFilters();
          });
        },
        onClearFilters: () {
          setState(() {
            _selectedDistributor = null;
            _selectedInvoiceNumber = null;
            _minAmount = null;
            _maxAmount = null;
            _selectedDateRange = null;
            _filteredPayments = _payments; // Reset to sorted _payments
          });
        },
      ),
    );
  }

  void _applyFilters() {
    setState(() {
      _filteredPayments = _payments.where((payment) {
        bool passes = true;

        // Distributor Filter
        if (_selectedDistributor != null && _selectedDistributor!.isNotEmpty) {
          passes = passes && payment['distributorName'].toLowerCase().contains(_selectedDistributor!.toLowerCase());
        }

        // Invoice Number Filter
        if (_selectedInvoiceNumber != null && _selectedInvoiceNumber!.isNotEmpty) {
          passes = passes && payment['invoiceNumber'].toLowerCase().contains(_selectedInvoiceNumber!.toLowerCase());
        }

        // Amount Filter
        if (_minAmount != null) {
          passes = passes && payment['amount'] >= _minAmount!;
        }
        if (_maxAmount != null) {
          passes = passes && payment['amount'] <= _maxAmount!;
        }

        // Date Range Filter
        if (_selectedDateRange != null && _selectedDateRange!.isNotEmpty) {
          final duration = _dateRangeOptions[_selectedDateRange]!;
          final cutoffDate = DateTime.now().subtract(duration);
          passes = passes && payment['createdAt'].isAfter(cutoffDate);
        }

        return passes;
      }).toList();

      // Sort by createdAt in descending order (latest first)
      _filteredPayments.sort((a, b) => b['createdAt'].compareTo(a['createdAt']));
    });
  }

  Future<void> _downloadPDF() async {
    if (_filteredPayments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No payments to download')),
      );
      return;
    }

    try {
      // Create PDF document
      final pdf = pw.Document();

      // Add a page to the PDF
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return [
              // Header
              pw.Header(
                level: 0,
                child: pw.Text(
                  'Payments Report',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 20),
              
              // Filters applied
              pw.Text(
                'Filters Applied:',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Distributor: ${_selectedDistributor ?? "All"}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.Text(
                'Invoice Number: ${_selectedInvoiceNumber ?? "All"}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.Text(
                'Amount Range: ${_minAmount != null ? "LKR $_minAmount" : "Min"} - ${_maxAmount != null ? "LKR $_maxAmount" : "Max"}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.Text(
                'Date Range: ${_selectedDateRange ?? "All Time"}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 20),
              
              // Table
              pw.Table.fromTextArray(
                context: context,
                border: pw.TableBorder.all(),
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                ),
                cellStyle: pw.TextStyle(fontSize: 10),
                headerAlignment: pw.Alignment.centerLeft,
                cellAlignment: pw.Alignment.centerLeft,
                headers: ['Distributor Name', 'Invoice Number', 'Amount (LKR)', 'Date'],
                data: _filteredPayments.map((payment) => [
                  payment['distributorName'],
                  payment['invoiceNumber'],
                  payment['amount'].toStringAsFixed(2),
                  payment['createdAt'].toLocal().toString().split(' ')[0],
                ]).toList(),
              ),
              
              // Summary
              pw.SizedBox(height: 20),
              pw.Text(
                'Summary:',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Total Payments: ${_filteredPayments.length}',
                style: pw.TextStyle(fontSize: 12),
              ),
              pw.Text(
                'Total Amount: LKR ${_filteredPayments.fold(0.0, (sum, payment) => sum + payment['amount']).toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: 12),
              ),
            ];
          },
        ),
      );

      // Save the PDF file
      final output = await getTemporaryDirectory();
      final file = File('${output.path}/payments_report.pdf');
      await file.writeAsBytes(await pdf.save());

      // Open the PDF file
      await OpenFile.open(file.path);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF downloaded successfully!')),
      );
    } catch (e) {
      debugPrint('PDF generation error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to generate PDF: $e')),
      );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Payments',
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ).animate().fadeIn(duration: 600.ms),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: Theme.of(context).primaryColor,
                ),
              )
            : _errorMessage != null
                ? Center(
                    child: Column(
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
                          onPressed: _fetchPayments,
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
                : SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'All Payments',
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).primaryColor,
                          ),
                        ).animate().fadeIn(duration: 600.ms),
                        SizedBox(height: 8),
                        if (_selectedDistributor != null || _selectedInvoiceNumber != null || _selectedDateRange != null)
                          Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Filters: ${_selectedDistributor != null ? 'Distributor: $_selectedDistributor' : ''}${_selectedInvoiceNumber != null ? ' | Invoice: $_selectedInvoiceNumber' : ''}${_selectedDateRange != null ? ' | Date: $_selectedDateRange' : ''}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        SizedBox(height: 8),
                        _filteredPayments.isEmpty
                            ? Padding(
                                padding: EdgeInsets.symmetric(vertical: 16.0),
                                child: Center(
                                  child: Text(
                                    'No payments found',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                itemCount: _filteredPayments.length,
                                itemBuilder: (context, index) {
                                  final payment = _filteredPayments[index];
                                  return Card(
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    margin: EdgeInsets.symmetric(vertical: 4),
                                    child: ListTile(
                                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      title: Text(
                                        payment['distributorName'],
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
                                            'Invoice: ${payment['invoiceNumber']}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          Text(
                                            'Amount: LKR ${payment['amount'].toStringAsFixed(2)}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          Text(
                                            'Date: ${payment['createdAt'].toLocal().toString().split(' ')[0]}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ).animate().fadeIn(duration: 600.ms, delay: (100 * index + 300).ms);
                                },
                              ),
                      ],
                    ),
                  ),
      ),
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: _showFilterModal,
            backgroundColor: Theme.of(context).primaryColor,
            child: Icon(Icons.search, color: Colors.white),
          ).animate().scale(duration: 600.ms, delay: 1100.ms),
          SizedBox(width: 8),
          FloatingActionButton(
            onPressed: _downloadPDF,
            backgroundColor: Theme.of(context).colorScheme.secondary,
            child: Icon(Icons.download, color: Colors.white),
          ).animate().scale(duration: 600.ms, delay: 1000.ms),
        ],
      ),
      bottomNavigationBar: PharmacyBottomNavBar(
        selectedIndex: 2,
        onItemTapped: _onNavItemTapped,
      ),
    );
  }
}

class _FilterModal extends StatefulWidget {
  final String? selectedDistributor;
  final String? selectedInvoiceNumber;
  final double? minAmount;
  final double? maxAmount;
  final String? selectedDateRange;
  final List<String> dateRangeOptions;
  final Function(String?, String?, double?, double?, String?) onApplyFilters;
  final VoidCallback onClearFilters;

  const _FilterModal({
    this.selectedDistributor,
    this.selectedInvoiceNumber,
    this.minAmount,
    this.maxAmount,
    this.selectedDateRange,
    required this.dateRangeOptions,
    required this.onApplyFilters,
    required this.onClearFilters,
  });

  @override
  __FilterModalState createState() => __FilterModalState();
}

class __FilterModalState extends State<_FilterModal> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedDistributor;
  String? _selectedInvoiceNumber;
  String? _selectedDateRange;
  TextEditingController _minAmountController = TextEditingController();
  TextEditingController _maxAmountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedDistributor = widget.selectedDistributor;
    _selectedInvoiceNumber = widget.selectedInvoiceNumber;
    _selectedDateRange = widget.selectedDateRange;
    _minAmountController.text = widget.minAmount?.toString() ?? '';
    _maxAmountController.text = widget.maxAmount?.toString() ?? '';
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
                'Filter Payments',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms),
              SizedBox(height: 16),
              TextFormField(
                initialValue: _selectedDistributor,
                decoration: InputDecoration(
                  labelText: 'Distributor Name',
                  prefixIcon: Icon(Icons.group, color: Theme.of(context).primaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) => _selectedDistributor = value,
              ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
              SizedBox(height: 16),
              TextFormField(
                initialValue: _selectedInvoiceNumber,
                decoration: InputDecoration(
                  labelText: 'Invoice Number',
                  prefixIcon: Icon(Icons.receipt, color: Theme.of(context).primaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) => _selectedInvoiceNumber = value,
              ).animate().fadeIn(duration: 600.ms, delay: 400.ms),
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
                  DropdownMenuItem(value: null, child: Text('All Time')),
                  ...widget.dateRangeOptions.map((range) {
                    return DropdownMenuItem(
                      value: range,
                      child: Text(range),
                    );
                  }).toList(),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedDateRange = value;
                  });
                },
              ).animate().fadeIn(duration: 600.ms, delay: 500.ms),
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
              ).animate().fadeIn(duration: 600.ms, delay: 600.ms),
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
                          widget.onApplyFilters(_selectedDistributor, _selectedInvoiceNumber, minAmount, maxAmount, _selectedDateRange);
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
              ).animate().fadeIn(duration: 600.ms, delay: 800.ms),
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