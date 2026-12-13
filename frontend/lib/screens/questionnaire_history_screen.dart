import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class QuestionnaireHistoryScreen extends StatefulWidget {
  final String childId;
  final String childName;

  const QuestionnaireHistoryScreen({
    super.key,
    required this.childId,
    required this.childName,
  });

  @override
  State<QuestionnaireHistoryScreen> createState() =>
      _QuestionnaireHistoryScreenState();
}

class _QuestionnaireHistoryScreenState
    extends State<QuestionnaireHistoryScreen> {
  static const String baseUrl =
      'https://autisense-api-roshaan.onrender.com';

  static const Color primary = Color(0xFF6B38D4);
  static const Color background = Color(0xFFF7F9FB);

  List<Map<String, dynamic>> _submissions = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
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
        Uri.parse('$baseUrl/children/${widget.childId}/responses'),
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
          message ?? 'Failed to load history (${response.statusCode}).',
        );
      }

      // The updated API may return the records as a list directly,
      // or wrap them in a response object.
      dynamic records;

      if (data is List) {
        records = data;
      } else if (data is Map) {
        records = data['submissions'] ??
            data['history'] ??
            data['data'];

        // Also support an API response containing one submission
        // with its answers directly under "responses".
        if (records == null && data['responses'] is List) {
          final responseItems = data['responses'] as List;
          if (responseItems.isNotEmpty &&
              responseItems.first is Map &&
              (responseItems.first as Map).containsKey('question_id')) {
            records = [data];
          } else {
            records = responseItems;
          }
        }
      }

      if (records is! List) {
        throw Exception(
          'Unexpected questionnaire history response. '
          'Please share the API response with Roshaan.',
        );
      }

      final submissions = records
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        _submissions = submissions;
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

  String _formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return value.toString();

    final localDate = date.toLocal();

    return '${localDate.day}/${localDate.month}/${localDate.year} '
        '${localDate.hour.toString().padLeft(2, '0')}:'
        '${localDate.minute.toString().padLeft(2, '0')}';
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
                onPressed: _loadHistory,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_submissions.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history,
                size: 72,
                color: primary,
              ),
              SizedBox(height: 16),
              Text(
                'No questionnaire history yet',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Submitted questionnaires will appear here.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _submissions.length,
        itemBuilder: (context, index) {
          final submission = _submissions[index];

          final age = submission['age_months']?.toString() ?? 'N/A';
          final version =
              submission['questionnaire_version']?.toString() ?? 'N/A';
          final date = _formatDate(submission['submitted_at']);

          final responses = submission['responses'];
          final answerCount =
              responses is List ? responses.length : 0;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE9DDFF),
                child: Icon(
                  Icons.assignment_outlined,
                  color: primary,
                ),
              ),
              title: Text(
                'Q-CHAT-10 Submission ${index + 1}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Date: $date\n'
                  'Age: $age months\n'
                  'Version: $version\n'
                  'Answers: $answerCount',
                ),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                color: primary,
                size: 18,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QuestionnaireSubmissionDetailScreen(
                      submission: submission,
                      formatDate: _formatDate,
                    ),
                  ),
                );
              },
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
        title: const Text('Questionnaire History'),
        backgroundColor: Colors.white,
        foregroundColor: primary,
        actions: [
          IconButton(
            onPressed: _loadHistory,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh history',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Text(
              'Previous questionnaires for ${widget.childName}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}

class QuestionnaireSubmissionDetailScreen extends StatelessWidget {
  final Map<String, dynamic> submission;
  final String Function(dynamic) formatDate;

  const QuestionnaireSubmissionDetailScreen({
    super.key,
    required this.submission,
    required this.formatDate,
  });

  static const Color primary = Color(0xFF6B38D4);

  @override
  Widget build(BuildContext context) {
    final responses = submission['responses'];

    final answerList = responses is List
        ? responses.whereType<Map>().toList()
        : <Map>[];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      appBar: AppBar(
        title: const Text('Submitted Answers'),
        backgroundColor: Colors.white,
        foregroundColor: primary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Submission Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Child ID: ${submission['child_id'] ?? 'N/A'}',
                  ),
                  Text(
                    'Age: ${submission['age_months'] ?? 'N/A'} months',
                  ),
                  Text(
                    'Version: ${submission['questionnaire_version'] ?? 'N/A'}',
                  ),
                  Text(
                    'Date: ${formatDate(submission['submitted_at'])}',
                  ),
                  Text(
                    'Status: ${submission['status'] ?? 'N/A'}',
                  ),
                  Text(
                    'Submission ID: ${submission['submission_id'] ?? 'N/A'}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Questionnaire Answers',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (answerList.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No answers found in this submission.'),
              ),
            ),
          ...answerList.map((answer) {
            final questionId =
                answer['question_id']?.toString() ?? 'Question';
            final selectedAnswer =
                answer['answer']?.toString() ?? 'N/A';

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(
                  questionId,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text('Selected answer: $selectedAnswer'),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE9DDFF),
                  child: Icon(
                    Icons.check,
                    color: primary,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
