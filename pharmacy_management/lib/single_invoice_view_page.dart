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
import 'update_invoice_form.dart';
import 'payments_screen.dart';
import 'single_supplier_view_page.dart';

class SingleInvoiceViewPage extends StatefulWidget {
  final String invoiceId;

  const SingleInvoiceViewPage({required this.invoiceId});

  @override
  _SingleInvoiceViewPageState createState() => _SingleInvoiceViewPageState();
}

class _SingleInvoiceViewPageState extends State<SingleInvoiceViewPage> {
  Map<String, dynamic>? _invoice;
  bool _isLoading = true;
  String? _errorMessage;

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  @override
  void initState() {
    super.initState();
    _fetchInvoiceDetails();
  }

  Future<void> _fetchInvoiceDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    http.Response? response;
    try {
      response = await http.get(
        Uri.parse('$_apiBaseUrl/invoices/${widget.invoiceId}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      debugPrint('fetchInvoiceDetails: Response - statusCode: ${response.statusCode}, body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _invoice = {
            '_id': data['_id'].toString(),
            'distributor': {
              '_id': data['distributor']['_id'].toString(),
              'name': data['distributor']['name'].toString(),
              'email': data['distributor']['email'].toString(),
              'contactNumber': data['distributor']['contactNumber']?.toString() ?? '',
              'address': data['distributor']['address']?.toString() ?? '',
            },
            'amount': data['amount'].toDouble(),
            'paidAmount': data['paidAmount'].toDouble(),
            'toPayAmount': data['toPayAmount'].toDouble(),
            'status': data['status'].toString(),
            'invoiceNumber': data['invoiceNumber'].toString(),
            'products': List<Map<String, dynamic>>.from(data['products'] ?? []),
            'invoiceImage': data['invoiceImage'] != null
                ? {'url': data['invoiceImage']['url'].toString()}
                : null,
            'daysOverdue': data['daysOverdue']?.toInt() ?? 0,
            'createdAt': data['createdAt'].toString(),
            'updatedAt': data['updatedAt'].toString(),
          };
          _isLoading = false;
        });
      } else {
        final responseData = jsonDecode(response.body);
        throw Exception('Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch invoice details'}');
      }
    } on FormatException catch (e) {
      debugPrint('fetchInvoiceDetails: FormatException - $e, Response: ${response?.body ?? 'No response'}');
      setState(() {
        _errorMessage = 'Invalid response from server. Please try again.';
        _isLoading = false;
      });
    } on TimeoutException catch (e) {
      debugPrint('fetchInvoiceDetails: TimeoutException - ${e.message}');
      setState(() {
        _errorMessage = 'Request timed out. Please check your server and try again.';
        _isLoading = false;
      });
    } on SocketException catch (e) {
      debugPrint('fetchInvoiceDetails: SocketException - ${e.message}');
      setState(() {
        _errorMessage = 'Network error: Unable to reach server. Check your connection.';
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('fetchInvoiceDetails: Unexpected error - $e');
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

  void _showUpdateInvoiceForm() {
    if (_invoice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invoice data not loaded. Please try again.'),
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
      builder: (context) => UpdateInvoiceForm(
        invoiceId: widget.invoiceId,
        invoiceData: _invoice!,
        onInvoiceUpdated: _fetchInvoiceDetails,
      ),
    );
  }

  Future<void> _showPaymentForm() async {
    if (_invoice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invoice data not loaded. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    debugPrint('_showPaymentForm: Opening payment form for invoice ${widget.invoiceId}');
    debugPrint('_showPaymentForm: Remaining amount to pay: ${_invoice!['toPayAmount']}');

    final TextEditingController _paymentAmountController = TextEditingController();
    bool _isSubmitting = false;
    final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              left: 24.0,
              right: 24.0,
              top: 16.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Record Payment',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ).animate().fadeIn(duration: 600.ms),
                  SizedBox(height: 16),
                  Text(
                    'Remaining Amount to Pay: LKR ${_invoice!['toPayAmount'].toStringAsFixed(2)}',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
                  SizedBox(height: 16),
                  TextFormField(
                    controller: _paymentAmountController,
                    decoration: InputDecoration(
                      labelText: 'Payment Amount (LKR)',
                      prefixIcon: Icon(Icons.payment, color: Theme.of(context).primaryColor),
                    ),
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter payment amount';
                      }
                      final amount = double.tryParse(value);
                      if (amount == null || amount <= 0) {
                        return 'Please enter a valid positive amount';
                      }
                      if (amount > _invoice!['toPayAmount']) {
                        return 'Payment amount cannot exceed remaining amount (${_invoice!['toPayAmount'].toStringAsFixed(2)})';
                      }
                      return null;
                    },
                  ).animate().fadeIn(duration: 600.ms, delay: 400.ms),
                  SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isSubmitting
                        ? null
                        : () async {
                            debugPrint('Record Payment button pressed');
                            debugPrint('Payment amount entered: ${_paymentAmountController.text}');
                            
                            if (_formKey.currentState?.validate() ?? false) {
                              debugPrint('Form validation passed');
                              setState(() {
                                _isSubmitting = true;
                              });
                              
                              final paymentAmount = double.parse(_paymentAmountController.text.trim());
                              debugPrint('Parsed payment amount: $paymentAmount');
                              
                              final paymentData = {
                                'distributorId': _invoice!['distributor']['_id'],
                                'invoiceId': widget.invoiceId,
                                'amount': paymentAmount,
                              };
                              
                              debugPrint('Payment data to be sent: ${jsonEncode(paymentData)}');
                              debugPrint('Sending POST request to: $_apiBaseUrl/payments');

                              try {
                                final response = await http.post(
                                  Uri.parse('$_apiBaseUrl/payments'),
                                  headers: {'Content-Type': 'application/json'},
                                  body: jsonEncode(paymentData),
                                ).timeout(Duration(seconds: 10));

                                debugPrint('Payment API Response - statusCode: ${response.statusCode}');
                                debugPrint('Payment API Response - body: ${response.body}');

                                final responseData = jsonDecode(response.body);

                                if (response.statusCode == 201) {
                                  debugPrint('Payment recorded successfully');
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Payment recorded successfully',
                                        style: GoogleFonts.poppins(),
                                      ),
                                      backgroundColor: Theme.of(context).primaryColor,
                                    ),
                                  );
                                  Navigator.pop(context);
                                  _fetchInvoiceDetails(); // Refresh invoice details
                                } else {
                                  debugPrint('Payment failed with status code: ${response.statusCode}');
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to record payment'}',
                                        style: GoogleFonts.poppins(),
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              } on TimeoutException catch (e) {
                                debugPrint('Payment TimeoutException - ${e.message}');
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
                                debugPrint('Payment SocketException - ${e.message}');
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
                                debugPrint('Payment Unexpected error - $e');
                                debugPrint('Error type: ${e.runtimeType}');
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
                            } else {
                              debugPrint('Form validation failed');
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    child: _isSubmitting
                        ? CircularProgressIndicator(color: Colors.white)
                        : Text(
                            'Record Payment',
                            style: GoogleFonts.poppins(fontSize: 12),
                          ),
                  ).animate().fadeIn(duration: 600.ms, delay: 600.ms),
                  SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _deleteInvoice() async {
    bool confirmed = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm Delete', style: GoogleFonts.poppins()),
        content: Text('Are you sure you want to delete this invoice? This action cannot be undone.', style: GoogleFonts.poppins()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel', style: GoogleFonts.poppins()),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Delete', style: GoogleFonts.poppins(color: Colors.red)),
          ),
        ],
      ),
    ) ?? false;

    if (!confirmed) return;

    try {
      final response = await http.delete(
        Uri.parse('$_apiBaseUrl/invoices/${widget.invoiceId}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      debugPrint('Delete Invoice Response - statusCode: ${response.statusCode}');
      debugPrint('Delete Invoice Response - body: ${response.body}');

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Invoice deleted successfully',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Theme.of(context).primaryColor,
          ),
        );
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => SingleSupplierViewPage(
              supplierId: _invoice!['distributor']['_id'],
            ),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: Duration(milliseconds: 500),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to delete invoice'}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } on TimeoutException catch (e) {
      debugPrint('Delete Invoice TimeoutException - ${e.message}');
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
      debugPrint('Delete Invoice SocketException - ${e.message}');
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
      debugPrint('Delete Invoice Unexpected error - $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unexpected error: $e. Please try again.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showFullImagePreview() {
    if (_invoice?['invoiceImage'] != null) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          child: Container(
            width: double.infinity,
            height: MediaQuery.of(context).size.height * 0.8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Expanded(
                  child: Image.network(
                    _invoice!['invoiceImage']['url'],
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Center(
                      child: Text(
                        'Failed to load image',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                    ),
                    child: Text(
                      'Close',
                      style: GoogleFonts.poppins(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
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
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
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
                            onPressed: _fetchInvoiceDetails,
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Invoice #${_invoice?['invoiceNumber']}',
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ).animate().fadeIn(duration: 600.ms),
                          SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            child: Card(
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
                                      'Invoice Details',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Total Amount: LKR ${_invoice?['amount'].toStringAsFixed(2)}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Paid Amount: LKR ${_invoice?['paidAmount'].toStringAsFixed(2)}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    Text(
                                      'To Pay: LKR ${_invoice?['toPayAmount'].toStringAsFixed(2)}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    Text(
                                      'Status: ${_invoice?['status']}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: _invoice?['status'] == 'done' ? Colors.green : Colors.red,
                                      ),
                                    ),
                                    Text(
                                      'Days Overdue: ${_invoice?['daysOverdue']}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: _invoice?['daysOverdue'] > 0 ? Colors.red : Colors.green,
                                      ),
                                    ),
                                    Text(
                                      'Created: ${_invoice?['createdAt']}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    Text(
                                      'Updated: ${_invoice?['updatedAt']}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ).animate().fadeIn(duration: 600.ms, delay: 100.ms),
                          SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            child: Card(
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
                                      'Distributor',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Name: ${_invoice?['distributor']['name']}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Email: ${_invoice?['distributor']['email']}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    Text(
                                      'Contact: ${_invoice?['distributor']['contactNumber']}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    Text(
                                      'Address: ${_invoice?['distributor']['address']}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
                          SizedBox(height: 16),
                          Text(
                            'Products',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).primaryColor,
                            ),
                          ).animate().fadeIn(duration: 600.ms, delay: 300.ms),
                          SizedBox(height: 4),
                          _invoice?['products'].isEmpty
                              ? Text(
                                  'No products listed',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  physics: NeverScrollableScrollPhysics(),
                                  itemCount: _invoice?['products'].length,
                                  itemBuilder: (context, index) {
                                    final product = _invoice?['products'][index];
                                    return Card(
                                      elevation: 2,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      margin: EdgeInsets.symmetric(vertical: 4),
                                      child: ListTile(
                                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        title: Text(
                                          product['name'],
                                          style: GoogleFonts.poppins(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Quantity: ${product['quantity']}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                            Text(
                                              'Price: LKR ${product['price'].toStringAsFixed(2)}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ).animate().fadeIn(duration: 600.ms, delay: (400 + index * 100).ms);
                                  },
                                ),
                          SizedBox(height: 16),
                          if (_invoice?['invoiceImage'] != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Invoice Image',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ).animate().fadeIn(duration: 600.ms, delay: 600.ms),
                                SizedBox(height: 8),
                                GestureDetector(
                                  onTap: _showFullImagePreview,
                                  child: AspectRatio(
                                    aspectRatio: 9 / 16, // Adjustable aspect ratio for better preview
                                    child: Image.network(
                                      _invoice!['invoiceImage']['url'],
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Center(
                                        child: Text(
                                          'Failed to load image',
                                          style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 8),
                                Center(
                                  child: ElevatedButton(
                                    onPressed: _showFullImagePreview,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Theme.of(context).primaryColor,
                                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    ),
                                    child: Text(
                                      'View Full Image',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              ElevatedButton(
                                onPressed: _showUpdateInvoiceForm,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(context).colorScheme.secondary,
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                ),
                                child: Text(
                                  'Update Invoice',
                                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                                ),
                              ),
                              ElevatedButton(
                                onPressed: _deleteInvoice,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                ),
                                child: Text(
                                  'Delete Invoice',
                                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                                ),
                              ),
                            ],
                          ).animate().fadeIn(duration: 600.ms, delay: 800.ms),
                          SizedBox(height: 16),
                          Center(
                            child: ElevatedButton(
                              onPressed: _invoice?['toPayAmount'] > 0 ? () {
                                debugPrint('Pay button pressed for invoice ${widget.invoiceId}');
                                debugPrint('Remaining amount: ${_invoice?['toPayAmount']}');
                                _showPaymentForm();
                              } : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              ),
                              child: Text(
                                'Pay',
                                style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
                              ),
                            ),
                          ).animate().fadeIn(duration: 600.ms, delay: 900.ms),
                        ],
                      ),
                    ),
        ),
      ),
      bottomNavigationBar: PharmacyBottomNavBar(
        selectedIndex: 2, // Invoices tab
        onItemTapped: _onNavItemTapped,
      ),
    );
  }
}

// void _showFullImagePreview() {
//   if (_invoice?['invoiceImage'] != null) {
//     showDialog(
//       context: context,
//       builder: (context) => Dialog(
//         child: Container(
//           width: double.infinity,
//           height: MediaQuery.of(context).size.height * 0.8,
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Expanded(
//                 child: Image.network(
//                   _invoice!['invoiceImage']['url'],
//                   fit: BoxFit.contain,
//                   errorBuilder: (context, error, stackTrace) => Center(
//                     child: Text(
//                       'Failed to load image',
//                       style: GoogleFonts.poppins(
//                         fontSize: 16,
//                         color: Colors.red,
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//               Padding(
//                 padding: const EdgeInsets.all(8.0),
//                 child: ElevatedButton(
//                   onPressed: () => Navigator.of(context).pop(),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Theme.of(context).primaryColor,
//                   ),
//                   child: Text(
//                     'Close',
//                     style: GoogleFonts.poppins(color: Colors.white),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }