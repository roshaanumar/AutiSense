
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class AddChildScreen extends StatefulWidget {
  const AddChildScreen({super.key});

  @override
  State<AddChildScreen> createState() => _AddChildScreenState();
}

class _AddChildScreenState extends State<AddChildScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _historyController = TextEditingController();

  bool _isLoading = false;

  static const String baseUrl =
      'https://autisense-api-roshaan.onrender.com';

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _historyController.dispose();
    super.dispose();
  }

  Future<void> _saveChild() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in again.'),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final token = await user.getIdToken();

      if (token == null || token.isEmpty) {
        throw Exception('Unable to get Firebase authentication token.');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/children/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': _nameController.text.trim(),
          'age_months': int.parse(_ageController.text.trim()),
          'developmental_history':
              _historyController.text.trim(),
        }),
      ).timeout(const Duration(seconds: 60));

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        if (!mounted) return;

        final childData = responseData is Map
            ? responseData['child']
            : null;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Child profile created successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(
          context,
          childData is Map
              ? Map<String, dynamic>.from(childData)
              : null,
        );
      } else {
        final errorMessage = responseData is Map
            ? responseData['detail']?.toString() ??
                responseData['message']?.toString() ??
                'Failed to create child profile.'
            : 'Failed to create child profile.';

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Child'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Child Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter child name';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _ageController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Child Age (Months)',
                  hintText: 'Enter age from 12 to 36 months',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter child age';
                  }

                  final age = int.tryParse(value.trim());

                  if (age == null || age < 12 || age > 36) {
                    return 'Age must be between 12 and 36 months';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _historyController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Developmental History (Optional)',
                  hintText: 'Enter developmental history',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveChild,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(15),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(
                          color: Colors.white,
                        )
                      : const Text('Save Child'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
