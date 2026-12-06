# NEUsFeed CICS Portal (Flutter)

Split version ng DartPad draft. Walang dagdag na package — Flutter SDK lang.

## Structure
lib/
  main.dart                          -> entry point
  app.dart                           -> NEUsFeedApp + theme
  models/
    cics_program_category.dart       -> kCollegeDepartment, UserRole, NoticeStatus, CICSProgramCategory (+ extension)
    user_session.dart                -> UserSession
    announcement.dart                -> Announcement (toJson/fromJson/copyWith)
  data/
    announcement_repository.dart     -> AnnouncementRepository (CRUD, drafts, publish, settings)
  screens/
    app_session_controller.dart      -> login <-> main shell switching
    login_portal_screen.dart
    main_navigation_shell.dart
    home_dashboard_screen.dart
    announcements_list_screen.dart
    announcement_detail_screen.dart
    announcement_form_screen.dart
    saved_and_account_screen.dart
  widgets/
    announcement_card.dart
    neu_emblem_badge.dart            -> crest painter
    google_logo_painter.dart
    meta_row.dart
test/widget_test.dart
