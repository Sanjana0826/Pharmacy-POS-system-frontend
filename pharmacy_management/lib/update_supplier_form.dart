import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;

class UpdateSupplierForm extends StatefulWidget {
  final String supplierId;
  final Map<String, dynamic> supplierData;
  final VoidCallback onSupplierUpdated;

  const UpdateSupplierForm({
    required this.supplierId,
    required this.supplierData,
    required this.onSupplierUpdated,
  });

  @override
  _UpdateSupplierFormState createState() => _UpdateSupplierFormState();
}

class _UpdateSupplierFormState extends State<UpdateSupplierForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _contactNumberController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  bool _isSubmitting = false;

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  @override
  void initState() {
    super.initState();
    // Pre-populate fields with supplier data
    _nameController.text = widget.supplierData['name'] ?? '';
    _emailController.text = widget.supplierData['email'] ?? '';
    _contactNumberController.text = widget.supplierData['contactNumber'] ?? '';
    _addressController.text = widget.supplierData['address'] ?? '';
  }

  Future<void> _updateSupplier() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final body = {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'contactNumber': _contactNumberController.text.trim(),
        'address': _addressController.text.trim(),
      };

      debugPrint('updateSupplier: Sending request - url: $_apiBaseUrl/distributors/${widget.supplierId}, body: $body');

      final response = await http.put(
        Uri.parse('$_apiBaseUrl/distributors/${widget.supplierId}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(Duration(seconds: 10));

      debugPrint('updateSupplier: Response - statusCode: ${response.statusCode}, body: ${response.body}');

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Supplier updated successfully',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Theme.of(context).primaryColor,
          ),
        );
        Navigator.pop(context); // Close the modal
        widget.onSupplierUpdated(); // Refresh supplier details
      } else {
        final responseData = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to update supplier'}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } on TimeoutException catch (e) {
      debugPrint('updateSupplier: TimeoutException - ${e.message}');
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
      debugPrint('updateSupplier: SocketException - ${e.message}');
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
      debugPrint('updateSupplier: Unexpected error - $e');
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
                'Update Supplier',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms),
              SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Supplier Name',
                  prefixIcon: Icon(Icons.business, color: Theme.of(context).primaryColor),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter supplier name';
                  }
                  return null;
                },
              ).animate().fadeIn(duration: 600.ms, delay: 200.ms),
              SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email, color: Theme.of(context).primaryColor),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter email';
                  }
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ).animate().fadeIn(duration: 600.ms, delay: 400.ms),
              SizedBox(height: 16),
              TextFormField(
                controller: _contactNumberController,
                decoration: InputDecoration(
                  labelText: 'Contact Number (Optional)',
                  prefixIcon: Icon(Icons.phone, color: Theme.of(context).primaryColor),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  if (!RegExp(r'^\+?[\d\s-]{7,15}$').hasMatch(value)) {
                    return 'Please enter a valid phone number';
                  }
                  return null;
                },
              ).animate().fadeIn(duration: 600.ms, delay: 600.ms),
              SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                decoration: InputDecoration(
                  labelText: 'Address (Optional)',
                  prefixIcon: Icon(Icons.location_on, color: Theme.of(context).primaryColor),
                ),
                maxLines: 2,
              ).animate().fadeIn(duration: 600.ms, delay: 800.ms),
              SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _updateSupplier,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                child: _isSubmitting
                    ? CircularProgressIndicator(color: Colors.white)
                    : Text(
                        'Update Supplier',
                        style: GoogleFonts.poppins(fontSize: 12),
                      ),
              ).animate().fadeIn(duration: 600.ms, delay: 1000.ms),
              SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _contactNumberController.dispose();
    _addressController.dispose();
    super.dispose();
  }
}