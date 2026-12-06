import 'package:flutter/material.dart';

import '../data/announcement_repository.dart';
import '../models/announcement.dart';
import '../models/cics_program_category.dart';
import '../models/user_session.dart';
import '../widgets/announcement_card.dart';
import 'announcement_detail_screen.dart';

// ============================================================================
// SCREEN 1: CICS HOME DASHBOARD (KPI Bento Strip + Program Pills + Bento Feed)
// ============================================================================
class HomeDashboardScreen extends StatefulWidget {
  final AnnouncementRepository repo;
  final UserSession session;
  final ValueChanged<int> onNavigateTab;
  final ValueChanged<Announcement>? onEditNotice;
  final ValueChanged<Announcement>? onDeleteNotice;

  const HomeDashboardScreen({
    super.key,
    required this.repo,
    required this.session,
    required this.onNavigateTab,
    this.onEditNotice,
    this.onDeleteNotice,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

enum _DashboardQuickFilter { all, unread, urgent, bookmarked }

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  CICSProgramCategory? _selectedProgram;
  _DashboardQuickFilter _quickFilter = _DashboardQuickFilter.all;

  void _openDetails(Announcement item) {
    showAnnouncementDetailModal(
      context,
      announcementId: item.id,
      repo: widget.repo,
      session: widget.session,
    );
  }

  void _toggleQuickFilter(_DashboardQuickFilter target) {
    setState(() {
      _quickFilter =
          _quickFilter == target ? _DashboardQuickFilter.all : target;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.session.role == UserRole.admin;
    final visibleList = widget.repo.announcementsForSession(widget.session);

    final publishedFeed = visibleList.where((e) => e.isPublished).toList();
    final unreadCount = publishedFeed.where((e) => !e.isAcknowledged).length;
    final urgentCount = publishedFeed.where((e) => e.isUrgent).length;
    final bookmarkedCount = publishedFeed.where((e) => e.isBookmarked).length;
    final draftCount = visibleList.where((e) => e.isDraft).length;

    final availableProgramFilters = isAdmin
        ? CICSProgramCategory.values
        : [
            CICSProgramCategory.allCics,
            if (widget.session.enrolledProgram != null &&
                widget.session.enrolledProgram != CICSProgramCategory.allCics)
              widget.session.enrolledProgram!,
          ];

    // Apply Program Filter + KPI Quick Filter
    final filteredDashboardList = publishedFeed.where((item) {
      final matchesProg = _selectedProgram == null ||
          item.programCategory == _selectedProgram;
      final matchesQuick = switch (_quickFilter) {
        _DashboardQuickFilter.all => true,
        _DashboardQuickFilter.unread => !item.isAcknowledged,
        _DashboardQuickFilter.urgent => item.isUrgent,
        _DashboardQuickFilter.bookmarked => item.isBookmarked,
      };
      return matchesProg && matchesQuick;
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final horizontalPad = isWide ? 24.0 : 16.0;

        // 1. WELCOME HERO BANNER
        final welcomeBanner = Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF081E3F), Color(0xFF14366B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, ${widget.session.fullName}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAdmin
                          ? kCollegeDepartment
                          : widget.session.enrolledProgram?.fullName ??
                              kCollegeDepartment,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isAdmin
                                ? Icons.campaign_rounded
                                : (unreadCount == 0
                                    ? Icons.verified_rounded
                                    : Icons.pending_actions_rounded),
                            color: const Color(0xFFFFD54F),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              isAdmin
                                  ? '${publishedFeed.length} active bulletin(s) • $draftCount pending draft(s)'
                                  : (unreadCount == 0
                                      ? 'All CICS bulletins confirmed'
                                      : '$unreadCount bulletin(s) awaiting confirmation'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (isWide) ...[
                const SizedBox(width: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB5892E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  onPressed: () => widget.onNavigateTab(1),
                  icon: const Icon(Icons.list_alt_rounded, size: 18),
                  label: const Text(
                    'Browse All Notices',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ],
            ],
          ),
        );

        // 2. INTERACTIVE KPI BENTO STRIP (3 Equal Bento Cards)
        final kpiTiles = isAdmin
            ? [
                _KpiBentoTile(
                  label: 'Active Bulletins',
                  count: publishedFeed.length,
                  icon: Icons.campaign_outlined,
                  accentColor: const Color(0xFF081E3F),
                  isSelected: _quickFilter == _DashboardQuickFilter.all &&
                      _selectedProgram == null,
                  onTap: () => setState(() {
                    _quickFilter = _DashboardQuickFilter.all;
                    _selectedProgram = null;
                  }),
                ),
                _KpiBentoTile(
                  label: 'Urgent Advisories',
                  count: urgentCount,
                  icon: Icons.warning_amber_rounded,
                  accentColor: const Color(0xFFB71C1C),
                  isSelected: _quickFilter == _DashboardQuickFilter.urgent,
                  onTap: () => _toggleQuickFilter(_DashboardQuickFilter.urgent),
                ),
                _KpiBentoTile(
                  label: 'Pending Drafts',
                  count: draftCount,
                  icon: Icons.edit_note_rounded,
                  accentColor: const Color(0xFFB5892E),
                  isSelected: false,
                  onTap: () => widget.onNavigateTab(1),
                ),
              ]
            : [
                _KpiBentoTile(
                  label: 'Needs Confirmation',
                  count: unreadCount,
                  icon: Icons.mark_email_unread_outlined,
                  accentColor: const Color(0xFFD97706),
                  isSelected: _quickFilter == _DashboardQuickFilter.unread,
                  onTap: () => _toggleQuickFilter(_DashboardQuickFilter.unread),
                ),
                _KpiBentoTile(
                  label: 'Urgent Advisories',
                  count: urgentCount,
                  icon: Icons.warning_amber_rounded,
                  accentColor: const Color(0xFFB71C1C),
                  isSelected: _quickFilter == _DashboardQuickFilter.urgent,
                  onTap: () => _toggleQuickFilter(_DashboardQuickFilter.urgent),
                ),
                _KpiBentoTile(
                  label: 'Bookmarked',
                  count: bookmarkedCount,
                  icon: Icons.bookmark_border_rounded,
                  accentColor: const Color(0xFF081E3F),
                  isSelected: _quickFilter == _DashboardQuickFilter.bookmarked,
                  onTap: () =>
                      _toggleQuickFilter(_DashboardQuickFilter.bookmarked),
                ),
              ];

        final kpiBentoRow = Row(
          children: [
            Expanded(child: kpiTiles[0]),
            const SizedBox(width: 12),
            Expanded(child: kpiTiles[1]),
            const SizedBox(width: 12),
            Expanded(child: kpiTiles[2]),
          ],
        );

        // 3. CLICKABLE PROGRAM CATEGORY CHIPS
        final programCategoryBar = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _ProgramFilterChip(
                label: 'All Programs',
                count: publishedFeed.length,
                icon: Icons.apps_rounded,
                color: const Color(0xFF081E3F),
                isSelected: _selectedProgram == null,
                onTap: () => setState(() => _selectedProgram = null),
              ),
              ...availableProgramFilters.map((prog) {
                final count = publishedFeed
                    .where((e) => e.programCategory == prog)
                    .length;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _ProgramFilterChip(
                    label: prog == CICSProgramCategory.allCics
                        ? 'College-Wide'
                        : prog.code,
                    count: count,
                    icon: prog.icon,
                    color: prog.color,
                    isSelected: _selectedProgram == prog,
                    onTap: () => setState(() {
                      _selectedProgram =
                          _selectedProgram == prog ? null : prog;
                    }),
                  ),
                );
              }),
            ],
          ),
        );

        final featuredItem = filteredDashboardList.isNotEmpty
            ? filteredDashboardList.first
            : null;
        final gridItems = filteredDashboardList.length > 1
            ? filteredDashboardList.sublist(1)
            : <Announcement>[];

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                isWide ? 24 : 16,
                horizontalPad,
                14,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    welcomeBanner,
                    const SizedBox(height: 14),
                    kpiBentoRow,
                    const SizedBox(height: 20),

                    // Section Header + Active Filter Indicator
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Recent Announcements',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (_quickFilter != _DashboardQuickFilter.all ||
                            _selectedProgram != null)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              minimumSize: const Size(0, 34),
                            ),
                            onPressed: () => setState(() {
                              _quickFilter = _DashboardQuickFilter.all;
                              _selectedProgram = null;
                            }),
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text(
                              'Reset Filters',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    programCategoryBar,
                  ],
                ),
              ),
            ),

            if (filteredDashboardList.isEmpty)
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 42,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.filter_alt_off_outlined,
                          size: 38,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No published bulletins match this filter.',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => setState(() {
                            _quickFilter = _DashboardQuickFilter.all;
                            _selectedProgram = null;
                          }),
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: const Text('Show All Bulletins'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else ...[
              // BENTO TILE 1: Full-Width Featured Bulletin Card
              if (featuredItem != null)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    0,
                    horizontalPad,
                    14,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _FeaturedBentoCard(
                      announcement: featuredItem,
                      isAdmin: isAdmin,
                      onTap: () => _openDetails(featuredItem),
                      onBookmarkToggle: () =>
                          widget.repo.toggleBookmark(featuredItem.id),
                      onEdit: widget.onEditNotice != null
                          ? () => widget.onEditNotice!(featuredItem)
                          : null,
                      onDelete: widget.onDeleteNotice != null
                          ? () => widget.onDeleteNotice!(featuredItem)
                          : null,
                    ),
                  ),
                ),

              // BENTO TILES 2+: 2-Column Bento Grid on Web/Tablet, Stack on Mobile
              if (gridItems.isNotEmpty)
                isWide
                    ? SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPad,
                          0,
                          horizontalPad,
                          32,
                        ),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            mainAxisExtent: 196,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final item = gridItems[index];
                              return AnnouncementCard(
                                announcement: item,
                                isAdmin: isAdmin,
                                onTap: () => _openDetails(item),
                                onBookmarkToggle: () =>
                                    widget.repo.toggleBookmark(item.id),
                                onEdit: widget.onEditNotice != null
                                    ? () => widget.onEditNotice!(item)
                                    : null,
                                onDelete: widget.onDeleteNotice != null
                                    ? () => widget.onDeleteNotice!(item)
                                    : null,
                              );
                            },
                            childCount: gridItems.length,
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final item = gridItems[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: AnnouncementCard(
                                  announcement: item,
                                  isAdmin: isAdmin,
                                  onTap: () => _openDetails(item),
                                  onBookmarkToggle: () =>
                                      widget.repo.toggleBookmark(item.id),
                                  onEdit: widget.onEditNotice != null
                                      ? () => widget.onEditNotice!(item)
                                      : null,
                                  onDelete: widget.onDeleteNotice != null
                                      ? () => widget.onDeleteNotice!(item)
                                      : null,
                                ),
                              );
                            },
                            childCount: gridItems.length,
                          ),
                        ),
                      ),
            ],
          ],
        );
      },
    );
  }
}

// ============================================================================
// KPI BENTO TILE WIDGET (Clickable Summary Stat Card)
// ============================================================================
class _KpiBentoTile extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _KpiBentoTile({
    required this.label,
    required this.count,
    required this.icon,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? accentColor : Colors.grey.shade200,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: accentColor),
                ),
                const Spacer(),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// VISUAL PROGRAM FILTER PILL WIDGET
// ============================================================================
class _ProgramFilterChip extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _ProgramFilterChip({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : color,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.22)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// FEATURED HERO BENTO CARD (Top Full-Span Tile in Bento Grid)
// ============================================================================
class _FeaturedBentoCard extends StatelessWidget {
  final Announcement announcement;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onBookmarkToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _FeaturedBentoCard({
    required this.announcement,
    required this.isAdmin,
    required this.onTap,
    required this.onBookmarkToggle,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isUrgent = announcement.isUrgent;

    return Card(
      elevation: 0,
      color: isUrgent ? const Color(0xFFFFF8F8) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isUrgent
              ? const Color(0xFFE57373)
              : const Color(0xFF081E3F).withValues(alpha: 0.2),
          width: isUrgent ? 1.4 : 1.1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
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
                        const SizedBox(width: 5),
                        Text(
                          announcement.programCategory.code,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isUrgent
                          ? const Color(0xFFB71C1C).withValues(alpha: 0.12)
                          : const Color(0xFFB5892E).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isUrgent ? 'URGENT ADVISORY' : 'LATEST BULLETIN',
                      style: TextStyle(
                        color: isUrgent
                            ? const Color(0xFFB71C1C)
                            : const Color(0xFF8D671A),
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (isAdmin && onEdit != null)
                    IconButton(
                      tooltip: 'Edit Notice',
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
              const SizedBox(height: 12),
              Text(
                announcement.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                announcement.content,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 14),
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
                  if (announcement.isAcknowledged) ...[
                    const Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: Color(0xFF00695C),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Confirmed',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00695C),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    announcement.formattedDate,
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500),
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