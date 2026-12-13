
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class EditChildScreen extends StatefulWidget {
  final String childId;
  final String childName;
  final int childAge;
  final String developmentalHistory;

  const EditChildScreen({
    super.key,
    required this.childId,
    required this.childName,
    required this.childAge,
    required this.developmentalHistory,
  });

  @override
  State<EditChildScreen> createState() => _EditChildScreenState();
}

class _EditChildScreenState extends State<EditChildScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _historyController;

  bool _isLoading = false;

  static const String baseUrl =
      'https://autisense-api-roshaan.onrender.com';

  static const primary = Color(0xFF6B38D4);
  static const background = Color(0xFFF7F9FB);
  static const fieldColor = Color(0xFFF2F4F6);
  static const darkText = Color(0xFF191C1E);
  static const mutedText = Color(0xFF494454);

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.childName);
    _ageController = TextEditingController(
      text: widget.childAge.toString(),
    );
    _historyController = TextEditingController(
      text: widget.developmentalHistory,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _historyController.dispose();
    super.dispose();
  }

  InputDecoration fieldDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: primary),
      filled: true,
      fillColor: fieldColor,
      labelStyle: const TextStyle(color: mutedText),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
    );
  }

  Future<void> _updateChild() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please log in before updating a child.');
      }

      if (widget.childId.trim().isEmpty) {
        throw Exception('Child ID is missing.');
      }

      final token = await user.getIdToken();

      if (token == null || token.isEmpty) {
        throw Exception('Could not get Firebase authentication token.');
      }

      final response = await http
          .put(
            Uri.parse(
              '$baseUrl/children/${Uri.encodeComponent(widget.childId)}',
            ),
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
          )
          .timeout(const Duration(seconds: 60));

      if (response.statusCode != 200) {
        throw Exception(
          'Update failed (${response.statusCode}): ${response.body}',
        );
      }

      final updatedChild = jsonDecode(response.body);

      if (updatedChild is! Map<String, dynamic>) {
        throw Exception('Invalid response from the backend.');
      }

      if (!mounted) return;

      Navigator.pop(context, updatedChild);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: darkText,
        elevation: 0,
        title: const Text(
          'Edit Child Profile',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9DDFF),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_outlined, size: 18, color: primary),
                    SizedBox(width: 8),
                    Text(
                      'Child Profile',
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Edit child details',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Review and update your child’s profile information.',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: mutedText,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: const Color(0xFFE6E1E9),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Child information',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _nameController,
                      decoration: fieldDecoration(
                        label: 'Child Name',
                        icon: Icons.person_outline,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter child name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _ageController,
                      keyboardType: TextInputType.number,
                      decoration: fieldDecoration(
                        label: 'Child Age (Months)',
                        icon: Icons.cake_outlined,
                        hint: 'Enter age from 12 to 36 months',
                      ),
                      validator: (value) {
                        final age = int.tryParse(value?.trim() ?? '');

                        if (age == null || age < 12 || age > 36) {
                          return 'Age must be between 12 and 36 months';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _historyController,
                      maxLines: 4,
                      decoration: fieldDecoration(
                        label: 'Developmental History (Optional)',
                        icon: Icons.description_outlined,
                        hint: 'Enter developmental history',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _updateChild,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isLoading ? 'Updating...' : 'Update Child',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _isLoading
                      ? null
                      : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
