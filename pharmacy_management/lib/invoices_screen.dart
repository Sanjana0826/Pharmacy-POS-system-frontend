import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'home_screen.dart';
import 'add_supplier_screen.dart';
import 'total_due_screen.dart';
import 'bottom_nav_bar.dart';
import 'single_invoice_view_page.dart';

class InvoicesScreen extends StatefulWidget {
  @override
  _InvoicesScreenState createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  int _selectedIndex = 2; // Set to 2 as this is the "Invoices" screen
  List<Map<String, dynamic>> _invoices = [];
  List<Map<String, dynamic>> _suppliers = [];
  String? _selectedSupplierId;
  bool _isLoading = true;
  String? _errorMessage;

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  @override
  void initState() {
    super.initState();
    _fetchSuppliers();
    _fetchInvoices();
  }

  Future<void> _fetchSuppliers() async {
    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/distributors'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _suppliers = data.map((item) => {
                '_id': item['_id'].toString(),
                'name': item['name'].toString(),
              }).toList();
        });
      } else {
        throw Exception('Failed to fetch suppliers: ${response.statusCode}');
      }
    } on TimeoutException catch (e) {
      print('TimeoutException (suppliers): $e');
      setState(() {
        _errorMessage = 'Request timed out while fetching suppliers. Please try again.';
        _isLoading = false;
      });
    } on SocketException catch (e) {
      print('SocketException (suppliers): $e');
      setState(() {
        _errorMessage = 'Network error: Unable to reach server. Check your connection.';
        _isLoading = false;
      });
    } catch (e) {
      print('Unexpected error (suppliers): $e');
      setState(() {
        _errorMessage = 'Unexpected error: $e. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchInvoices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final url = _selectedSupplierId != null
          ? '$_apiBaseUrl/invoices/distributor/$_selectedSupplierId'
          : '$_apiBaseUrl/invoices';
      final response = await http.get(
        Uri.parse(url),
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
                'daysOverdue': item['daysOverdue'].toInt(),
              }).toList();
          _isLoading = false;
        });
      } else {
        final responseData = jsonDecode(response.body);
        setState(() {
          _errorMessage = 'Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch invoices'}';
          _isLoading = false;
        });
      }
    } on TimeoutException catch (e) {
      print('TimeoutException (invoices): $e');
      setState(() {
        _errorMessage = 'Request timed out. Please check your server and try again.';
        _isLoading = false;
      });
    } on SocketException catch (e) {
      print('SocketException (invoices): $e');
      setState(() {
        _errorMessage = 'Network error: Unable to reach server. Check your connection.';
        _isLoading = false;
      });
    } catch (e) {
      print('Unexpected error (invoices): $e');
      setState(() {
        _errorMessage = 'Unexpected error: $e. Please try again.';
        _isLoading = false;
      });
    }
  }

  void _onNavItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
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
          padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Invoices',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms),
              SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Select Supplier',
                  prefixIcon: Icon(Icons.person, color: Theme.of(context).primaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                value: _selectedSupplierId,
                items: [
                  DropdownMenuItem<String>(
                    value: null,
                    child: Text(
                      'All Suppliers',
                      style: GoogleFonts.poppins(),
                    ),
                  ),
                  ..._suppliers.map((supplier) => DropdownMenuItem<String>(
                        value: supplier['_id'],
                        child: Text(
                          supplier['name'],
                          style: GoogleFonts.poppins(),
                        ),
                      )),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedSupplierId = value;
                  });
                  _fetchInvoices();
                },
              ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
              SizedBox(height: 16),
              _isLoading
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
                                  fontSize: 16,
                                  color: Colors.red,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _fetchInvoices,
                                child: Text(
                                  'Retry',
                                  style: GoogleFonts.poppins(),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Expanded(
                          child: _invoices.isEmpty
                              ? Center(
                                  child: Text(
                                    'No invoices found',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: _invoices.length,
                                  itemBuilder: (context, index) {
                                    final invoice = _invoices[index];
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
                                                color: invoice['status'] == 'done'
                                                    ? Colors.green
                                                    : Colors.red,
                                              ),
                                            ),
                                            Text(
                                              'Days Overdue: ${invoice['daysOverdue']}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: invoice['daysOverdue'] > 0 ? Colors.red : Colors.green,
                                              ),
                                            ),
                                          ],
                                        ),
                                        trailing: Icon(
                                          Icons.arrow_forward_ios,
                                          color: Theme.of(context).primaryColor,
                                          size: 16,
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
                                    ).animate().fadeIn(duration: 600.ms, delay: (200 * index).ms);
                                  },
                                ),
                        ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: PharmacyBottomNavBar(
        selectedIndex: _selectedIndex,
        onItemTapped: _onNavItemTapped,
      ),
    );
  }
}