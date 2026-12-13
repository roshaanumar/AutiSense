import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'add_child_screen.dart';
import 'edit_child_screen.dart';
import '../summary/summary_screen.dart';

class ChildListScreen extends StatefulWidget {
  const ChildListScreen({super.key});

  @override
  State<ChildListScreen> createState() => _ChildListScreenState();
}

class _ChildListScreenState extends State<ChildListScreen> {
  static const String baseUrl =
      'https://autisense-api-roshaan.onrender.com';

  static const Color primary = Color(0xFF6B38D4);
  static const Color background = Color(0xFFF7F9FB);

  List<Map<String, dynamic>> _children = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadChildren();
  }

  Future<void> _loadChildren() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please log in again.');
      }

      final token = await user.getIdToken();

      if (token == null || token.isEmpty) {
        throw Exception('Unable to get authentication token.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/children/'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 60));

      final dynamic data = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final message = data is Map
            ? data['detail']?.toString()
            : null;

        throw Exception(
          message ?? 'Failed to load children (${response.statusCode}).',
        );
      }

      final dynamic records =
          data is List ? data : (data is Map ? data['children'] : null);

      if (records is! List) {
        throw Exception('Unexpected child list response format.');
      }

      final children = records
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        _children = children;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openAddChild() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddChildScreen(),
      ),
    );

    if (mounted) {
      await _loadChildren();
    }
  }

  Future<void> _openEditChild(Map<String, dynamic> child) async {
    final id = (child['id'] ?? child['child_id'])?.toString();

    if (id == null || id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This profile has no child ID.'),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditChildScreen(
          childId: id,
          childName: child['name']?.toString() ?? '',
          childAge: int.tryParse(
                child['age_years']?.toString() ?? '',
              ) ??
              0,
          developmentalHistory:
              child['developmental_history']?.toString() ?? '',
        ),
      ),
    );

    if (mounted) {
      await _loadChildren();
    }
  }

  void _openSummary(Map<String, dynamic> child) {
    final id = (child['id'] ?? child['child_id'])?.toString();
    if (id == null || id.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SummaryScreen(
          childId: id,
          childName: child['name']?.toString() ?? '',
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: primary),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: primary,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadChildren,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_children.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.child_care, size: 72, color: primary),
            SizedBox(height: 16),
            Text(
              'No child profiles yet',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text('Add your first child to get started.'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadChildren,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _children.length,
        itemBuilder: (context, index) {
          final child = _children[index];
          final name = child['name']?.toString() ?? 'Unnamed child';
          final age = child['age_years']?.toString() ?? 'Unknown';

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE9DDFF),
                child: Icon(Icons.child_care, color: primary),
              ),
              title: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('Age: $age years'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.assessment_outlined, color: primary),
                    tooltip: 'View summary',
                    onPressed: () => _openSummary(child),
                  ),
                  const Icon(Icons.edit_outlined, color: primary),
                ],
              ),
              onTap: () => _openEditChild(child),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('My Children'),
        backgroundColor: Colors.white,
        foregroundColor: primary,
        actions: [
          IconButton(
            onPressed: _loadChildren,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh profiles',
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddChild,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Child'),
      ),
    );
  }
}