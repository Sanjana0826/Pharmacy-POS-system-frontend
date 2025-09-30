import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'home_screen.dart';
import 'add_supplier_screen.dart';
import 'invoices_screen.dart';
import 'total_due_screen.dart';
import 'bottom_nav_bar.dart';
import 'package:http_parser/http_parser.dart';
import 'update_supplier_form.dart';
import 'single_invoice_view_page.dart';
import 'payments_screen.dart';

class SingleSupplierViewPage extends StatefulWidget {
  final String supplierId;

  const SingleSupplierViewPage({required this.supplierId});

  @override
  _SingleSupplierViewPageState createState() => _SingleSupplierViewPageState();
}

class _SingleSupplierViewPageState extends State<SingleSupplierViewPage> {
  Map<String, dynamic>? _supplier;
  double _totalDue = 0.0;
  List<Map<String, dynamic>> _invoices = [];
  List<Map<String, dynamic>> _filteredInvoices = [];
  bool _isLoading = true;
  bool _isLoadingInvoices = true;
  String? _errorMessage;
  String? _invoiceErrorMessage;

  // Filter states
  String? _selectedDateRange;
  double? _minAmount;
  double? _maxAmount;
  DateTime? _selectedDate;
  String? _selectedStatus;
  String? _selectedInvoiceNumber;

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  @override
  void initState() {
    super.initState();
    _fetchSupplierDetails();
    _fetchTotalDue();
    _fetchInvoices();
  }

  Future<void> _fetchSupplierDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    http.Response? response;
    try {
      response = await http.get(
        Uri.parse('$_apiBaseUrl/distributors/${widget.supplierId}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _supplier = {
            '_id': data['_id'].toString(),
            'name': data['name'].toString(),
            'email': data['email'].toString(),
            'contactNumber': data['contactNumber']?.toString() ?? '',
            'address': data['address']?.toString() ?? '',
          };
          _isLoading = false;
        });
      } else {
        debugPrint('Error response (supplier): ${response.body}');
        final responseData = jsonDecode(response.body);
        throw Exception('Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch supplier details'}');
      }
    } on FormatException catch (e) {
      debugPrint('FormatException (supplier): $e, Response: ${response?.body ?? 'No response'}');
      setState(() {
        _errorMessage = 'Invalid response from server. Please try again.';
        _isLoading = false;
      });
    } on TimeoutException catch (e) {
      debugPrint('TimeoutException (supplier): $e');
      setState(() {
        _errorMessage = 'Request timed out. Please check your server and try again.';
        _isLoading = false;
      });
    } on SocketException catch (e) {
      debugPrint('SocketException (supplier): $e');
      setState(() {
        _errorMessage = 'Network error: Unable to reach server. Check your connection.';
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Unexpected error (supplier): $e');
      setState(() {
        _errorMessage = 'Unexpected error: $e. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchTotalDue() async {
    http.Response? response;
    try {
      response = await http.get(
        Uri.parse('$_apiBaseUrl/invoices/totals/distributor/${widget.supplierId}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _totalDue = data['totalToPay'].toDouble();
        });
      } else if (response.statusCode != 404) {
        debugPrint('Error response (total due): ${response.body}');
        final responseData = jsonDecode(response.body);
        throw Exception('Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch total due'}');
      }
    } on FormatException catch (e) {
      debugPrint('FormatException (total due): $e, Response: ${response?.body ?? 'No response'}');
      // Don't set error message for total due as it's not critical
    } on TimeoutException catch (e) {
      debugPrint('TimeoutException (total due): $e');
      // Don't set error message for total due as it's not critical
    } on SocketException catch (e) {
      debugPrint('SocketException (total due): $e');
      // Don't set error message for total due as it's not critical
    } catch (e) {
      debugPrint('Unexpected error (total due): $e');
      // Don't set error message for total due as it's not critical
    }
  }

  Future<void> _fetchInvoices() async {
    setState(() {
      _isLoadingInvoices = true;
      _invoiceErrorMessage = null;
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
                '_id': item['_id']?.toString() ?? '',
                'distributorName': item['distributor']?['name']?.toString() ?? 'Unknown Distributor',
                'invoiceNumber': item['invoiceNumber']?.toString() ?? 'N/A',
                'amount': (item['amount'] as num?)?.toDouble() ?? 0.0,
                'toPayAmount': (item['toPayAmount'] as num?)?.toDouble() ?? 0.0,
                'status': item['status']?.toString() ?? 'unknown',
                'invoiceImage': item['invoiceImage']?['url']?.toString(),
                'createdAt': DateTime.parse(item['createdAt']?.toString() ?? DateTime.now().toString()),
              }).toList();
          _filteredInvoices = _invoices;
          _isLoadingInvoices = false;
        });
      } else if (response.statusCode == 404) {
        // Handle 404 gracefully - no invoices found for this distributor
        setState(() {
          _invoices = [];
          _filteredInvoices = [];
          _isLoadingInvoices = false;
        });
      } else {
        debugPrint('Error response (invoices): ${response.body}');
        final responseData = jsonDecode(response.body);
        throw Exception('Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch invoices'}');
      }
    } on FormatException catch (e) {
      debugPrint('FormatException (invoices): $e, Response: ${response?.body ?? 'No response'}');
      setState(() {
        _invoiceErrorMessage = 'Invalid response from server. Please try again.';
        _isLoadingInvoices = false;
      });
    } on TimeoutException catch (e) {
      debugPrint('TimeoutException (invoices): $e');
      setState(() {
        _invoiceErrorMessage = 'Request timed out. Please check your server and try again.';
        _isLoadingInvoices = false;
      });
    } on SocketException catch (e) {
      debugPrint('SocketException (invoices): $e');
      setState(() {
        _invoiceErrorMessage = 'Network error: Unable to reach server. Check your connection.';
        _isLoadingInvoices = false;
      });
    } catch (e) {
      debugPrint('Unexpected error (invoices): $e');
      setState(() {
        _invoiceErrorMessage = 'Unexpected error: $e. Please try again.';
        _isLoadingInvoices = false;
      });
    }
  }

  Future<void> _deleteSupplier() async {
    // Show confirmation dialog
    final bool confirmDelete = await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Confirm Delete',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
          content: Text(
            'Are you sure you want to delete supplier "${_supplier?['name']}"? This action cannot be undone.',
            style: GoogleFonts.poppins(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(color: Colors.grey.shade600),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: Text(
                'Delete',
                style: GoogleFonts.poppins(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirmDelete != true) {
      return; // User cancelled the deletion
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await http.delete(
        Uri.parse('$_apiBaseUrl/distributors/${widget.supplierId}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      debugPrint('Delete supplier response: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Supplier deleted successfully',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.green,
          ),
        );
        
        // Navigate back to home screen after successful deletion
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => HomeScreen()),
        );
      } else {
        final responseData = jsonDecode(response.body);
        String errorMessage = responseData['message'] ?? 'Failed to delete supplier';
        
        // Check if the error is about existing invoices
        if (response.statusCode == 400 && responseData['invoiceCount'] != null) {
          errorMessage = 'Cannot delete supplier with ${responseData['invoiceCount']} existing invoices. Please delete related invoices first.';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: $errorMessage',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } on TimeoutException catch (e) {
      debugPrint('TimeoutException (delete supplier): $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Request timed out. Please try again.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } on SocketException catch (e) {
      debugPrint('SocketException (delete supplier): $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Network error: Unable to reach server.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      debugPrint('Unexpected error (delete supplier): $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unexpected error: $e. Please try again.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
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
        selectedDateRange: _selectedDateRange,
        minAmount: _minAmount,
        maxAmount: _maxAmount,
        selectedDate: _selectedDate,
        selectedStatus: _selectedStatus,
        selectedInvoiceNumber: _selectedInvoiceNumber,
        onApplyFilters: (dateRange, minAmount, maxAmount, date, status, invoiceNumber) {
          setState(() {
            _selectedDateRange = dateRange;
            _minAmount = minAmount;
            _maxAmount = maxAmount;
            _selectedDate = date;
            _selectedStatus = status;
            _selectedInvoiceNumber = invoiceNumber;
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
            _selectedInvoiceNumber = null;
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

        // Invoice Number Filter
        if (_selectedInvoiceNumber != null && _selectedInvoiceNumber!.isNotEmpty) {
          final invoiceNumber = invoice['invoiceNumber']?.toString() ?? '';
          passes = passes && invoiceNumber.toLowerCase().contains(_selectedInvoiceNumber!.toLowerCase());
        }

        return passes;
      }).toList();
    });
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
          pageBuilder: (context, animation, secondaryAnimation) => PaymentsScreen(),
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

  void _showAddInvoiceForm() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => AddInvoiceForm(
        supplierId: widget.supplierId,
        onInvoiceAdded: () {
          _fetchInvoices();
          _fetchTotalDue();
        },
      ),
    );
  }

  void _showUpdateSupplierForm() {
    if (_supplier == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Supplier data not loaded. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => UpdateSupplierForm(
        supplierId: widget.supplierId,
        supplierData: _supplier!,
        onSupplierUpdated: _fetchSupplierDetails,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Isuri Pharmacy',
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
                          onPressed: () {
                            _fetchSupplierDetails();
                            _fetchTotalDue();
                            _fetchInvoices();
                          },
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
                        // Supplier Details Section
                        Text(
                          _supplier?['name'] ?? 'Supplier Details',
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).primaryColor,
                          ),
                        ).animate().fadeIn(duration: 600.ms),
                        SizedBox(height: 8),
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Supplier Information',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Name: ${_supplier?['name']}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Email: ${_supplier?['email']}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                Text(
                                  'Contact: ${_supplier?['contactNumber']}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                Text(
                                  'Address: ${_supplier?['address']}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Total Due: LKR ${_totalDue.toStringAsFixed(2)}',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: [
                                    ElevatedButton(
                                      onPressed: _showUpdateSupplierForm,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Theme.of(context).colorScheme.secondary,
                                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      ),
                                      child: Text(
                                        'Update Supplier',
                                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                                      ),
                                    ),
                                    ElevatedButton(
                                      onPressed: _deleteSupplier,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      ),
                                      child: Text(
                                        'Delete Supplier',
                                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ).animate().fadeIn(duration: 600.ms, delay: 100.ms),
                        SizedBox(height: 16),

                        // Invoices Section
                        Text(
                          'Invoices',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).primaryColor,
                          ),
                        ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
                        SizedBox(height: 4),
                        
                        if (_invoiceErrorMessage != null)
                          Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(
                              _invoiceErrorMessage!,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.red,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        
                        if (_selectedDateRange != null || _selectedInvoiceNumber != null || _selectedStatus != null)
                          Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Filters: ${_selectedDateRange != null ? 'Date: $_selectedDateRange' : ''}${_selectedInvoiceNumber != null ? ' | Invoice: $_selectedInvoiceNumber' : ''}${_selectedStatus != null ? ' | Status: $_selectedStatus' : ''}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        
                        _isLoadingInvoices
                            ? Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16.0),
                                  child: CircularProgressIndicator(
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                              )
                            : _filteredInvoices.isEmpty
                                ? Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16.0),
                                    child: Center(
                                      child: Column(
                                        children: [
                                          Icon(
                                            Icons.receipt_long,
                                            size: 48,
                                            color: Colors.grey.shade400,
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            'No invoices available',
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          Text(
                                            'Add your first invoice using the + button',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: Colors.grey.shade500,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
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
                                            invoice['invoiceNumber'] ?? 'N/A',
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
                                                'Total: LKR ${(invoice['amount'] ?? 0.0).toStringAsFixed(2)}',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                              Text(
                                                'To Pay: LKR ${(invoice['toPayAmount'] ?? 0.0).toStringAsFixed(2)}',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                              Text(
                                                'Status: ${invoice['status'] ?? 'unknown'}',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  color: (invoice['status'] == 'done') ? Colors.green : Colors.red,
                                                ),
                                              ),
                                              Text(
                                                'Date: ${(invoice['createdAt'] as DateTime?)?.toLocal().toString().split(' ')[0] ?? 'Unknown'}',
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
                                                  invoiceId: invoice['_id'] ?? '',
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
            onPressed: _showAddInvoiceForm,
            backgroundColor: Theme.of(context).primaryColor,
            child: Icon(Icons.add, color: Colors.white),
          ).animate().scale(duration: 600.ms, delay: 1000.ms),
        ],
      ),
      bottomNavigationBar: PharmacyBottomNavBar(
        selectedIndex: 0,
        onItemTapped: _onNavItemTapped,
      ),
    );
  }
}

class AddInvoiceForm extends StatefulWidget {
  final String supplierId;
  final VoidCallback onInvoiceAdded;

  const AddInvoiceForm({required this.supplierId, required this.onInvoiceAdded});

  @override
  _AddInvoiceFormState createState() => _AddInvoiceFormState();
}

class _AddInvoiceFormState extends State<AddInvoiceForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _paidAmountController = TextEditingController();
  final TextEditingController _invoiceNumberController = TextEditingController();
  List<Map<String, dynamic>> _products = [];
  bool _isSubmitting = false;
  XFile? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  DateTime? _selectedDate;

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  void _addProduct() {
    setState(() {
      _products.add({'name': '', 'quantity': 1, 'price': 0.0});
    });
  }

  void _removeProduct(int index) {
    setState(() {
      _products.removeAt(index);
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      setState(() {
        _selectedImage = image;
      });
      debugPrint('pickImage: Selected image - path: ${image?.path}, name: ${image?.name}');
    } catch (e) {
      debugPrint('pickImage: Error - $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to pick image: $e',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
    });
    debugPrint('removeImage: Image removed');
  }

  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _addInvoice() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_apiBaseUrl/invoices'),
      );

      request.headers['Content-Type'] = 'multipart/form-data';
      request.fields['distributor'] = widget.supplierId;
      request.fields['amount'] = _amountController.text.trim();
      request.fields['paidAmount'] = _paidAmountController.text.trim().isEmpty ? '0' : _paidAmountController.text.trim();
      request.fields['products'] = _products.isEmpty ? '[]' : jsonEncode(_products);
      request.fields['invoiceNumber'] = _invoiceNumberController.text.trim();
      if (_selectedDate != null) {
        request.fields['createdAt'] = _selectedDate!.toIso8601String();
      }

      if (_selectedImage != null) {
        final file = await http.MultipartFile.fromPath(
          'invoiceImage',
          _selectedImage!.path,
          contentType: MediaType('image', _selectedImage!.path.split('.').last),
        );
        request.files.add(file);
        debugPrint('addInvoice: Added image to request - path: ${_selectedImage!.path}, name: ${_selectedImage!.name}');
      }

      debugPrint('addInvoice: Sending request - url: $_apiBaseUrl/invoices, headers: ${request.headers}, fields: ${request.fields}, files: ${_selectedImage != null ? [_selectedImage!.name] : []}');

      final response = await request.send().timeout(Duration(seconds: 10));
      final responseBody = await response.stream.bytesToString();
      final responseData = jsonDecode(responseBody);

      debugPrint('addInvoice: Response - statusCode: ${response.statusCode}, body: $responseBody');

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Invoice added successfully',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Theme.of(context).primaryColor,
          ),
        );
        Navigator.pop(context);
        widget.onInvoiceAdded();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to add invoice'}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } on TimeoutException catch (e) {
      debugPrint('addInvoice: TimeoutException - ${e.message}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Request timed out. Please check your server and try again.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } on SocketException catch (e) {
      debugPrint('addInvoice: SocketException - ${e.message}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Network error: Unable to reach server. Check your connection.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      debugPrint('addInvoice: Unexpected error - $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unexpected error: $e. Please try again.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24.0,
        right: 24.0,
        top: 16.0,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add New Invoice',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms),
              SizedBox(height: 16),
              TextFormField(
                controller: _invoiceNumberController,
                decoration: InputDecoration(
                  labelText: 'Invoice Number',
                  prefixIcon: Icon(Icons.receipt, color: Theme.of(context).primaryColor),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter invoice number';
                  }
                  return null;
                },
              ).animate().fadeIn(duration: 600.ms),
              SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Amount (LKR)',
                  prefixIcon: Icon(Icons.attach_money, color: Theme.of(context).primaryColor),
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount < 0) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
              SizedBox(height: 16),
              TextFormField(
                controller: _paidAmountController,
                decoration: InputDecoration(
                  labelText: 'Paid Amount (LKR, Optional)',
                  prefixIcon: Icon(Icons.payment, color: Theme.of(context).primaryColor),
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final amount = double.tryParse(value);
                  if (amount == null || amount < 0) {
                    return 'Please enter a valid paid amount';
                  }
                  return null;
                },
              ).animate().fadeIn(duration: 600.ms, delay: 400.ms),
              SizedBox(height: 16),
              TextFormField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Invoice Date (Optional)',
                  prefixIcon: Icon(Icons.calendar_today, color: Theme.of(context).primaryColor),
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
                'Products (Optional)',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms, delay: 800.ms),
              SizedBox(height: 8),
              ListView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                itemCount: _products.length,
                itemBuilder: (context, index) {
                  return Card(
                    elevation: 2,
                    margin: EdgeInsets.symmetric(vertical: 4),
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: Column(
                        children: [
                          TextFormField(
                            initialValue: _products[index]['name'],
                            decoration: InputDecoration(
                              labelText: 'Product Name',
                              prefixIcon: Icon(Icons.inventory, color: Theme.of(context).primaryColor),
                            ),
                            onChanged: (value) {
                              _products[index]['name'] = value.trim();
                            },
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter product name';
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 8),
                          TextFormField(
                            initialValue: _products[index]['quantity'].toString(),
                            decoration: InputDecoration(
                              labelText: 'Quantity',
                              prefixIcon: Icon(Icons.format_list_numbered, color: Theme.of(context).primaryColor),
                            ),
                            keyboardType: TextInputType.number,
                            onChanged: (value) {
                              final qty = int.tryParse(value) ?? 1;
                              _products[index]['quantity'] = qty < 1 ? 1 : qty;
                            },
                            validator: (value) {
                              final qty = int.tryParse(value ?? '');
                              if (qty == null || qty < 1) {
                                return 'Please enter a valid quantity (minimum 1)';
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 8),
                          TextFormField(
                            initialValue: _products[index]['price'].toString(),
                            decoration: InputDecoration(
                              labelText: 'Price (LKR)',
                              prefixIcon: Icon(Icons.attach_money, color: Theme.of(context).primaryColor),
                            ),
                            keyboardType: TextInputType.numberWithOptions(decimal: true),
                            onChanged: (value) {
                              final price = double.tryParse(value) ?? 0.0;
                              _products[index]['price'] = price < 0 ? 0.0 : price;
                            },
                            validator: (value) {
                              final price = double.tryParse(value ?? '');
                              if (price == null || price < 0) {
                                return 'Please enter a valid price';
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 8),
                          IconButton(
                            icon: Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _removeProduct(index),
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(duration: 600.ms, delay: (1000 + index * 100).ms);
                },
              ),
              SizedBox(height: 8),
              ElevatedButton(
                onPressed: _addProduct,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.secondary,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
                child: Text(
                  'Add Product',
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                ),
              ).animate().fadeIn(duration: 600.ms, delay: 1400.ms),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (context) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading: Icon(Icons.photo_library),
                                title: Text('Pick from Gallery', style: GoogleFonts.poppins()),
                                onTap: () {
                                  Navigator.pop(context);
                                  _pickImage(ImageSource.gallery);
                                },
                              ),
                              ListTile(
                                leading: Icon(Icons.camera_alt),
                                title: Text('Take Photo', style: GoogleFonts.poppins()),
                                onTap: () {
                                  Navigator.pop(context);
                                  _pickImage(ImageSource.camera);
                                },
                              ),
                            ],
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.secondary,
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      ),
                      child: Text(
                        _selectedImage == null ? 'Add Invoice Image' : 'Change Image',
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                      ),
                    ),
                  ),
                  if (_selectedImage != null) ...[
                    SizedBox(width: 8),
                    IconButton(
                      icon: Icon(Icons.delete, color: Colors.red),
                      onPressed: _removeImage,
                    ),
                  ],
                ],
              ).animate().fadeIn(duration: 600.ms, delay: 1500.ms),
              if (_selectedImage != null)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Selected: ${_selectedImage!.name}',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ).animate().fadeIn(duration: 600.ms, delay: 1600.ms),
              SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _addInvoice,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                child: _isSubmitting
                    ? CircularProgressIndicator(color: Colors.white)
                    : Text(
                        'Add Invoice',
                        style: GoogleFonts.poppins(fontSize: 12),
                      ),
              ).animate().fadeIn(duration: 600.ms, delay: 1700.ms),
              SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _paidAmountController.dispose();
    _invoiceNumberController.dispose();
    super.dispose();
  }
}

class _FilterModal extends StatefulWidget {
  final String? selectedDateRange;
  final double? minAmount;
  final double? maxAmount;
  final DateTime? selectedDate;
  final String? selectedStatus;
  final String? selectedInvoiceNumber;
  final Function(String?, double?, double?, DateTime?, String?, String?) onApplyFilters;
  final VoidCallback onClearFilters;

  const _FilterModal({
    this.selectedDateRange,
    this.minAmount,
    this.maxAmount,
    this.selectedDate,
    this.selectedStatus,
    this.selectedInvoiceNumber,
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
  TextEditingController _invoiceNumberController = TextEditingController();
  DateTime? _selectedDate;
  List<bool> _statusSelections = [false, false]; // [To Pay, Done]

  @override
  void initState() {
    super.initState();
    _selectedDateRange = widget.selectedDateRange;
    _minAmountController.text = widget.minAmount?.toString() ?? '';
    _maxAmountController.text = widget.maxAmount?.toString() ?? '';
    _invoiceNumberController.text = widget.selectedInvoiceNumber ?? '';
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
              TextFormField(
                controller: _invoiceNumberController,
                decoration: InputDecoration(
                  labelText: 'Invoice Number',
                  prefixIcon: Icon(Icons.receipt, color: Theme.of(context).primaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) => _invoiceNumberController.text = value,
              ).animate().fadeIn(duration: 600.ms, delay: 100.ms),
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
                          final invoiceNumber = _invoiceNumberController.text.isEmpty ? null : _invoiceNumberController.text;
                          widget.onApplyFilters(_selectedDateRange, minAmount, maxAmount, _selectedDate, status, invoiceNumber);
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
    _invoiceNumberController.dispose();
    super.dispose();
  }
}