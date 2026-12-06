import 'package:flutter/material.dart';

import '../data/announcement_repository.dart';
import '../models/announcement.dart';
import '../models/cics_program_category.dart';
import '../models/user_session.dart';
import '../widgets/announcement_card.dart';
import '../widgets/meta_row.dart';
import 'announcement_detail_screen.dart';

// ============================================================================
// SCREEN 5: SAVED NOTICES, SETTINGS & DATA STORAGE INSPECTOR
// ============================================================================
class SavedAndAccountScreen extends StatelessWidget {
  final AnnouncementRepository repo;
  final UserSession session;
  final ValueChanged<Announcement>? onEditNotice;
  final ValueChanged<Announcement>? onDeleteNotice;

  const SavedAndAccountScreen({
    super.key,
    required this.repo,
    required this.session,
    this.onEditNotice,
    this.onDeleteNotice,
  });

  void _showStorageInspector(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.storage_rounded, color: Color(0xFF081E3F)),
            SizedBox(width: 10),
            Text('CICS Local JSON Storage', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: SelectableText(
              repo.serializedDatabaseSnapshot,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              repo.resetToDefaultSeed();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('CICS database reset to default seed.'),
                ),
              );
            },
            child: const Text('Reset Seed Data'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF081E3F),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = repo.bookmarkedForSession(session);
    final isAdmin = session.role == UserRole.admin;

    final profileAndSettings = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CICS Institutional Account Profile',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                MetaRow(
                  icon: Icons.badge_outlined,
                  label: 'Account Name',
                  value: session.fullName,
                ),
                const Divider(height: 18),
                MetaRow(
                  icon: Icons.alternate_email,
                  label: 'Verified Email',
                  value: session.email,
                ),
                const Divider(height: 18),
                MetaRow(
                  icon: Icons.apartment_outlined,
                  label: 'College',
                  value: kCollegeDepartment,
                ),
                const Divider(height: 18),
                MetaRow(
                  icon: Icons.school_outlined,
                  label: 'Program / Role',
                  value: isAdmin
                      ? 'Administrator (Full CRUD + Drafts)'
                      : session.enrolledProgram?.fullName ?? 'CICS Student',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Notification & Data Storage',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.notifications_active_outlined,
                  color: Color(0xFF081E3F),
                ),
                title: const Text(
                  'Real-Time CICS Push Alerts',
                  style: TextStyle(fontSize: 14),
                ),
                value: repo.pushNotifications,
                activeColor: const Color(0xFF081E3F),
                onChanged: repo.setPushNotifications,
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(
                  Icons.mark_email_read_outlined,
                  color: Color(0xFF081E3F),
                ),
                title: const Text(
                  'Automated Email Notifications',
                  style: TextStyle(fontSize: 14),
                ),
                subtitle: Text(
                  'Deliver advisories to ${session.email}',
                  style: const TextStyle(fontSize: 12),
                ),
                value: repo.emailDigest,
                activeColor: const Color(0xFF081E3F),
                onChanged: repo.setEmailDigest,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.storage_rounded,
                  color: Color(0xFF081E3F),
                ),
                title: const Text(
                  'Inspect Serialized JSON Storage',
                  style: TextStyle(fontSize: 14),
                ),
                subtitle: Text(
                  '${repo.publishedAnnouncements.length} published • ${repo.draftAnnouncements.length} drafts in schema',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showStorageInspector(context),
              ),
            ],
          ),
        ),
      ],
    );

    final bookmarkedSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bookmarked CICS Notices (${saved.length})',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (saved.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text(
                  'No bookmarked notices yet.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
            ),
          )
        else
          ...saved.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AnnouncementCard(
                announcement: item,
                isAdmin: isAdmin,
                onBookmarkToggle: () => repo.toggleBookmark(item.id),
                onEdit: onEditNotice != null ? () => onEditNotice!(item) : null,
                onDelete: onDeleteNotice != null
                    ? () => onDeleteNotice!(item)
                    : null,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AnnouncementDetailScreen(
                      announcementId: item.id,
                      repo: repo,
                      session: session,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 820) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: profileAndSettings),
                const SizedBox(width: 24),
                Expanded(flex: 5, child: bookmarkedSection),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            profileAndSettings,
            const SizedBox(height: 22),
            bookmarkedSection,
          ],
        );
      },
    );
  }
}