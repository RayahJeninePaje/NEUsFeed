import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/announcement_repository.dart';
import '../models/announcement.dart';
import '../models/cics_program_category.dart';
import '../models/user_session.dart';
import '../widgets/neu_emblem_badge.dart';
import 'announcement_form_screen.dart';

// ============================================================================
// FLOATING MODAL HELPER (Translucent Blurred Backdrop + Centered Card)
// ============================================================================
Future<void> showAnnouncementDetailModal(
  BuildContext context, {
  required String announcementId,
  required AnnouncementRepository repo,
  required UserSession session,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss CICS Bulletin Modal',
    barrierColor: const Color(0xFF081E3F).withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Material(
              color: Colors.transparent,
              child: AnnouncementDetailScreen(
                announcementId: announcementId,
                repo: repo,
                session: session,
                isModal: true,
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

// ============================================================================
// SCREEN 3: CICS NOTICE DETAILS (Content-First Floating Modal Layout)
// ============================================================================
class AnnouncementDetailScreen extends StatefulWidget {
  final String announcementId;
  final AnnouncementRepository repo;
  final UserSession session;
  final bool isModal;

  const AnnouncementDetailScreen({
    super.key,
    required this.announcementId,
    required this.repo,
    required this.session,
    this.isModal = true,
  });

  @override
  State<AnnouncementDetailScreen> createState() =>
      _AnnouncementDetailScreenState();
}

class _AnnouncementDetailScreenState extends State<AnnouncementDetailScreen> {
  double _bodyFontSize = 15.5;

  void _copyText(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF081E3F),
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.session.role == UserRole.admin;
    final screenHeight = MediaQuery.of(context).size.height;

    return ListenableBuilder(
      listenable: widget.repo,
      builder: (context, _) {
        final announcement = widget.repo.getById(widget.announcementId);
        if (announcement == null) {
          if (widget.isModal) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text('This announcement is no longer available.'),
            );
          }
          return Scaffold(
            appBar: AppBar(title: const Text('CICS Bulletin')),
            body: const Center(
              child: Text('This announcement is no longer available.'),
            ),
          );
        }

        final isUrgent = announcement.isUrgent;
        final isDraft = announcement.isDraft;

        final scrollableContent = SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Draft Notice Banner (if draft)
              if (isDraft)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF9E6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFB5892E).withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.edit_note_rounded,
                        color: Color(0xFF8D671A),
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Unpublished Draft — Only CICS administrators can view this until it is posted.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5D420E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // 1. TOP SECTION: Program & Status Badges + Reference Pill
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _PillTag(
                          icon: announcement.programCategory.icon,
                          label: announcement.programCategory.code,
                          bgColor: announcement.programCategory.color,
                          textColor: Colors.white,
                        ),
                        if (isUrgent)
                          const _PillTag(
                            icon: Icons.warning_amber_rounded,
                            label: 'URGENT',
                            bgColor: Color(0xFFFFEBEE),
                            textColor: Color(0xFFB71C1C),
                          ),
                        _PillTag(
                          label: isDraft ? 'DRAFT' : 'PUBLISHED',
                          bgColor: isDraft
                              ? const Color(0xFFFFF8E1)
                              : const Color(0xFFE8F5E9),
                          textColor: isDraft
                              ? const Color(0xFF8D671A)
                              : const Color(0xFF1B5E20),
                        ),
                        if (!isDraft)
                          _PillTag(
                            icon: announcement.isAcknowledged
                                ? Icons.check_circle_rounded
                                : Icons.schedule_rounded,
                            label: announcement.isAcknowledged
                                ? 'CONFIRMED'
                                : 'AWAITING CONFIRMATION',
                            bgColor: announcement.isAcknowledged
                                ? const Color(0xFFE0F2F1)
                                : const Color(0xFFFFF3E0),
                            textColor: announcement.isAcknowledged
                                ? const Color(0xFF00695C)
                                : const Color(0xFFE65100),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 2. ANNOUNCEMENT HEADLINE (Immediate Focus)
              Text(
                announcement.title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  height: 1.28,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),

              // Quick Subtitle: Publisher & Date
              Text(
                'Posted by ${announcement.author} • ${announcement.formattedDate}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 18),

              // 3. ANNOUNCEMENT CONTENT BODY (Primary Reading Area on Top)
              Row(
                children: [
                  const Text(
                    'ANNOUNCEMENT',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.7,
                      color: Color(0xFF081E3F),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: _bodyFontSize > 13.5
                              ? () => setState(() => _bodyFontSize -= 1)
                              : null,
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            child: Text(
                              'A-',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: _bodyFontSize < 19.5
                              ? () => setState(() => _bodyFontSize += 1)
                              : null,
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            child: Text(
                              'A+',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => _copyText(
                      '${announcement.title}\n\n${announcement.content}',
                      'Announcement copied to clipboard.',
                    ),
                    icon: const Icon(Icons.content_copy_rounded, size: 14),
                    label: const Text(
                      'Copy',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCFDFF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isUrgent
                        ? const Color(0xFFE57373).withValues(alpha: 0.6)
                        : Colors.grey.shade200,
                  ),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 3.5,
                        decoration: BoxDecoration(
                          color: isUrgent
                              ? const Color(0xFFB71C1C)
                              : const Color(0xFF081E3F),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SelectableText(
                          announcement.content,
                          style: TextStyle(
                            fontSize: _bodyFontSize,
                            height: 1.68,
                            color: const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // 4. BOTTOM SECTION: Publisher & Official Notice Details
              const Text(
                'PUBLICATION DETAILS',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.7,
                  color: Color(0xFF081E3F),
                ),
              ),
              const SizedBox(height: 10),

              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    // Official NEU CICS Stamp Header inside Details Box
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const NEUEmblemBadge(size: 34),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'NEW ERA UNIVERSITY',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.7,
                                    color: Color(0xFFB5892E),
                                  ),
                                ),
                                SizedBox(height: 1),
                                Text(
                                  kCollegeDepartment,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF081E3F),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => _copyText(
                              announcement.referenceCode,
                              'Reference number copied: ${announcement.referenceCode}',
                            ),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    announcement.referenceCode,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Icon(
                                    Icons.copy_rounded,
                                    size: 12.5,
                                    color: Colors.grey.shade600,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    _AlignedMetaRow(
                      icon: Icons.verified_user_outlined,
                      label: 'Issued By',
                      value: announcement.author,
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    _AlignedMetaRow(
                      icon: Icons.school_outlined,
                      label: 'Target Program',
                      value: announcement.programCategory.fullName,
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    _AlignedMetaRow(
                      icon: Icons.calendar_today_outlined,
                      label: isDraft ? 'Created On' : 'Date Posted',
                      value: announcement.formattedDate,
                    ),
                    if (announcement.formattedUpdatedDate != null) ...[
                      Divider(height: 1, color: Colors.grey.shade200),
                      _AlignedMetaRow(
                        icon: Icons.edit_calendar_outlined,
                        label: 'Last Updated',
                        value: announcement.formattedUpdatedDate!,
                      ),
                    ],
                    if (!isDraft) ...[
                      Divider(height: 1, color: Colors.grey.shade200),
                      _AlignedMetaRow(
                        icon: Icons.task_alt_outlined,
                        label: 'Receipt Status',
                        value: announcement.isAcknowledged
                            ? 'Confirmed by Student'
                            : 'Unread / Pending Confirmation',
                        valueColor: announcement.isAcknowledged
                            ? const Color(0xFF00695C)
                            : const Color(0xFFB45309),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );

        final footerActions = Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFFAFBFD),
            border: Border(top: BorderSide(color: Colors.grey.shade200)),
          ),
          child: !isAdmin
              ? SizedBox(
                  height: 46,
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: announcement.isAcknowledged
                          ? const Color(0xFF00695C)
                          : const Color(0xFF081E3F),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: announcement.isAcknowledged
                        ? null
                        : () {
                            widget.repo.markAcknowledged(announcement.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: Color(0xFF081E3F),
                                content: Text(
                                  'Thank you. Your receipt of this CICS notice has been recorded.',
                                ),
                              ),
                            );
                          },
                    icon: Icon(
                      announcement.isAcknowledged
                          ? Icons.check_circle_rounded
                          : Icons.task_alt_rounded,
                      size: 18,
                    ),
                    label: Text(
                      announcement.isAcknowledged
                          ? 'Receipt Confirmed'
                          : 'Confirm Receipt of Notice',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isDraft) ...[
                      SizedBox(
                        height: 44,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF081E3F),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () {
                            widget.repo.publishDraft(announcement.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: const Color(0xFF081E3F),
                                content: Text(
                                  'Published "${announcement.title}" to ${announcement.programCategory.code}.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.send_rounded, size: 17),
                          label: const Text(
                            'Publish Announcement Now',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF081E3F),
                                side: const BorderSide(
                                  color: Color(0xFF081E3F),
                                  width: 1.3,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => showAnnouncementModal(
                                context,
                                repo: widget.repo,
                                session: widget.session,
                                existingAnnouncement: announcement,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 17),
                              label: Text(
                                isDraft ? 'Edit Draft' : 'Edit Announcement',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.red.shade800,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () =>
                                  _confirmDelete(context, announcement),
                              icon: const Icon(Icons.delete_outline, size: 17),
                              label: Text(
                                isDraft ? 'Delete Draft' : 'Delete Notice',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        );

        if (widget.isModal) {
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 680,
              maxHeight: screenHeight * 0.9,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.24),
                    blurRadius: 32,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 14, 12, 14),
                    color: isUrgent
                        ? const Color(0xFF991B1B)
                        : const Color(0xFF081E3F),
                    child: Row(
                      children: [
                        Icon(
                          isUrgent
                              ? Icons.warning_amber_rounded
                              : Icons.article_rounded,
                          color: const Color(0xFFFFD54F),
                          size: 21,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isDraft ? 'Draft Preview' : 'CICS Bulletin',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: announcement.isBookmarked
                              ? 'Remove Bookmark'
                              : 'Save to Bookmarks',
                          icon: Icon(
                            announcement.isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: announcement.isBookmarked
                                ? const Color(0xFFFFD54F)
                                : Colors.white70,
                            size: 21,
                          ),
                          onPressed: () =>
                              widget.repo.toggleBookmark(announcement.id),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                            size: 22,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Flexible(child: scrollableContent),
                  footerActions,
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF3F5F9),
          appBar: AppBar(
            title: Text(isDraft ? 'Draft Preview' : 'CICS Bulletin'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  Expanded(child: scrollableContent),
                  footerActions,
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, Announcement announcement) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          announcement.isDraft ? 'Delete Draft?' : 'Delete Announcement?',
        ),
        content: Text(
          'Are you sure you want to permanently remove "${announcement.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade800),
            onPressed: () {
              widget.repo.deleteAnnouncement(announcement.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  content: Text('Removed ${announcement.referenceCode}.'),
                ),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _PillTag extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color bgColor;
  final Color textColor;

  const _PillTag({
    required this.label,
    required this.bgColor,
    required this.textColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 11,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _AlignedMetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _AlignedMetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 17, color: const Color(0xFF081E3F)),
          const SizedBox(width: 10),
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? const Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}