import 'cics_program_category.dart';

class UserSession {
  final String email;
  final String fullName;
  final String idNumber;
  final UserRole role;
  final CICSProgramCategory? enrolledProgram;

  const UserSession({
    required this.email,
    required this.fullName,
    required this.idNumber,
    required this.role,
    this.enrolledProgram,
  });
}