import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/cics_program_category.dart';
import '../models/user_session.dart';
import '../widgets/google_logo_painter.dart';
import '../widgets/neu_emblem_badge.dart';

// ============================================================================
// SCREEN 0: NEUsFeed CICS PORTAL LOGIN & SIGN-UP SCREEN (Firebase Auth)
// ============================================================================
class LoginPortalScreen extends StatefulWidget {
  final ValueChanged<UserSession> onLoginSuccess;

  const LoginPortalScreen({super.key, required this.onLoginSuccess});

  @override
  State<LoginPortalScreen> createState() => _LoginPortalScreenState();
}

class _LoginPortalScreenState extends State<LoginPortalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _idNumberController = TextEditingController();
  final _emailController = TextEditingController(text: 'admin.cics@neu.edu.ph');
  final _passwordController = TextEditingController(text: 'CICSAdmin@2026');
  final _confirmPasswordController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    hostedDomain: 'neu.edu.ph',
  );

  UserRole _selectedRole = UserRole.admin;
  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _rememberMe = true;
  bool _isSubmitting = false;
  bool _isGoogleLoading = false;
  String? _authError;

  static const Color _navyDark = Color(0xFF081E3F);
  static const Color _goldLink = Color(0xFFB5892E);

  @override
  void dispose() {
    _fullNameController.dispose();
    _idNumberController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _isAuthorizedAdminEmail(String email) {
    final lower = email.toLowerCase();
    return lower.startsWith('admin') ||
        lower.startsWith('cics') ||
        lower.startsWith('dean');
  }

  String _formatNameFromEmail(String email) {
    final localPart = email.split('@').first;
    final formatted = localPart
        .split('.')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
    return formatted.isEmpty ? 'CICS Member' : formatted;
  }

  void _switchRole(UserRole role) {
    setState(() {
      _selectedRole = role;
      _authError = null;
      if (!_isSignUp) {
        if (role == UserRole.admin) {
          _emailController.text = 'admin.cics@neu.edu.ph';
          _passwordController.text = 'CICSAdmin@2026';
        } else {
          _emailController.text = 'juan.delacruz@neu.edu.ph';
          _passwordController.text = 'Student@2026';
        }
      }
    });
  }

  void _toggleAuthMode() {
    setState(() {
      _isSignUp = !_isSignUp;
      _authError = null;
      if (_isSignUp) {
        _fullNameController.clear();
        _idNumberController.clear();
        _emailController.clear();
        _passwordController.clear();
        _confirmPasswordController.clear();
      } else {
        _switchRole(_selectedRole);
      }
    });
  }

  Future<UserSession> _loadOrCreateFirestoreProfile({
    required String email,
    required String fallbackName,
    required String fallbackId,
    required UserRole requestedRole,
  }) async {
    final docRef = _firestore.collection('users').doc(email);
    final snap = await docRef.get();

    if (snap.exists && snap.data() != null) {
      final data = snap.data()!;
      final savedRoleStr = (data['role'] ?? 'student').toString().toLowerCase();
      final savedRole =
          savedRoleStr == 'admin' ? UserRole.admin : UserRole.student;

      return UserSession(
        email: email,
        fullName: (data['fullName'] ?? fallbackName).toString(),
        idNumber: (data['idNumber'] ?? fallbackId).toString(),
        role: savedRole,
        enrolledProgram: savedRole == UserRole.student
            ? CICSProgramCategory.allCics
            : null,
      );
    }

    final session = UserSession(
      email: email,
      fullName: fallbackName,
      idNumber: fallbackId,
      role: requestedRole,
      enrolledProgram: requestedRole == UserRole.student
          ? CICSProgramCategory.allCics
          : null,
    );

    await docRef.set({
      'email': session.email,
      'fullName': session.fullName,
      'idNumber': session.idNumber,
      'role': session.role.name,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return session;
  }

  Future<void> _submitForm() async {
    setState(() => _authError = null);

    if (!_formKey.currentState!.validate() || _isSubmitting) {
      return;
    }

    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (_selectedRole == UserRole.admin && !_isAuthorizedAdminEmail(email)) {
      setState(() {
        _authError =
            'Access Denied: Only authorized CICS officer emails (admin/cics/dean) can access Administrator mode.';
      });
      return;
    }

    if (_selectedRole == UserRole.student && _isAuthorizedAdminEmail(email)) {
      setState(() {
        _authError =
            'Administrator account detected. Please select the Administrator tab.';
      });
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      if (_isSignUp) {
        // 1. CREATE REAL FIREBASE AUTH USER
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        final fullName = _fullNameController.text.trim();
        final idNumber = _idNumberController.text.trim().toUpperCase();

        await credential.user?.updateDisplayName(fullName);

        final session = await _loadOrCreateFirestoreProfile(
          email: email,
          fallbackName: fullName,
          fallbackId: idNumber,
          requestedRole: _selectedRole,
        );

        if (mounted) {
          setState(() => _isSubmitting = false);
          widget.onLoginSuccess(session);
        }
        return;
      }

      // 2. SIGN IN EXISTING FIREBASE AUTH USER
      UserCredential credential;
      try {
        credential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        // Auto-provision the 2 built-in demo accounts on first login if not yet created in Firebase Auth
        final isDemoAccount = (email == 'admin.cics@neu.edu.ph' &&
                password == 'CICSAdmin@2026') ||
            (email == 'juan.delacruz@neu.edu.ph' && password == 'Student@2026');

        if (isDemoAccount &&
            (e.code == 'user-not-found' || e.code == 'invalid-credential')) {
          credential = await _auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        } else {
          rethrow;
        }
      }

      final defaultName = credential.user?.displayName?.isNotEmpty == true
          ? credential.user!.displayName!
          : (email == 'admin.cics@neu.edu.ph'
              ? 'CICS Department Administrator'
              : _formatNameFromEmail(email));

      final defaultId =
          _selectedRole == UserRole.admin ? 'CICS-EMP-014' : '23-10482-915';

      final session = await _loadOrCreateFirestoreProfile(
        email: email,
        fallbackName: defaultName,
        fallbackId: defaultId,
        requestedRole: _selectedRole,
      );

      if (session.role != _selectedRole) {
        await _auth.signOut();
        if (mounted) {
          setState(() {
            _isSubmitting = false;
            _authError = session.role == UserRole.admin
                ? 'Administrator account detected. Please select the Administrator tab.'
                : 'Student account detected. Please select the Student tab.';
          });
        }
        return;
      }

      if (mounted) {
        setState(() => _isSubmitting = false);
        widget.onLoginSuccess(session);
      }
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'email-already-in-use':
          message =
              'This @neu.edu.ph email is already registered. Please sign in instead.';
          break;
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Incorrect email or password for $email.';
          break;
        case 'user-not-found':
          message = 'No account found for $email. Please click Sign Up first.';
          break;
        case 'weak-password':
          message = 'Password is too weak. Use at least 6 characters.';
          break;
        case 'operation-not-allowed':
          message =
              'Email/Password Sign-In is disabled in Firebase Console. Enable it under Authentication > Sign-in method.';
          break;
        default:
          message = e.message ?? 'Authentication failed (${e.code}).';
      }
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _authError = message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _authError = 'Sign-in error: $e';
        });
      }
    }
  }

  Future<void> _signInWithGoogleSSO() async {
    setState(() {
      _isGoogleLoading = true;
      _authError = null;
    });

    try {
      UserCredential userCredential;

      if (kIsWeb) {
        // Direct Firebase Auth Google Popup for Web (no extra Client ID meta tag needed)
        final googleProvider = GoogleAuthProvider();
        googleProvider.setCustomParameters({'hd': 'neu.edu.ph'});
        userCredential = await _auth.signInWithPopup(googleProvider);
      } else {
        // Mobile (Android / iOS) Google Sign-In + Firebase Auth Credential
        await _googleSignIn.signOut();
        final GoogleSignInAccount? account = await _googleSignIn.signIn();

        if (account == null) {
          if (mounted) setState(() => _isGoogleLoading = false);
          return;
        }

        final GoogleSignInAuthentication googleAuth =
            await account.authentication;
        final OAuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        userCredential = await _auth.signInWithCredential(credential);
      }

      final firebaseUser = userCredential.user;
      final email = (firebaseUser?.email ?? '').trim().toLowerCase();

      if (!email.endsWith('@neu.edu.ph')) {
        await _auth.signOut();
        if (!kIsWeb) await _googleSignIn.signOut();
        if (mounted) {
          setState(() {
            _isGoogleLoading = false;
            _authError =
                'Access Denied: Only official @neu.edu.ph Google accounts are accepted.';
          });
        }
        return;
      }

      final resolvedRole = _isAuthorizedAdminEmail(email)
          ? UserRole.admin
          : _selectedRole;

      final displayName = (firebaseUser?.displayName != null &&
              firebaseUser!.displayName!.trim().isNotEmpty)
          ? firebaseUser.displayName!.trim()
          : _formatNameFromEmail(email);

      final session = await _loadOrCreateFirestoreProfile(
        email: email,
        fallbackName: displayName,
        fallbackId:
            resolvedRole == UserRole.admin ? 'CICS-EMP-014' : '23-10482-915',
        requestedRole: resolvedRole,
      );

      if (mounted) {
        setState(() => _isGoogleLoading = false);
        widget.onLoginSuccess(session);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _isGoogleLoading = false;
          _authError = e.code == 'operation-not-allowed'
              ? 'Google Sign-In is disabled in Firebase Console. Enable it under Authentication > Sign-in method.'
              : (e.message ?? 'Google Sign-In failed (${e.code}).');
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isGoogleLoading = false;
          _authError = 'Google Sign-In failed: $e';
        });
      }
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = _emailController.text.trim().toLowerCase();
    if (!email.endsWith('@neu.edu.ph')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your valid @neu.edu.ph email first.'),
        ),
      );
      return;
    }

    try {
      await _auth.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password reset link sent to $email.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to send reset email: $e')),
      );
    }
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: Colors.grey.shade400),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: _navyDark,
          width: 1.5,
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.blueGrey.shade800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 430),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const NEUEmblemBadge(size: 62),
                    const SizedBox(height: 14),
                    const Text(
                      'CICS Announcement Portal',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0A1629),
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      kCollegeDepartment,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF081E3F),
                        letterSpacing: 0.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),

                    // Student | Administrator Toggle Pill
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F4F7),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _RolePillOption(
                              label: 'Student',
                              isSelected: _selectedRole == UserRole.student,
                              onTap: () => _switchRole(UserRole.student),
                            ),
                          ),
                          Expanded(
                            child: _RolePillOption(
                              label: 'Administrator',
                              isSelected: _selectedRole == UserRole.admin,
                              onTap: () => _switchRole(UserRole.admin),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (_authError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Text(
                          _authError!,
                          style: TextStyle(
                            color: Colors.red.shade900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],

                    // EXTRA SIGN-UP FIELDS FOR NEW USERS
                    if (_isSignUp) ...[
                      _fieldLabel('FULL NAME'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _fullNameController,
                        textCapitalization: TextCapitalization.words,
                        style: const TextStyle(fontSize: 14),
                        decoration: _fieldDecoration(
                          hintText: '',
                        ),
                        validator: (value) {
                          if (!_isSignUp) return null;
                          if (value == null || value.trim().length < 3) {
                            return 'Full name is required.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      _fieldLabel(
                        _selectedRole == UserRole.student
                            ? 'STUDENT NUMBER'
                            : 'EMPLOYEE ID NUMBER',
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _idNumberController,
                        style: const TextStyle(fontSize: 14),
                        decoration: _fieldDecoration(
                          hintText: _selectedRole == UserRole.student
                              ? ''
                              : '',
                        ),
                        validator: (value) {
                          if (!_isSignUp) return null;
                          if (value == null || value.trim().isEmpty) {
                            return 'ID number is required.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    _fieldLabel('INSTITUTIONAL EMAIL'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(fontSize: 14),
                      decoration: _fieldDecoration(
                        hintText: '',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Institutional email is required.';
                        }
                        final email = value.trim().toLowerCase();
                        final neuRegex = RegExp(
                          r'^[a-zA-Z0-9._%+-]+@neu\.edu\.ph$',
                        );
                        if (!neuRegex.hasMatch(email)) {
                          return 'Only official @neu.edu.ph accounts are accepted.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    _fieldLabel('PASSWORD'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      style: const TextStyle(fontSize: 14),
                      decoration: _fieldDecoration(
                        hintText: '',
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: Colors.grey.shade600,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Password is required.';
                        }
                        if (value.length < 6) {
                          return 'Password must be at least 6 characters.';
                        }
                        return null;
                      },
                    ),

                    if (_isSignUp) ...[
                      const SizedBox(height: 16),
                      _fieldLabel('CONFIRM PASSWORD'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirmPassword,
                        style: const TextStyle(fontSize: 14),
                        decoration: _fieldDecoration(
                          hintText: '',
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: Colors.grey.shade600,
                              size: 20,
                            ),
                            onPressed: () {
                              setState(
                                () => _obscureConfirmPassword =
                                    !_obscureConfirmPassword,
                              );
                            },
                          ),
                        ),
                        validator: (value) {
                          if (!_isSignUp) return null;
                          if (value != _passwordController.text) {
                            return 'Passwords do not match.';
                          }
                          return null;
                        },
                      ),
                    ],

                    if (!_isSignUp) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: Checkbox(
                              value: _rememberMe,
                              activeColor: const Color(0xFF1976D2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              onChanged: (val) {
                                setState(() => _rememberMe = val ?? false);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Remember me',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: _sendPasswordReset,
                            child: const Text(
                              'Forgot password?',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: _goldLink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _navyDark,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _isSubmitting ? null : _submitForm,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _isSignUp
                                        ? 'Create Account & Sign In'
                                        : 'Sign In to Portal',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_forward, size: 17),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // SIGN UP / SIGN IN TOGGLE LINK
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isSignUp
                              ? 'Already have an account? '
                              : 'New user? ',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        GestureDetector(
                          onTap: _toggleAuthMode,
                          child: Text(
                            _isSignUp ? 'Sign In' : 'Sign Up',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: _goldLink,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.grey.shade300)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'OR',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.grey.shade300)),
                      ],
                    ),
                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1F2937),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed:
                            _isGoogleLoading ? null : _signInWithGoogleSSO,
                        child: _isGoogleLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CustomPaint(
                                      painter: GoogleLogoPainter(),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Text(
                                    'Sign in with NEU Google Account',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Text(
                      'Having trouble signing in?',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    GestureDetector(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'CICS & NEU IT Support Helpdesk: cics.support@neu.edu.ph',
                            ),
                          ),
                        );
                      },
                      child: const Text(
                        'Contact University IT Support',
                        style: TextStyle(
                          fontSize: 12,
                          color: _goldLink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RolePillOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _RolePillOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF081E3F) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }
}