import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/announcement_repository.dart';
import '../models/cics_program_category.dart';
import '../models/user_session.dart';
import 'login_portal_screen.dart';
import 'main_navigation_shell.dart';

// ============================================================================
// SESSION CONTROLLER (Connected to FirebaseAuth & Firestore)
// ============================================================================
class AppSessionController extends StatefulWidget {
  const AppSessionController({super.key});

  @override
  State<AppSessionController> createState() => _AppSessionControllerState();
}

class _AppSessionControllerState extends State<AppSessionController> {
  final AnnouncementRepository _repo = AnnouncementRepository();
  UserSession? _currentUser;
  bool _isRestoringSession = true;

  @override
  void initState() {
    super.initState();
    _restoreFirebaseSession();
  }

  Future<void> _restoreFirebaseSession() async {
    try {
      final firebaseUser = FirebaseAuth.instance.currentUser;
      final email = firebaseUser?.email?.trim().toLowerCase();

      if (email != null && email.endsWith('@neu.edu.ph')) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(email)
            .get();
        final data = doc.data();

        final isAdmin = data?['role'] == 'admin' ||
            email.startsWith('admin') ||
            email.startsWith('cics') ||
            email.startsWith('dean');

        final restored = UserSession(
          email: email,
          fullName: (data?['fullName'] ??
                  firebaseUser?.displayName ??
                  email.split('@').first)
              .toString(),
          idNumber: (data?['idNumber'] ??
                  (isAdmin ? 'CICS-EMP-014' : '23-10482-915'))
              .toString(),
          role: isAdmin ? UserRole.admin : UserRole.student,
          enrolledProgram:
              isAdmin ? null : CICSProgramCategory.allCics,
        );

        _repo.setActiveUserEmail(restored.email);
        if (mounted) {
          setState(() {
            _currentUser = restored;
            _isRestoringSession = false;
          });
        }
        return;
      }
    } catch (e) {
      debugPrint('Session restore check: $e');
    }

    if (mounted) {
      setState(() => _isRestoringSession = false);
    }
  }

  void _handleLogin(UserSession session) {
    _repo.setActiveUserEmail(session.email);
    setState(() => _currentUser = session);
  }

  Future<void> _handleLogout() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    _repo.setActiveUserEmail(null);
    if (mounted) {
      setState(() => _currentUser = null);
    }
  }

  @override
  void dispose() {
    _repo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isRestoringSession) {
      return const Scaffold(
        backgroundColor: Color(0xFF081E3F),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFFFD54F)),
        ),
      );
    }

    if (_currentUser == null) {
      return LoginPortalScreen(onLoginSuccess: _handleLogin);
    }
    return MainNavigationShell(
      repo: _repo,
      session: _currentUser!,
      onLogout: _handleLogout,
    );
  }
}