import 'cics_program_category.dart';

class Announcement {
  final String id;
  final String referenceCode;
  final String title;
  final String content;
  final String department;
  final CICSProgramCategory programCategory;
  final String author;
  final DateTime createdAt;
  final DateTime? publishedAt;
  final DateTime? updatedAt;
  final NoticeStatus status;
  final bool isUrgent;
  bool isBookmarked;
  bool isAcknowledged;

  Announcement({
    required this.id,
    required this.referenceCode,
    required this.title,
    required this.content,
    this.department = kCollegeDepartment,
    required this.programCategory,
    required this.author,
    required this.createdAt,
    this.publishedAt,
    this.updatedAt,
    this.status = NoticeStatus.published,
    this.isUrgent = false,
    this.isBookmarked = false,
    this.isAcknowledged = false,
  });

  bool get isDraft => status == NoticeStatus.draft;
  bool get isPublished => status == NoticeStatus.published;

  Announcement copyWith({
    String? referenceCode,
    String? title,
    String? content,
    String? department,
    CICSProgramCategory? programCategory,
    String? author,
    DateTime? publishedAt,
    DateTime? updatedAt,
    NoticeStatus? status,
    bool? isUrgent,
    bool? isBookmarked,
    bool? isAcknowledged,
  }) {
    return Announcement(
      id: id,
      referenceCode: referenceCode ?? this.referenceCode,
      title: title ?? this.title,
      content: content ?? this.content,
      department: department ?? this.department,
      programCategory: programCategory ?? this.programCategory,
      author: author ?? this.author,
      createdAt: createdAt,
      publishedAt: publishedAt ?? this.publishedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
      isUrgent: isUrgent ?? this.isUrgent,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'referenceCode': referenceCode,
        'status': status.name.toUpperCase(),
        'title': title,
        'content': content,
        'department': department,
        'announcementCategory': programCategory.code,
        'programFullName': programCategory.fullName,
        'author': author,
        'createdAt': createdAt.toIso8601String(),
        'publishedAt': publishedAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
        'isUrgent': isUrgent,
        'isBookmarked': isBookmarked,
        'isAcknowledged': isAcknowledged,
      };

  factory Announcement.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] as String? ?? 'PUBLISHED').toLowerCase();
    return Announcement(
      id: json['id'] as String,
      referenceCode: json['referenceCode'] as String,
      status:
          rawStatus == 'draft' ? NoticeStatus.draft : NoticeStatus.published,
      title: json['title'] as String,
      content: json['content'] as String,
      department: json['department'] as String? ?? kCollegeDepartment,
      programCategory: CICSProgramCategory.values.firstWhere(
        (p) => p.code == json['announcementCategory'],
        orElse: () => CICSProgramCategory.allCics,
      ),
      author: json['author'] as String,
      createdAt: DateTime.parse(
        (json['createdAt'] ?? json['publishedAt']) as String,
      ),
      publishedAt: json['publishedAt'] != null
          ? DateTime.parse(json['publishedAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
      isUrgent: json['isUrgent'] as bool? ?? false,
      isBookmarked: json['isBookmarked'] as bool? ?? false,
      isAcknowledged: json['isAcknowledged'] as bool? ?? false,
    );
  }

  String _formatDateTime(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • $hour:$min $period';
  }

  String get formattedDate => _formatDateTime(publishedAt ?? createdAt);
  String? get formattedUpdatedDate =>
      updatedAt != null ? _formatDateTime(updatedAt!) : null;
}