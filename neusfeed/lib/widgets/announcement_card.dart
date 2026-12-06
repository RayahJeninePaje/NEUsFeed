import 'package:flutter/material.dart';

import '../models/announcement.dart';
import '../models/cics_program_category.dart';

// ============================================================================
// REUSABLE CICS ANNOUNCEMENT CARD WIDGET
// ============================================================================
class AnnouncementCard extends StatelessWidget {
  final Announcement announcement;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onBookmarkToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const AnnouncementCard({
    super.key,
    required this.announcement,
    required this.isAdmin,
    required this.onTap,
    required this.onBookmarkToggle,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: announcement.isDraft ? const Color(0xFFFFFDF7) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: announcement.isUrgent
              ? const Color(0xFFE57373).withValues(alpha: 0.7)
              : announcement.isDraft
                  ? const Color(0xFFB5892E).withValues(alpha: 0.45)
                  : Colors.grey.shade200,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Program Category Badge (ALL CICS, BSCS, BSIT, BSEMC, BSIS)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: announcement.programCategory.color,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          announcement.programCategory.icon,
                          size: 12,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          announcement.programCategory.code,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (announcement.isDraft) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB5892E).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'DRAFT',
                        style: TextStyle(
                          color: Color(0xFF8D671A),
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                  if (announcement.isUrgent) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB71C1C).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'URGENT',
                        style: TextStyle(
                          color: Color(0xFFB71C1C),
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (isAdmin && onEdit != null)
                    IconButton(
                      tooltip: announcement.isDraft
                          ? 'Edit / Publish Draft'
                          : 'Edit Notice',
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 19,
                        color: Color(0xFF081E3F),
                      ),
                      onPressed: onEdit,
                    ),
                  if (isAdmin && onDelete != null)
                    IconButton(
                      tooltip: 'Delete Notice',
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      icon: Icon(
                        Icons.delete_outline,
                        size: 19,
                        color: Colors.red.shade700,
                      ),
                      onPressed: onDelete,
                    ),
                  IconButton(
                    tooltip: 'Bookmark Notice',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.only(left: 4),
                    icon: Icon(
                      announcement.isBookmarked
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      size: 20,
                      color: announcement.isBookmarked
                          ? const Color(0xFFB5892E)
                          : Colors.grey.shade500,
                    ),
                    onPressed: onBookmarkToggle,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                announcement.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                announcement.content,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'CICS • ${announcement.author}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (announcement.isPublished && announcement.isAcknowledged) ...[
                    const Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: Color(0xFF00695C),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Acknowledged',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00695C),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    announcement.formattedDate.split('•').first.trim(),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}