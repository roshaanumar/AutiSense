import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class PredictionResultScreen extends StatefulWidget {
  final String childId;
  final String childName;
  final int ageMonths;

  const PredictionResultScreen({
    super.key,
    required this.childId,
    required this.childName,
    required this.ageMonths,
  });

  @override
  State<PredictionResultScreen> createState() =>
      _PredictionResultScreenState();
}

class _PredictionResultScreenState extends State<PredictionResultScreen> {
  static const String baseUrl =
      'https://autisense-api-roshaan.onrender.com';
  static const Color primaryPurple = Color(0xFF6B38D4);
  static const Color backgroundColor = Color(0xFFF7F9FB);
  static const Color darkText = Color(0xFF30204F);
  static const Color secondaryText = Color(0xFF716785);
  static const String disclaimerText =
      'This is a screening aid, not a medical diagnosis.';

  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _result;

  Future<void> _runScreening() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Please log in again.');
      }

      final token = await user.getIdToken();

      final response = await http.post(
        Uri.parse('$baseUrl/children/${widget.childId}/screen'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 60));

      final dynamic data = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final message = data is Map ? data['detail']?.toString() : null;
        throw Exception(
          message ?? 'Screening failed (${response.statusCode}).',
        );
      }

      if (!mounted) return;
      setState(() {
        _result = Map<String, dynamic>.from(data as Map);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Widget _infoCard(IconData icon, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryPurple, size: 25),
          const SizedBox(height: 13),
          Text(
            title,
            style: const TextStyle(color: secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: darkText,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prediction =
        _result?['prediction']?.toString() ?? 'Not run yet';
    final probability =
        _result?['probability']?.toString() ?? 'Pending';
    final threshold =
        _result?['threshold']?.toString() ?? 'Pending';

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        foregroundColor: darkText,
        title: const Text(
          'Screening Results',
          style: TextStyle(
            color: darkText,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.childName,
                style: const TextStyle(
                  color: darkText,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${widget.ageMonths} months old',
                style: const TextStyle(
                  color: secondaryText,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: primaryPurple,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SCREENING PREDICTION',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      prediction,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _infoCard(
                      Icons.analytics_outlined,
                      'Probability',
                      probability,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _infoCard(
                      Icons.speed_rounded,
                      'Threshold',
                      threshold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _runScreening,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: _loading
                      ? const CircularProgressIndicator(
                          color: Colors.white,
                        )
                      : const Text('Get screening result'),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEE8FC),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Important Information',
                      style: TextStyle(
                        color: darkText,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      disclaimerText,
                      style: const TextStyle(
                        color: secondaryText,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to My Children'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
