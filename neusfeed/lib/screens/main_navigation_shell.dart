import 'package:flutter/material.dart';

import '../data/announcement_repository.dart';
import '../models/announcement.dart';
import '../models/cics_program_category.dart';
import '../models/user_session.dart';
import '../widgets/neu_emblem_badge.dart';
import 'announcement_form_screen.dart';
import 'announcements_list_screen.dart';
import 'home_dashboard_screen.dart';

// ============================================================================
// MAIN NAVIGATION SHELL (Responsive Web Sidebar + Mobile Bottom Nav)
// ============================================================================
class MainNavigationShell extends StatefulWidget {
  final AnnouncementRepository repo;
  final UserSession session;
  final VoidCallback onLogout;

  const MainNavigationShell({
    super.key,
    required this.repo,
    required this.session,
    required this.onLogout,
  });

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  bool get _isAdmin => widget.session.role == UserRole.admin;

  void _openCreateForm() async {
    final created = await showAnnouncementModal(
      context,
      repo: widget.repo,
      session: widget.session,
    );
    if (created == true && mounted) {
      setState(() => _currentIndex = 1);
    }
  }

  void _openEditForm(Announcement existing) async {
    await showAnnouncementModal(
      context,
      repo: widget.repo,
      session: widget.session,
      existingAnnouncement: existing,
    );
  }

  void _handleDeleteWithUndo(Announcement item) {
    final originalIndex = widget.repo.indexOfAnnouncement(item.id);
    if (originalIndex == -1) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          item.isDraft ? 'Delete Draft Notice?' : 'Delete CICS Announcement?',
        ),
        content: Text(
          'Are you sure you want to delete "${item.title}" (${item.referenceCode})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade800),
            onPressed: () {
              widget.repo.deleteAnnouncement(item.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).clearSnackBars();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Deleted "${item.referenceCode}".'),
                  action: SnackBarAction(
                    label: 'UNDO',
                    textColor: const Color(0xFFF3D078),
                    onPressed: () {
                      widget.repo.restoreAnnouncement(item, originalIndex);
                    },
                  ),
                ),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 850;

        return ListenableBuilder(
          listenable: widget.repo,
          builder: (context, _) {
            final draftCount = widget.repo.draftAnnouncements.length;

            final screens = [
              HomeDashboardScreen(
                repo: widget.repo,
                session: widget.session,
                onNavigateTab: (index) => setState(() => _currentIndex = index),
                onEditNotice: _isAdmin ? _openEditForm : null,
                onDeleteNotice: _isAdmin ? _handleDeleteWithUndo : null,
              ),
              AnnouncementsListScreen(
                repo: widget.repo,
                session: widget.session,
                onEditNotice: _isAdmin ? _openEditForm : null,
                onDeleteNotice: _isAdmin ? _handleDeleteWithUndo : null,
              ),
            ];

            final safeIndex = _currentIndex >= screens.length ? 0 : _currentIndex;

            return Scaffold(
              appBar: AppBar(
                backgroundColor: const Color(0xFF081E3F),
                titleSpacing: isDesktop ? 24 : 16,
                title: Row(
                  children: [
                    const NEUEmblemBadge(size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'NEUsFeed • CICS Portal',
                            style: TextStyle(
                              fontFamily: 'Georgia',
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            _isAdmin
                                ? 'College of Informatics and Computing Studies • Administrator'
                                : 'College of Informatics and Computing Studies • Student',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.white70,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  if (isDesktop)
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.1),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        onPressed: widget.onLogout,
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Sign Out'),
                      ),
                    )
                  else
                    IconButton(
                      tooltip: 'Sign Out',
                      icon: const Icon(Icons.logout_rounded),
                      onPressed: widget.onLogout,
                    ),
                ],
              ),
              body: Row(
                children: [
                  // WEB DESKTOP SIDEBAR
                  if (isDesktop)
                    Container(
                      width: 250,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          right: BorderSide(color: Colors.grey.shade200),
                        ),
                      ),
                      child: Column(
                        children: [
                          if (_isAdmin)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                              child: SizedBox(
                                width: double.infinity,
                                height: 46,
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF081E3F),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: _openCreateForm,
                                  icon: const Icon(
                                    Icons.add_alert_outlined,
                                    size: 19,
                                  ),
                                  label: const Text(
                                    'Create Announcement',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          _SidebarNavItem(
                            icon: Icons.dashboard_outlined,
                            selectedIcon: Icons.dashboard,
                            label: 'Dashboard',
                            isSelected: safeIndex == 0,
                            onTap: () => setState(() => _currentIndex = 0),
                          ),
                          _SidebarNavItem(
                            icon: Icons.feed_outlined,
                            selectedIcon: Icons.feed,
                            label: 'CICS Notices',
                            badgeCount: _isAdmin ? draftCount : 0,
                            badgeColor: const Color(0xFFB5892E),
                            isSelected: safeIndex == 1,
                            onTap: () => setState(() => _currentIndex = 1),
                          ),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F6F8),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: const Color(0xFF081E3F),
                                    child: Text(
                                      widget.session.fullName[0],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          widget.session.fullName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          _isAdmin
                                              ? 'Administrator'
                                              : 'Student',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // MAIN CONTENT AREA
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1140),
                        child: screens[safeIndex],
                      ),
                    ),
                  ),
                ],
              ),
              floatingActionButton: (!isDesktop && _isAdmin)
                  ? FloatingActionButton.extended(
                      onPressed: _openCreateForm,
                      backgroundColor: const Color(0xFF081E3F),
                      foregroundColor: Colors.white,
                      icon: const Icon(Icons.add_alert_outlined),
                      label: const Text('Create Notice'),
                    )
                  : null,
              bottomNavigationBar: isDesktop
                  ? null
                  : NavigationBar(
                      selectedIndex: safeIndex,
                      onDestinationSelected: (idx) =>
                          setState(() => _currentIndex = idx),
                      backgroundColor: Colors.white,
                      indicatorColor:
                          const Color(0xFF081E3F).withValues(alpha: 0.12),
                      destinations: [
                        const NavigationDestination(
                          icon: Icon(Icons.dashboard_outlined),
                          selectedIcon:
                              Icon(Icons.dashboard, color: Color(0xFF081E3F)),
                          label: 'Dashboard',
                        ),
                        NavigationDestination(
                          icon: Badge(
                            isLabelVisible: _isAdmin && draftCount > 0,
                            backgroundColor: const Color(0xFFB5892E),
                            label: Text('$draftCount'),
                            child: const Icon(Icons.feed_outlined),
                          ),
                          selectedIcon:
                              const Icon(Icons.feed, color: Color(0xFF081E3F)),
                          label: 'CICS Notices',
                        ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final int badgeCount;
  final Color badgeColor;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeCount = 0,
    this.badgeColor = const Color(0xFF081E3F),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF081E3F).withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? selectedIcon : icon,
                size: 20,
                color: isSelected
                    ? const Color(0xFF081E3F)
                    : Colors.grey.shade700,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? const Color(0xFF081E3F)
                        : Colors.grey.shade800,
                  ),
                ),
              ),
              if (badgeCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}