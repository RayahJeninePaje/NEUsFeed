import 'package:flutter/material.dart';

const String kCollegeDepartment =
    'COLLEGE OF INFORMATICS AND COMPUTING STUDIES';


enum UserRole { student, admin }


enum NoticeStatus { published, draft }


/// Announcement Category = Specific CICS Programs
enum CICSProgramCategory { allCics, bscs, bsit, bsemc, bsis }


extension CICSProgramCategoryMeta on CICSProgramCategory {
  String get code {
    switch (this) {
      case CICSProgramCategory.allCics:
        return 'ALL CICS';
      case CICSProgramCategory.bscs:
        return 'BSCS';
      case CICSProgramCategory.bsit:
        return 'BSIT';
      case CICSProgramCategory.bsemc:
        return 'BSEMC';
      case CICSProgramCategory.bsis:
        return 'BSIS';
    }
  }


  String get fullName {
    switch (this) {
      case CICSProgramCategory.allCics:
        return 'All CICS Programs';
      case CICSProgramCategory.bscs:
        return 'Bachelor of Science in Computer Science';
      case CICSProgramCategory.bsit:
        return 'Bachelor of Science in Information Technology';
      case CICSProgramCategory.bsemc:
        return 'Bachelor of Science in Entertainment and Multimedia Computing';
      case CICSProgramCategory.bsis:
        return 'Bachelor of Science in Information System';
    }
  }


  Color get color {
    switch (this) {
      case CICSProgramCategory.allCics:
        return const Color(0xFF081E3F);
      case CICSProgramCategory.bscs:
        return const Color(0xFF4A148C);
      case CICSProgramCategory.bsit:
        return const Color(0xFF00695C);
      case CICSProgramCategory.bsemc:
        return const Color(0xFF0D47A1);
      case CICSProgramCategory.bsis:
        return const Color(0xFFBF360C);
    }
  }


  IconData get icon {
    switch (this) {
      case CICSProgramCategory.allCics:
        return Icons.account_balance_outlined;
      case CICSProgramCategory.bscs:
        return Icons.code_rounded;
      case CICSProgramCategory.bsit:
        return Icons.dns_outlined;
      case CICSProgramCategory.bsemc:
        return Icons.sports_esports_outlined;
      case CICSProgramCategory.bsis:
        return Icons.analytics_outlined;
    }
  }
}
