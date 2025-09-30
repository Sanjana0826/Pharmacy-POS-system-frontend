import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'add_supplier_screen.dart';
import 'invoices_screen.dart';
import 'total_due_screen.dart';
import 'bottom_nav_bar.dart';
import 'single_supplier_view_page.dart';
import 'payments_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _filteredSuppliers = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  @override
  void initState() {
    super.initState();
    _fetchSuppliers();
  }

  Future<void> _fetchSuppliers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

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
                'email': item['email'].toString(),
                'contactNumber': item['contactNumber']?.toString() ?? 'N/A',
                'address': item['address']?.toString() ?? 'N/A',
              }).toList();
          _filteredSuppliers = _suppliers; // Initialize filtered list
          _isLoading = false;
        });
      } else {
        final responseData = jsonDecode(response.body);
        setState(() {
          _errorMessage = 'Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to fetch suppliers'}';
          _isLoading = false;
        });
      }
    } on TimeoutException catch (e) {
      print('TimeoutException: $e');
      setState(() {
        _errorMessage = 'Request timed out. Please check your server and try again.';
        _isLoading = false;
      });
    } on SocketException catch (e) {
      print('SocketException: $e');
      setState(() {
        _errorMessage = 'Network error: Unable to reach server. Check your connection or server IP.';
        _isLoading = false;
      });
    } catch (e) {
      print('Unexpected error: $e');
      setState(() {
        _errorMessage = 'Unexpected error: $e. Please try again.';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _filteredSuppliers = _suppliers.where((supplier) {
        return supplier['name'].toLowerCase().contains(query.toLowerCase());
      }).toList();
    });
  }

  void _onNavItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    if (index == 1) {
      Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => AddSupplierScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: Duration(milliseconds: 500),
        ),
      );
    } else if (index == 2) {
      Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => PaymentsScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: Duration(milliseconds: 500),
        ),
      );
    } else if (index == 3) {
      Navigator.of(context).push(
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
                'Suppliers',
                style: GoogleFonts.poppins(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms),
              SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  labelText: 'Search suppliers by name',
                  prefixIcon: Icon(Icons.search, color: Theme.of(context).primaryColor),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  labelStyle: GoogleFonts.poppins(
                    color: Colors.grey.shade600,
                  ),
                ),
                style: GoogleFonts.poppins(),
                onChanged: _onSearchChanged,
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
                                onPressed: _fetchSuppliers,
                                child: Text(
                                  'Retry',
                                  style: GoogleFonts.poppins(),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Expanded(
                          child: _filteredSuppliers.isEmpty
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
                                  itemCount: _filteredSuppliers.length,
                                  itemBuilder: (context, index) {
                                    final supplier = _filteredSuppliers[index];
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
                                              'Email: ${supplier['email']}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 14,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                            Text(
                                              'Contact: ${supplier['contactNumber']}',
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
                                              pageBuilder: (context, animation, secondaryAnimation) =>
                                                  SingleSupplierViewPage(supplierId: supplier['_id']),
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