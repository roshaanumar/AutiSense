
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class QuestionnaireScreen extends StatefulWidget {
  final String childId;
  final String childName;
  final int ageMonths;

  const QuestionnaireScreen({
    super.key,
    required this.childId,
    required this.childName,
    required this.ageMonths,
  });

  @override
  State<QuestionnaireScreen> createState() =>
      _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends State<QuestionnaireScreen> {
  static const Color primaryColor = Color(0xFF6B38D4);
  static const Color backgroundColor = Color(0xFFF7F9FB);

  static const String baseUrl =
      'https://autisense-api-roshaan.onrender.com';

  int currentQuestion = 0;
  bool isSubmitting = false;

  final List<String?> answers = List<String?>.filled(10, null);

  // Questions and their individual answer descriptions.
  // Answer letters A-E are sent to the backend.

  final List<Map<String, dynamic>> questions = [
    {
      'question':
          'Does your child look at you when you call his/her name?',
      'options': [
        'Always',
        'Usually',
        'Sometimes',
        'Rarely',
        'Never',
      ],
    },
    {
      'question':
          'How easy is it for you to get eye contact with your child?',
      'options': [
        'Very easy',
        'Quite easy',
        'Quite difficult',
        'Very difficult',
        'Impossible',
      ],
    },
    {
      'question':
          'Does your child point to indicate that s/he wants something? (e.g. a toy that is out of reach)',
      'options': [
        'Many times a day',
        'A few times a day',
        'A few times a week',
        'Less than once a week',
        'Never',
      ],
    },
    {
      'question':
          'Does your child point to share interest with you? (e.g. pointing at an interesting sight)',
      'options': [
        'Many times a day',
        'A few times a day',
        'A few times a week',
        'Less than once a week',
        'Never',
      ],
    },
    {
      'question':
          'Does your child pretend? (e.g. care for dolls, talk on a toy phone)',
      'options': [
        'Many times a day',
        'A few times a day',
        'A few times a week',
        'Less than once a week',
        'Never',
      ],
    },
    {
      'question':
          'Does your child follow where you’re looking?',
      'options': [
        'Many times a day',
        'A few times a day',
        'A few times a week',
        'Less than once a week',
        'Never',
      ],
    },
    {
      'question':
          'If you or someone else in the family is visibly upset, does your child show signs of wanting to comfort them? (e.g. stroking hair, hugging them)',
      'options': [
        'Always',
        'Usually',
        'Sometimes',
        'Rarely',
        'Never',
      ],
    },
    {
      'question':
          'Would you describe your child’s first words as:',
      'options': [
        'Very typical',
        'Quite typical',
        'Slightly unusual',
        'Very unusual',
        'My child doesn’t speak',
      ],
    },
    {
      'question':
          'Does your child use simple gestures? (e.g. wave goodbye)',
      'options': [
        'Many times a day',
        'A few times a day',
        'A few times a week',
        'Less than once a week',
        'Never',
      ],
    },
    {
      'question':
          'Does your child stare at nothing with no apparent purpose?',
      'options': [
        'Many times a day',
        'A few times a day',
        'A few times a week',
        'Less than once a week',
        'Never',
      ],
    },
  ];

  String getOptionLetter(int index) {
    return String.fromCharCode(65 + index);
  }

  Future<void> submitQuestionnaire() async {
    if (answers.any((answer) => answer == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please answer all 10 questions.'),
        ),
      );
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
      isSubmitting = true;
    });

    try {
      final token = await user.getIdToken();

      final response = await http.post(
        Uri.parse('$baseUrl/questionnaires/submit'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'child_id': widget.childId,
          'age_months': widget.ageMonths,
          'questionnaire_version': '1.0.0',
          'responses': List.generate(
            10,
            (index) => {
              'question_id': 'Q${index + 1}',
              'answer': answers[index],
            },
          ),
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200 ||
          response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Questionnaire submitted successfully!',
            ),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Submission failed (${response.statusCode}): ${response.body}',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error submitting questionnaire: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  void nextQuestion() {
    if (answers[currentQuestion] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an answer first.'),
        ),
      );
      return;
    }

    if (currentQuestion < 9) {
      setState(() {
        currentQuestion++;
      });
    }
  }

  void previousQuestion() {
    if (currentQuestion > 0) {
      setState(() {
        currentQuestion--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (currentQuestion + 1) / 10;

    final currentQuestionData = questions[currentQuestion];

    final questionText =
        currentQuestionData['question'] as String;

    final questionOptions =
        currentQuestionData['options'] as List<String>;

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        title: const Text('Child Questionnaire'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.childName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      'Age: ${widget.ageMonths} months',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),

                    const SizedBox(height: 25),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Question ${currentQuestion + 1} of 10',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        Text(
                          '${(progress * 100).toInt()}%',
                          style: const TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Colors.grey.shade300,
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(10),
                    ),

                    const SizedBox(height: 30),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),

                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),

                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Please answer the following question:',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),

                          const SizedBox(height: 15),

                          Text(
                            questionText,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    const Text(
                      'Select your answer',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    RadioGroup<String>(
                      groupValue: answers[currentQuestion],

                      onChanged: (value) {
                        setState(() {
                          answers[currentQuestion] = value;
                        });
                      },

                      child: Column(
                        children: List.generate(
                          questionOptions.length,
                          (index) {
                            final letter = getOptionLetter(index);
                            final description =
                                questionOptions[index];

                            final isSelected =
                                answers[currentQuestion] == letter;

                            return Container(
                              margin: const EdgeInsets.only(
                                bottom: 10,
                              ),

                              decoration: BoxDecoration(
                                color: isSelected
                                    ? primaryColor.withValues(
                                        alpha: 0.10,
                                      )
                                    : Colors.white,

                                borderRadius:
                                    BorderRadius.circular(12),

                                border: Border.all(
                                  color: isSelected
                                      ? primaryColor
                                      : Colors.grey.shade300,
                                ),
                              ),

                              child: RadioListTile<String>(
                                value: letter,

                                activeColor: primaryColor,

                                contentPadding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),

                                title: Text(
                                  '$letter — $description',
                                  style: TextStyle(
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.all(16),

              decoration: const BoxDecoration(
                color: Colors.white,
              ),

              child: Row(
                children: [
                  if (currentQuestion > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: previousQuestion,
                        child: const Text('Previous'),
                      ),
                    ),

                  if (currentQuestion > 0)
                    const SizedBox(width: 12),

                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                      ),

                      onPressed: isSubmitting
                          ? null
                          : currentQuestion == 9
                              ? submitQuestionnaire
                              : nextQuestion,

                      child: isSubmitting
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                          : Text(
                              currentQuestion == 9
                                  ? 'Submit Questionnaire'
                                  : 'Next',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
