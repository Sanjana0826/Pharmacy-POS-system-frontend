import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'home_screen.dart';
import 'add_supplier_screen.dart';
import 'invoices_screen.dart';
import 'single_supplier_view_page.dart';
import 'bottom_nav_bar.dart';
import 'payments_screen.dart';

class TotalDueScreen extends StatefulWidget {
  @override
  _TotalDueScreenState createState() => _TotalDueScreenState();
}

class _TotalDueScreenState extends State<TotalDueScreen> {
  int _selectedIndex = 3; // Set to 3 as this is the "Total" screen
  List<Map<String, dynamic>> _suppliers = [];
  double _totalDue = 0.0;
  bool _isLoading = true;
  String? _errorMessage;

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  @override
  void initState() {
    super.initState();
    _fetchTotalDue();
    _fetchSuppliers();
  }

  Future<void> _fetchTotalDue() async {
    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/invoices/totals/all'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _totalDue = data['totalToPay'].toDouble();
        });
      } else {
        final responseData = jsonDecode(response.body);
        throw Exception('Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch total due'}');
      }
    } on TimeoutException catch (e) {
      print('TimeoutException (total due): $e');
      setState(() {
        _errorMessage = 'Request timed out. Please check your server and try again.';
        _isLoading = false;
      });
    } on SocketException catch (e) {
      print('SocketException (total due): $e');
      setState(() {
        _errorMessage = 'Network error: Unable to reach server. Check your connection.';
        _isLoading = false;
      });
    } catch (e) {
      print('Unexpected error (total due): $e');
      setState(() {
        _errorMessage = 'Unexpected error: $e. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchSuppliers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Fetch all distributors
      final distributorsResponse = await http.get(
        Uri.parse('$_apiBaseUrl/distributors'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(Duration(seconds: 10));

      if (distributorsResponse.statusCode != 200) {
        final responseData = jsonDecode(distributorsResponse.body);
        throw Exception('Error ${distributorsResponse.statusCode}: ${responseData['message'] ?? 'Failed to fetch suppliers'}');
      }

      final List<dynamic> distributorsData = jsonDecode(distributorsResponse.body);
      List<Map<String, dynamic>> suppliers = [];

      // Fetch total toPayAmount for each distributor
      for (var distributor in distributorsData) {
        final distributorId = distributor['_id'].toString();
        final totalResponse = await http.get(
          Uri.parse('$_apiBaseUrl/invoices/totals/distributor/$distributorId'),
          headers: {'Content-Type': 'application/json'},
        ).timeout(Duration(seconds: 10));

        double dueAmount = 0.0;
        if (totalResponse.statusCode == 200) {
          final totalData = jsonDecode(totalResponse.body);
          dueAmount = totalData['totalToPay'].toDouble();
        } else if (totalResponse.statusCode == 404) {
          dueAmount = 0.0; // No invoices for this distributor
        } else {
          final responseData = jsonDecode(totalResponse.body);
          throw Exception('Error ${totalResponse.statusCode}: ${responseData['message'] ?? 'Failed to fetch total for distributor'}');
        }

        suppliers.add({
          '_id': distributorId,
          'name': distributor['name'].toString(),
          'email': distributor['email']?.toString() ?? 'N/A',
          'dueAmount': dueAmount,
        });
      }

      setState(() {
        _suppliers = suppliers;
        _isLoading = false;
      });
    } on TimeoutException catch (e) {
      print('TimeoutException (suppliers): $e');
      setState(() {
        _errorMessage = 'Request timed out. Please check your server and try again.';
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
                'Total Due',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms),
              SizedBox(height: 16),
              // Total amount card
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'Total Due Amount',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'LKR ${_totalDue.toStringAsFixed(2)}',
                        style: GoogleFonts.poppins(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
              SizedBox(height: 24),
              Text(
                'Supplier Details',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms, delay: 400.ms),
              SizedBox(height: 8),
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
                                onPressed: () {
                                  _fetchTotalDue();
                                  _fetchSuppliers();
                                },
                                child: Text(
                                  'Retry',
                                  style: GoogleFonts.poppins(),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Expanded(
                          child: _suppliers.isEmpty
                              ? Center(
                                  child: Text(
                                    'No suppliers found',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: _suppliers.length,
                                  itemBuilder: (context, index) {
                                    final supplier = _suppliers[index];
                                    return Card(
                                      elevation: 2,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      margin: EdgeInsets.symmetric(vertical: 8),
                                      child: ListTile(
                                        contentPadding: EdgeInsets.all(16),
                                        title: Text(
                                          supplier['name'],
                                          style: GoogleFonts.poppins(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            SizedBox(height: 4),
                                            Text(
                                              'Total Due: LKR ${supplier['dueAmount'].toStringAsFixed(2)}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                            Text(
                                              'Email: ${supplier['email']}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                color: Colors.grey.shade600,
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
      pageBuilder: (context, animation, secondaryAnimation) => SingleSupplierViewPage(supplierId: supplier['_id']),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
      transitionDuration: Duration(milliseconds: 500),
    ),
  );
},
                                      ),
                                    ).animate().fadeIn(duration: 600.ms, delay: (200 * index + 600).ms);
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