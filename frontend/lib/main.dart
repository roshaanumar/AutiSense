
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import 'firebase_options.dart';
import 'screens/register_screen.dart';
import 'screens/login_screen.dart';
import 'screens/child_list_screen.dart';
import 'emotion_mirror/emotion_mirror_screen.dart';
import 'emotion_mirror/consent_gate.dart';

const Color primaryPurple = Color(0xFF6B38D4);
const Color pageBackground = Color(0xFFF7F9FB);
const Color darkText = Color(0xFF242033);
const Color mutedText = Color(0xFF777386);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const AutiSenseApp());
}

class AutiSenseApp extends StatelessWidget {
  const AutiSenseApp({super.key});

  Future<Map<String, dynamic>> fetchBackendMessage() async {
    final response = await http.get(
      Uri.parse('https://autisense-api-roshaan.onrender.com/'),
    );

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<String> fetchFirebaseStatus() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('test_connection')
        .get();

    if (snapshot.docs.isNotEmpty) {
      return snapshot.docs.first['status'];
    }

    return 'No data found';
  }

  Future<void> logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logged out successfully!'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logout failed: $e')),
      );
    }
  }

  void openChildList(BuildContext context) {
    if (FirebaseAuth.instance.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in first to view child profiles.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChildListScreen(),
      ),
    );
  }

  Widget statusCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEDEAF4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: primaryPurple, size: 23),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: mutedText,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: darkText,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget actionButton({
    required String title,
    required IconData icon,
    required VoidCallback onPressed,
    bool primary = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 21),
        label: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor:
              primary ? primaryPurple : Colors.white,
          foregroundColor:
              primary ? Colors.white : primaryPurple,
          elevation: 0,
          side: primary
              ? BorderSide.none
              : const BorderSide(color: Color(0xFFE7E0F5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AutiSense',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: pageBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryPurple,
        ),
        fontFamily: 'Manrope',
      ),
      home: Scaffold(
        body: SafeArea(
          child: FutureBuilder<List<dynamic>>(
            future: Future.wait([
              fetchBackendMessage(),
              fetchFirebaseStatus(),
            ]),
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: primaryPurple,
                  ),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Unable to load connection status.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final backendMessage =
                  snapshot.data![0]['message']?.toString() ??
                      'Connected';

              final firebaseStatus =
                  snapshot.data![1].toString();

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top heading
                    Row(
                      children: [
                        Container(
                          height: 46,
                          width: 46,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE5FC),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.child_care_rounded,
                            color: primaryPurple,
                            size: 29,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AutiSense',
                              style: TextStyle(
                                color: darkText,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Child Development Support',
                              style: TextStyle(
                                color: mutedText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // Welcome banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF7547DC),
                            Color(0xFF5125B5),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: const Text(
                              'WELCOME TO AUTISENSE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Supporting every\nlittle milestone.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              height: 1.3,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'A supportive space for parents to '
                            'understand their child’s development.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 13,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Row(
                            children: [
                              Icon(
                                Icons.favorite_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'Safe, supportive and parent-focused',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 26),

                    // Connection status
                    const Text(
                      'System Status',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 13),

                    Row(
                      children: [
                        statusCard(
                          icon: Icons.cloud_done_outlined,
                          title: 'Backend',
                          value: backendMessage,
                        ),
                        const SizedBox(width: 12),
                        statusCard(
                          icon: Icons.local_fire_department_outlined,
                          title: 'Firebase',
                          value: firebaseStatus,
                        ),
                      ],
                    ),

                    const SizedBox(height: 27),

                    // Parent actions
                    const Text(
                      'Get Started',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Choose an option to continue.',
                      style: TextStyle(
                        color: mutedText,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 16),

                    actionButton(
                      title: 'Parent Registration',
                      icon: Icons.person_add_alt_1_rounded,
                      primary: true,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const RegisterScreen(),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 12),

                    actionButton(
                      title: 'Parent Login',
                      icon: Icons.login_rounded,
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const LoginScreen(),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 12),

                    actionButton(
                      title: 'My Children',
                      icon: Icons.child_friendly_rounded,
                      onPressed: () => openChildList(context),
                    ),

                    const SizedBox(height: 12),

                    actionButton(
                      title: 'Logout',
                      icon: Icons.logout_rounded,
                      onPressed: () => logout(context),
                    ),

                    const SizedBox(height: 24),

                    const Center(
                      child: Text(
                        'AutiSense • Supporting parents, every step.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: mutedText,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final ok = await askCameraConsent(context);
                          if (!ok || !context.mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const CameraTestPage(),
                            ),
                          );
                        },
                        child: const Text('Open Emotion Mirror test'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
