import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;

class UpdateInvoiceForm extends StatefulWidget {
  final String invoiceId;
  final Map<String, dynamic> invoiceData;
  final VoidCallback onInvoiceUpdated;

  const UpdateInvoiceForm({
    required this.invoiceId,
    required this.invoiceData,
    required this.onInvoiceUpdated,
  });

  @override
  _UpdateInvoiceFormState createState() => _UpdateInvoiceFormState();
}

class _UpdateInvoiceFormState extends State<UpdateInvoiceForm> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _invoiceNumberController = TextEditingController();
  List<Map<String, dynamic>> _products = [];
  bool _isSubmitting = false;
  XFile? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  DateTime? _selectedDate;

  // Backend API base URL
  static const String _apiBaseUrl = 'https://pharmacy-pos-app-9l4vd.ondigitalocean.app';

  @override
  void initState() {
    super.initState();
    // Pre-populate fields with invoice data
    _amountController.text = widget.invoiceData['amount'].toString();
    _invoiceNumberController.text = widget.invoiceData['invoiceNumber']?.toString() ?? '';
    _products = List<Map<String, dynamic>>.from(widget.invoiceData['products'].map((p) => {
          'name': p['name'].toString(),
          'quantity': p['quantity'],
          'price': p['price'].toDouble(),
        }));
    // Pre-populate selected date if available in invoiceData
    if (widget.invoiceData['createdAt'] != null) {
      _selectedDate = DateTime.parse(widget.invoiceData['createdAt'].toString());
    }
  }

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

  Future<void> _updateInvoice() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Use MultipartRequest to support image uploads
      final request = http.MultipartRequest(
        'PUT',
        Uri.parse('$_apiBaseUrl/invoices/${widget.invoiceId}'),
      );

      request.headers['Content-Type'] = 'multipart/form-data';
      request.fields['amount'] = _amountController.text.trim();
      request.fields['invoiceNumber'] = _invoiceNumberController.text.trim();
      request.fields['products'] = jsonEncode(_products); // Always encode as JSON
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
        debugPrint('updateInvoice: Added image to request - path: ${_selectedImage!.path}, name: ${_selectedImage!.name}');
      }

      debugPrint('updateInvoice: Sending request - url: $_apiBaseUrl/invoices/${widget.invoiceId}, fields: ${request.fields}, files: ${_selectedImage != null ? [_selectedImage!.name] : []}');

      final response = await request.send().timeout(Duration(seconds: 10));
      final responseBody = await response.stream.bytesToString();
      final responseData = jsonDecode(responseBody);

      debugPrint('updateInvoice: Response - statusCode: ${response.statusCode}, body: $responseBody');

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Invoice updated successfully',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Theme.of(context).primaryColor,
          ),
        );
        Navigator.pop(context); // Close the modal
        widget.onInvoiceUpdated(); // Refresh invoice details
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error ${response.statusCode}: ${responseData['message'] ?? 'Failed to update invoice'}',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } on TimeoutException catch (e) {
      debugPrint('updateInvoice: TimeoutException - ${e.message}');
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
      debugPrint('updateInvoice: SocketException - ${e.message}');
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
      debugPrint('updateInvoice: Unexpected error - $e');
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
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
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
                'Update Invoice',
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ).animate().fadeIn(duration: 600.ms),
              SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: 'Total Amount (LKR)',
                  prefixIcon: Icon(Icons.attach_money, color: Theme.of(context).primaryColor),
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter total amount';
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
                        _selectedImage == null ? 'Add/Replace Image' : 'Change Image',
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
                onPressed: _isSubmitting ? null : _updateInvoice,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                child: _isSubmitting
                    ? CircularProgressIndicator(color: Colors.white)
                    : Text(
                        'Update Invoice',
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
    _invoiceNumberController.dispose();
    super.dispose();
  }
}