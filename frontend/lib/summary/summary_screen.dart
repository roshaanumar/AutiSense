import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'questionnaire_labels.dart';

class SummaryScreen extends StatefulWidget {
  final String childId;
  final String childName;

  const SummaryScreen({
    super.key,
    required this.childId,
    required this.childName,
  });

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  static const String baseUrl = 'https://autisense-api-roshaan.onrender.com';
  static const Color primary = Color(0xFF6B38D4);

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _submissions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Please log in again.');

      final token = await user.getIdToken();

      final response = await http
          .get(
            Uri.parse('$baseUrl/children/${widget.childId}/responses'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 60));

      final dynamic data = jsonDecode(response.body);

      if (response.statusCode != 200) {
        final message = data is Map ? data['detail']?.toString() : null;
        throw Exception(
          message ?? 'Failed to load answers (${response.statusCode}).',
        );
      }

      final dynamic list = data is Map ? data['submissions'] : null;
      if (list is! List) {
        throw Exception('Unexpected response format.');
      }

      if (!mounted) return;
      setState(() {
        _submissions = list
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList();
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

  String _answerText(String questionId, String letter) {
    return questionAnswerLabels[questionId]?[letter] ??
        'Unknown answer ($letter)';
  }

  Widget _groupCard(
    String title,
    List<String> questionIds,
    Map<String, String> answers,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: primary,
              ),
            ),
            const SizedBox(height: 8),
            for (final q in questionIds)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  answers[q] == null
                      ? '$q: Not answered'
                      : '$q: ${_answerText(q, answers[q]!)}',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: primary));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    }

    if (_submissions.isEmpty) {
      return const Center(child: Text('No questionnaire saved yet.'));
    }

    // Uses the last submission in the list as the latest one.
    final latest = _submissions.last;
    final answers = <String, String>{};
    final responses = (latest['responses'] as List?) ?? [];
    for (final r in responses) {
      if (r is Map) {
        answers[r['question_id'].toString()] = r['answer'].toString();
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Submitted: ${latest['submitted_at'] ?? 'unknown'}'),
        const SizedBox(height: 12),
        for (final entry in questionGroups.entries)
          _groupCard(entry.key, entry.value, answers),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      appBar: AppBar(
        title: Text('Summary: ${widget.childName}'),
        backgroundColor: Colors.white,
        foregroundColor: primary,
      ),
      body: _buildBody(),
    );
  }
}
