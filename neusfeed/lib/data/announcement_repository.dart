import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/announcement.dart';
import '../models/cics_program_category.dart';
import '../models/user_session.dart';

// ============================================================================
// REAL-TIME CLOUD FIRESTORE REPOSITORY (Multi-User Live Sync)
// ============================================================================
class AnnouncementRepository extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<Announcement> _announcements = [];
  final Set<String> _bookmarkedIds = {};
  final Set<String> _acknowledgedIds = {};

  StreamSubscription<QuerySnapshot>? _announcementsSub;
  StreamSubscription<DocumentSnapshot>? _userPrefsSub;

  String? _activeUserEmail;
  bool _isLoading = true;
  bool _seededInitialData = false;

  bool pushNotifications = true;
  bool emailDigest = true;

  AnnouncementRepository() {
    initialize();
  }

  bool get isLoading => _isLoading;

  void setActiveUserEmail(String? email) {
    final normalized = email?.trim().toLowerCase();
    if (_activeUserEmail == normalized) return;
    _activeUserEmail = normalized;
    _listenToUserPrefs();
  }

  Future<void> initialize() async {
    _announcementsSub?.cancel();
    _announcementsSub = _firestore
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
      (snapshot) async {
        if (snapshot.docs.isEmpty && !_seededInitialData) {
          _seededInitialData = true;
          await _seedDefaultAnnouncements();
          return;
        }

        _announcements
          ..clear()
          ..addAll(snapshot.docs.map(_fromFirestoreDoc));
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('Firestore announcements stream error: $error');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void _listenToUserPrefs() {
    _userPrefsSub?.cancel();
    _bookmarkedIds.clear();
    _acknowledgedIds.clear();

    final email = _activeUserEmail;
    if (email == null || email.isEmpty) {
      notifyListeners();
      return;
    }

    _userPrefsSub = _firestore
        .collection('user_preferences')
        .doc(email)
        .snapshots()
        .listen(
      (doc) {
        _bookmarkedIds.clear();
        _acknowledgedIds.clear();
        final rawData = doc.data();
        if (rawData is Map<String, dynamic>) {
          final bookmarks = rawData['bookmarkedIds'];
          if (bookmarks is List) {
            _bookmarkedIds.addAll(bookmarks.map((e) => e.toString()));
          }
          final acks = rawData['acknowledgedIds'];
          if (acks is List) {
            _acknowledgedIds.addAll(acks.map((e) => e.toString()));
          }
          if (rawData['pushNotifications'] is bool) {
            pushNotifications = rawData['pushNotifications'] as bool;
          }
          if (rawData['emailDigest'] is bool) {
            emailDigest = rawData['emailDigest'] as bool;
          }
        }
        notifyListeners();
      },
      onError: (e) => debugPrint('User preferences stream error: $e'),
    );
  }

  Announcement _fromFirestoreDoc(QueryDocumentSnapshot doc) {
    final rawData = doc.data();
    final data = rawData is Map<String, dynamic> ? rawData : <String, dynamic>{};
    final id = doc.id;

    final progCode = (data['programCategory'] ?? 'ALL_CICS').toString();
    final program = CICSProgramCategory.values.firstWhere(
      (p) => p.name == progCode || p.code == progCode,
      orElse: () => CICSProgramCategory.allCics,
    );

    final statusStr = (data['status'] ?? 'published').toString().toLowerCase();
    final status =
        statusStr == 'draft' ? NoticeStatus.draft : NoticeStatus.published;

    DateTime parseTimestamp(dynamic raw, DateTime fallback) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is String) return DateTime.tryParse(raw) ?? fallback;
      return fallback;
    }

    final createdAt = parseTimestamp(data['createdAt'], DateTime.now());
    final publishedAt = data['publishedAt'] != null
        ? parseTimestamp(data['publishedAt'], createdAt)
        : (status == NoticeStatus.published ? createdAt : null);
    final updatedAt = data['updatedAt'] != null
        ? parseTimestamp(data['updatedAt'], createdAt)
        : null;

    return Announcement(
      id: id,
      referenceCode: (data['referenceCode'] ?? 'CICS-2026-001').toString(),
      title: (data['title'] ?? '').toString(),
      content: (data['content'] ?? '').toString(),
      department: (data['department'] ?? kCollegeDepartment).toString(),
      programCategory: program,
      author: (data['author'] ?? '').toString(),
      createdAt: createdAt,
      publishedAt: publishedAt,
      updatedAt: updatedAt,
      status: status,
      isUrgent: data['isUrgent'] == true,
      isBookmarked: _bookmarkedIds.contains(id),
      isAcknowledged: _acknowledgedIds.contains(id),
    );
  }

  List<Announcement> get allAnnouncements {
    return _announcements.map((a) {
      return a.copyWith(
        isBookmarked: _bookmarkedIds.contains(a.id),
        isAcknowledged: _acknowledgedIds.contains(a.id),
      );
    }).toList();
  }

  List<Announcement> get publishedAnnouncements =>
      allAnnouncements.where((a) => a.isPublished).toList();

  List<Announcement> get draftAnnouncements =>
      allAnnouncements.where((a) => a.isDraft).toList();

  List<Announcement> announcementsForSession(UserSession session) {
    if (session.role == UserRole.admin) {
      return allAnnouncements;
    }

    return allAnnouncements.where((a) {
      if (!a.isPublished) return false;
      if (session.enrolledProgram == null ||
          session.enrolledProgram == CICSProgramCategory.allCics) {
        return true;
      }
      return a.programCategory == CICSProgramCategory.allCics ||
          a.programCategory == session.enrolledProgram;
    }).toList();
  }

  List<Announcement> bookmarkedForSession(UserSession session) {
    return announcementsForSession(session)
        .where((a) => a.isBookmarked)
        .toList();
  }

  int indexOfAnnouncement(String id) {
    return _announcements.indexWhere((a) => a.id == id);
  }

  Announcement? getById(String id) {
    try {
      final raw = _announcements.firstWhere((e) => e.id == id);
      return raw.copyWith(
        isBookmarked: _bookmarkedIds.contains(raw.id),
        isAcknowledged: _acknowledgedIds.contains(raw.id),
      );
    } catch (_) {
      return null;
    }
  }

  String get serializedDatabaseSnapshot {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert({
      'backend': 'Cloud Firestore (cics-portal)',
      'activeUser': _activeUserEmail ?? 'anonymous',
      'totalRecords': _announcements.length,
      'announcements': allAnnouncements.map((a) => a.toJson()).toList(),
    });
  }

  void setPushNotifications(bool value) {
    pushNotifications = value;
    notifyListeners();
    final email = _activeUserEmail;
    if (email != null && email.isNotEmpty) {
      _firestore.collection('user_preferences').doc(email).set({
        'pushNotifications': value,
      }, SetOptions(merge: true));
    }
  }

  void setEmailDigest(bool value) {
    emailDigest = value;
    notifyListeners();
    final email = _activeUserEmail;
    if (email != null && email.isNotEmpty) {
      _firestore.collection('user_preferences').doc(email).set({
        'emailDigest': value,
      }, SetOptions(merge: true));
    }
  }

  String _generateReferenceCode() {
    final year = DateTime.now().year;
    final nextNum = _announcements.length + 101;
    return 'CICS-$year-$nextNum';
  }

  // ==========================================================================
  // ADMIN CRUD OPERATIONS (Real-Time Firestore Writes)
  // ==========================================================================
  Future<void> createAnnouncement({
    required String title,
    required String content,
    required String author,
    required CICSProgramCategory programCategory,
    required bool isUrgent,
    required NoticeStatus status,
  }) async {
    final docRef = _firestore.collection('announcements').doc();
    final isPub = status == NoticeStatus.published;
    await docRef.set({
      'referenceCode': _generateReferenceCode(),
      'title': title.trim(),
      'content': content.trim(),
      'department': kCollegeDepartment,
      'author': author.trim(),
      'programCategory': programCategory.code,
      'createdAt': FieldValue.serverTimestamp(),
      'publishedAt': isPub ? FieldValue.serverTimestamp() : null,
      'updatedAt': null,
      'status': isPub ? 'PUBLISHED' : 'DRAFT',
      'isUrgent': isUrgent,
    });
  }

  Future<void> updateAnnouncement({
    required String id,
    required String title,
    required String content,
    required String author,
    required CICSProgramCategory programCategory,
    required bool isUrgent,
    required NoticeStatus status,
  }) async {
    final existing = getById(id);
    final isPub = status == NoticeStatus.published;
    await _firestore.collection('announcements').doc(id).update({
      'title': title.trim(),
      'content': content.trim(),
      'author': author.trim(),
      'programCategory': programCategory.code,
      'publishedAt': isPub
          ? (existing?.publishedAt != null
              ? Timestamp.fromDate(existing!.publishedAt!)
              : FieldValue.serverTimestamp())
          : null,
      'updatedAt': FieldValue.serverTimestamp(),
      'status': isPub ? 'PUBLISHED' : 'DRAFT',
      'isUrgent': isUrgent,
    });
  }

  Future<void> publishDraft(String id) async {
    await _firestore.collection('announcements').doc(id).update({
      'status': 'PUBLISHED',
      'publishedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteAnnouncement(String id) async {
    await _firestore.collection('announcements').doc(id).delete();
  }

  Future<void> restoreAnnouncement(Announcement item, int index) async {
    await _firestore.collection('announcements').doc(item.id).set({
      'referenceCode': item.referenceCode,
      'title': item.title,
      'content': item.content,
      'department': item.department,
      'author': item.author,
      'programCategory': item.programCategory.code,
      'createdAt': Timestamp.fromDate(item.createdAt),
      'publishedAt': item.publishedAt != null
          ? Timestamp.fromDate(item.publishedAt!)
          : null,
      'updatedAt':
          item.updatedAt != null ? Timestamp.fromDate(item.updatedAt!) : null,
      'status': item.isPublished ? 'PUBLISHED' : 'DRAFT',
      'isUrgent': item.isUrgent,
    });
  }

  // ==========================================================================
  // USER-SPECIFIC INTERACTIONS (Saved Per User in Firestore)
  // ==========================================================================
  Future<void> toggleBookmark(String id) async {
    final email = _activeUserEmail;
    if (email == null || email.isEmpty) return;

    if (_bookmarkedIds.contains(id)) {
      _bookmarkedIds.remove(id);
    } else {
      _bookmarkedIds.add(id);
    }
    notifyListeners();

    await _firestore.collection('user_preferences').doc(email).set({
      'bookmarkedIds': _bookmarkedIds.toList(),
    }, SetOptions(merge: true));
  }

  Future<void> markAcknowledged(String id) async {
    final email = _activeUserEmail;
    if (email == null || email.isEmpty) return;

    _acknowledgedIds.add(id);
    notifyListeners();

    await _firestore.collection('user_preferences').doc(email).set({
      'acknowledgedIds': _acknowledgedIds.toList(),
    }, SetOptions(merge: true));
  }

  Future<void> resetToDefaultSeed() async {
    final existing = await _firestore.collection('announcements').get();
    final batch = _firestore.batch();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    await _seedDefaultAnnouncements();
  }

  Future<void> _seedDefaultAnnouncements() async {
    final batch = _firestore.batch();
    final col = _firestore.collection('announcements');

    final samples = [
      {
        'referenceCode': 'CICS-2026-001',
        'title':
            'CICS Final Capstone & Thesis Defense Schedule — 1st Semester',
        'content':
            'All graduating BSIT, BSCS, BSIS, and BSEMC candidates are advised to submit their finalized hardbound manuscripts and endorsement forms at the CICS Dean’s Office on or before Friday, 5:00 PM.\n\nPlease ensure your adviser’s signature is affixed prior to submission.',
        'department': kCollegeDepartment,
        'author': 'CICS Dean’s Office',
        'programCategory': CICSProgramCategory.allCics.code,
        'createdAt': Timestamp.fromDate(
          DateTime.now().subtract(const Duration(hours: 3)),
        ),
        'publishedAt': Timestamp.fromDate(
          DateTime.now().subtract(const Duration(hours: 3)),
        ),
        'updatedAt': null,
        'status': 'PUBLISHED',
        'isUrgent': true,
      },
      {
        'referenceCode': 'CICS-2026-002',
        'title': 'BSIT Cisco NetAcad & Cloud Laboratory Seat Reservation',
        'content':
            'BSIT 3rd-year students enrolled in Network Administration and Cloud Computing may now reserve their workstation slots via the CICS Laboratory Portal starting Monday.',
        'department': kCollegeDepartment,
        'author': 'BSIT Program Chair',
        'programCategory': CICSProgramCategory.bsit.code,
        'createdAt': Timestamp.fromDate(
          DateTime.now().subtract(const Duration(days: 1)),
        ),
        'publishedAt': Timestamp.fromDate(
          DateTime.now().subtract(const Duration(days: 1)),
        ),
        'updatedAt': null,
        'status': 'PUBLISHED',
        'isUrgent': false,
      },
    ];

    for (final item in samples) {
      batch.set(col.doc(), item);
    }
    await batch.commit();
  }

  @override
  void dispose() {
    _announcementsSub?.cancel();
    _userPrefsSub?.cancel();
    super.dispose();
  }
}