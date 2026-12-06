import 'package:flutter/material.dart';

import '../data/announcement_repository.dart';
import '../models/announcement.dart';
import '../models/cics_program_category.dart';
import '../models/user_session.dart';
import '../widgets/announcement_card.dart';
import 'announcement_detail_screen.dart';

// ============================================================================
// SCREEN 2: CICS ANNOUNCEMENTS LIST (Clean Segmented Tabs + Dropdown Filter)
// ============================================================================
class AnnouncementsListScreen extends StatefulWidget {
  final AnnouncementRepository repo;
  final UserSession session;
  final ValueChanged<Announcement>? onEditNotice;
  final ValueChanged<Announcement>? onDeleteNotice;

  const AnnouncementsListScreen({
    super.key,
    required this.repo,
    required this.session,
    this.onEditNotice,
    this.onDeleteNotice,
  });

  @override
  State<AnnouncementsListScreen> createState() =>
      _AnnouncementsListScreenState();
}

enum _NoticeFilterTab { all, published, drafts, bookmarked }

class _AnnouncementsListScreenState extends State<AnnouncementsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  CICSProgramCategory? _selectedProgramFilter;
  _NoticeFilterTab _activeTab = _NoticeFilterTab.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openDetails(Announcement item) {
    showAnnouncementDetailModal(
      context,
      announcementId: item.id,
      repo: widget.repo,
      session: widget.session,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.session.role == UserRole.admin;
    final scopedList = widget.repo.announcementsForSession(widget.session);
    final publishedCount =
        scopedList.where((item) => item.isPublished).length;
    final draftsCount = scopedList.where((item) => item.isDraft).length;
    final bookmarkedCount =
        scopedList.where((item) => item.isBookmarked).length;

    final availablePrograms = isAdmin
        ? CICSProgramCategory.values
        : [
            CICSProgramCategory.allCics,
            if (widget.session.enrolledProgram != null &&
                widget.session.enrolledProgram != CICSProgramCategory.allCics)
              widget.session.enrolledProgram!,
          ];

    final filtered = scopedList.where((item) {
      final matchesTab = switch (_activeTab) {
        _NoticeFilterTab.all => true,
        _NoticeFilterTab.published => item.isPublished,
        _NoticeFilterTab.drafts => item.isDraft,
        _NoticeFilterTab.bookmarked => item.isBookmarked,
      };
      final matchesProg = _selectedProgramFilter == null ||
          item.programCategory == _selectedProgramFilter;
      final matchesQuery = _query.isEmpty ||
          item.title.toLowerCase().contains(_query.toLowerCase()) ||
          item.programCategory.code
              .toLowerCase()
              .contains(_query.toLowerCase()) ||
          item.programCategory.fullName
              .toLowerCase()
              .contains(_query.toLowerCase()) ||
          item.referenceCode.toLowerCase().contains(_query.toLowerCase());
      return matchesTab && matchesProg && matchesQuery;
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 780;
        final horizontalPad = isWide ? 24.0 : 16.0;

        final statusTabs = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFE9EDF4),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusTabButton(
                  label: 'All',
                  count: scopedList.length,
                  isSelected: _activeTab == _NoticeFilterTab.all,
                  onTap: () =>
                      setState(() => _activeTab = _NoticeFilterTab.all),
                ),
                if (isAdmin) ...[
                  _StatusTabButton(
                    label: 'Published',
                    count: publishedCount,
                    isSelected: _activeTab == _NoticeFilterTab.published,
                    onTap: () => setState(
                      () => _activeTab = _NoticeFilterTab.published,
                    ),
                  ),
                  _StatusTabButton(
                    label: 'Drafts',
                    count: draftsCount,
                    isSelected: _activeTab == _NoticeFilterTab.drafts,
                    onTap: () =>
                        setState(() => _activeTab = _NoticeFilterTab.drafts),
                  ),
                ],
                _StatusTabButton(
                  label: 'Bookmarked',
                  count: bookmarkedCount,
                  icon: Icons.bookmark_rounded,
                  isSelected: _activeTab == _NoticeFilterTab.bookmarked,
                  onTap: () => setState(
                    () => _activeTab = _NoticeFilterTab.bookmarked,
                  ),
                ),
              ],
            ),
          ),
        );

        final searchField = TextField(
          controller: _searchController,
          onChanged: (val) => setState(() => _query = val.trim()),
          decoration: InputDecoration(
            hintText: 'Search by title, reference code, or keyword...',
            hintStyle: TextStyle(fontSize: 13.5, color: Colors.grey.shade500),
            prefixIcon: const Icon(Icons.search, size: 20),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide:
                  const BorderSide(color: Color(0xFF081E3F), width: 1.5),
            ),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
        );

        final programDropdown = Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: _selectedProgramFilter != null
                  ? const Color(0xFF081E3F)
                  : Colors.grey.shade300,
              width: _selectedProgramFilter != null ? 1.5 : 1,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<CICSProgramCategory?>(
              value: _selectedProgramFilter,
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF081E3F),
              ),
              items: [
                const DropdownMenuItem<CICSProgramCategory?>(
                  value: null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.filter_list_rounded,
                          size: 16, color: Color(0xFF081E3F)),
                      SizedBox(width: 8),
                      Text('All Programs'),
                    ],
                  ),
                ),
                ...availablePrograms.map(
                  (prog) => DropdownMenuItem<CICSProgramCategory?>(
                    value: prog,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(prog.icon, size: 16, color: prog.color),
                        const SizedBox(width: 8),
                        Text(
                          prog == CICSProgramCategory.allCics
                              ? 'College-Wide'
                              : prog.code,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              onChanged: (val) => setState(() => _selectedProgramFilter = val),
            ),
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                isWide ? 24 : 16,
                horizontalPad,
                14,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: statusTabs),
                      if (isWide)
                        Text(
                          'Showing ${filtered.length} notice(s)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (isWide)
                    Row(
                      children: [
                        Expanded(child: searchField),
                        const SizedBox(width: 12),
                        programDropdown,
                      ],
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        searchField,
                        const SizedBox(height: 10),
                        programDropdown,
                      ],
                    ),
                ],
              ),
            ),

            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        _activeTab == _NoticeFilterTab.bookmarked
                            ? 'No bookmarked CICS notices yet.'
                            : _activeTab == _NoticeFilterTab.drafts
                                ? 'No saved draft notices.'
                                : 'No matching CICS announcements found.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    )
                  : isWide
                      ? GridView.builder(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPad,
                            4,
                            horizontalPad,
                            32,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            mainAxisExtent: 195,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            return AnnouncementCard(
                              announcement: item,
                              isAdmin: isAdmin,
                              onBookmarkToggle: () =>
                                  widget.repo.toggleBookmark(item.id),
                              onEdit: widget.onEditNotice != null
                                  ? () => widget.onEditNotice!(item)
                                  : null,
                              onDelete: widget.onDeleteNotice != null
                                  ? () => widget.onDeleteNotice!(item)
                                  : null,
                              onTap: () => _openDetails(item),
                            );
                          },
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 84),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AnnouncementCard(
                                announcement: item,
                                isAdmin: isAdmin,
                                onBookmarkToggle: () =>
                                    widget.repo.toggleBookmark(item.id),
                                onEdit: widget.onEditNotice != null
                                    ? () => widget.onEditNotice!(item)
                                    : null,
                                onDelete: widget.onDeleteNotice != null
                                    ? () => widget.onDeleteNotice!(item)
                                    : null,
                                onTap: () => _openDetails(item),
                              ),
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }
}

class _StatusTabButton extends StatelessWidget {
  final String label;
  final int count;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusTabButton({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected
                    ? const Color(0xFFB5892E)
                    : Colors.grey.shade600,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? const Color(0xFF081E3F)
                    : Colors.grey.shade700,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF081E3F)
                    : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : Colors.grey.shade800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}