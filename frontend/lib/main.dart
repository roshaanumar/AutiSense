
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'screens/register_screen.dart';
import 'screens/login_screen.dart';
import 'screens/child_list_screen.dart';
import 'emotion_mirror/consent_gate.dart';
import 'emotion_mirror/emotion_mirror_screen.dart';

const Color primaryPurple = Color(0xFF6B38D4);
const Color pageBackground = Color(0xFFF7F9FB);
const Color darkText = Color(0xFF242033);
const Color mutedText = Color(0xFF777386);
const Color softPurple = Color(0xFFF1EBFF);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const AutiSenseApp());
}

class AutiSenseApp extends StatelessWidget {
  const AutiSenseApp({super.key});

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
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  color: primaryPurple,
                ),
              ),
            );
          }

          if (snapshot.data != null) {
            return const DashboardScreen();
          }

          return const WelcomeScreen();
        },
      ),
    );
  }
}

// --------------------------------------------------
// WELCOME SCREEN - SHOWN WHEN PARENT IS LOGGED OUT
// --------------------------------------------------

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const AppLogo(),
              const SizedBox(height: 35),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF7547DC),
                      Color(0xFF5125B5),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WELCOME TO AUTISENSE',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 18),
                    Text(
                      'Supporting every\nlittle milestone.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        height: 1.3,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'A supportive space for parents to '
                      'understand their child\'s development.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                    SizedBox(height: 18),
                    Row(
                      children: [
                        Icon(
                          Icons.favorite_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                        SizedBox(width: 8),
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

              const SizedBox(height: 30),

              const Text(
                'Get Started',
                style: TextStyle(
                  color: darkText,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Sign in or create your parent account.',
                style: TextStyle(
                  color: mutedText,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Parent Login'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryPurple,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RegisterScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Create Parent Account'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryPurple,
                    side: const BorderSide(color: primaryPurple),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 35),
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
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// DASHBOARD - SHOWN AFTER SUCCESSFUL LOGIN
// --------------------------------------------------

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  void _openChildren({bool history = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ChildListScreen(),
      ),
    ).then((_) {
      if (mounted) {
        setState(() => _selectedIndex = 0);
      }
    });

    if (history) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Select a child, then choose Screening History.',
          ),
        ),
      );
    }
  }

  Future<void> _openEmotionMirror() async {
    final ok = await askCameraConsent(context);
    if (!ok || !mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CameraTestPage(),
      ),
    );
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logout failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _homeContent(),
      const ChildListScreen(),
      const ChildListScreen(),
      _profileContent(),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          if (index == 1) {
            _openChildren();
          } else if (index == 2) {
            _openChildren(history: true);
          } else {
            setState(() => _selectedIndex = index);
          }
        },
        backgroundColor: Colors.white,
        indicatorColor: softPurple,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.child_care_outlined),
            selectedIcon: Icon(Icons.child_care_rounded),
            label: 'Children',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _homeContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppLogo(),
              const Spacer(),
              Container(
                height: 43,
                width: 43,
                decoration: const BoxDecoration(
                  color: softPurple,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: primaryPurple,
                ),
              ),
            ],
          ),

          const SizedBox(height: 27),

          Text(
            'Hello, Parent!',
            style: const TextStyle(
              color: darkText,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Let\'s support every little milestone.',
            style: TextStyle(
              color: mutedText,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 22),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              color: softPurple,
              borderRadius: BorderRadius.circular(23),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Every child grows\nin their own way.',
                        style: TextStyle(
                          color: darkText,
                          fontSize: 20,
                          height: 1.35,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Explore milestones and keep track '
                        'of your child\'s development.',
                        style: TextStyle(
                          color: mutedText,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 15),
                      ElevatedButton(
                        onPressed: () => _openChildren(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryPurple,
                          foregroundColor: Colors.white,
                          elevation: 0,
                        ),
                        child: const Text('Get Started'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.family_restroom_rounded,
                  color: primaryPurple,
                  size: 75,
                ),
              ],
            ),
          ),

          const SizedBox(height: 27),

          const Text(
            'Explore AutiSense',
            style: TextStyle(
              color: darkText,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _featureCard(
                  icon: Icons.child_care_rounded,
                  title: 'My Children',
                  subtitle: 'Manage profiles',
                  onTap: () => _openChildren(),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: _featureCard(
                  icon: Icons.assignment_outlined,
                  title: 'Questionnaire',
                  subtitle: 'Complete screening',
                  onTap: () => _openChildren(),
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          Row(
            children: [
              Expanded(
                child: _featureCard(
                  icon: Icons.history_rounded,
                  title: 'Screening History',
                  subtitle: 'View past results',
                  onTap: () => _openChildren(history: true),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: _featureCard(
                  icon: Icons.favorite_outline_rounded,
                  title: 'Child Support',
                  subtitle: 'A supportive space',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Explore your child profile and milestones.',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          Row(
            children: [
              Expanded(
                child: _featureCard(
                  icon: Icons.face_rounded,
                  title: 'Emotion Mirror',
                  subtitle: 'Expression test',
                  onTap: _openEmotionMirror,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(child: SizedBox()),
            ],
          ),

          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFEDEAF4)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  color: primaryPurple,
                  size: 24,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your privacy matters',
                        style: TextStyle(
                          color: darkText,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Your family\'s information is handled '
                        'with care.',
                        style: TextStyle(
                          color: mutedText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          height: 132,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: const Color(0xFFEDEAF4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: primaryPurple,
                size: 27,
              ),
              const SizedBox(height: 11),
              Text(
                title,
                style: const TextStyle(
                  color: darkText,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: mutedText,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileContent() {
    final user = FirebaseAuth.instance.currentUser;

    return Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 15),
          const Text(
            'My Profile',
            style: TextStyle(
              color: darkText,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 25),

          Center(
            child: Container(
              height: 85,
              width: 85,
              decoration: const BoxDecoration(
                color: softPurple,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_rounded,
                color: primaryPurple,
                size: 48,
              ),
            ),
          ),

          const SizedBox(height: 20),

          Center(
            child: Text(
              user?.email ?? 'Parent Account',
              style: const TextStyle(
                color: darkText,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(height: 30),

          ListTile(
            leading: const Icon(
              Icons.child_care_rounded,
              color: primaryPurple,
            ),
            title: const Text('My Children'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _openChildren(),
          ),

          const Divider(),

          ListTile(
            leading: const Icon(
              Icons.logout_rounded,
              color: primaryPurple,
            ),
            title: const Text('Logout'),
            onTap: _logout,
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// REUSABLE APP LOGO
// --------------------------------------------------

class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 45,
          width: 45,
          decoration: BoxDecoration(
            color: softPurple,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.child_care_rounded,
            color: primaryPurple,
            size: 29,
          ),
        ),
        const SizedBox(width: 11),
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
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }
}