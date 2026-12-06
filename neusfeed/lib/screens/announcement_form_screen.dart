import 'dart:ui';
import 'package:flutter/material.dart';

import '../data/announcement_repository.dart';
import '../models/announcement.dart';
import '../models/cics_program_category.dart';
import '../models/user_session.dart';

// ============================================================================
// FLOATING MODAL HELPER (Translucent Blurred Backdrop + Centered Card)
// ============================================================================
Future<bool?> showAnnouncementModal(
  BuildContext context, {
  required AnnouncementRepository repo,
  required UserSession session,
  Announcement? existingAnnouncement,
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss CICS Notice Modal',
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
              child: AnnouncementFormScreen(
                repo: repo,
                session: session,
                existingAnnouncement: existingAnnouncement,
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
// SCREEN 4: ADMIN CREATE / EDIT CICS ANNOUNCEMENT (Floating Card + Full Screen)
// ============================================================================
class AnnouncementFormScreen extends StatefulWidget {
  final AnnouncementRepository repo;
  final UserSession session;
  final Announcement? existingAnnouncement;
  final bool isModal;

  const AnnouncementFormScreen({
    super.key,
    required this.repo,
    required this.session,
    this.existingAnnouncement,
    this.isModal = true,
  });

  @override
  State<AnnouncementFormScreen> createState() => _AnnouncementFormScreenState();
}

class _AnnouncementFormScreenState extends State<AnnouncementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _contentController;
  late CICSProgramCategory _selectedProgram;
  late bool _isUrgent;
  bool _isSaving = false;

  bool get _isEditing => widget.existingAnnouncement != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingAnnouncement;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _authorController = TextEditingController(
      text: existing?.author ?? 'Office of the CICS Dean',
    );
    _contentController = TextEditingController(text: existing?.content ?? '');
    _selectedProgram = existing?.programCategory ?? CICSProgramCategory.allCics;
    _isUrgent = existing?.isUrgent ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submitForm({required NoticeStatus targetStatus}) async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      if (_isEditing) {
        await widget.repo.updateAnnouncement(
          id: widget.existingAnnouncement!.id,
          title: _titleController.text,
          content: _contentController.text,
          author: _authorController.text,
          programCategory: _selectedProgram,
          isUrgent: _isUrgent,
          status: targetStatus,
        );
      } else {
        await widget.repo.createAnnouncement(
          title: _titleController.text,
          content: _contentController.text,
          author: _authorController.text,
          programCategory: _selectedProgram,
          isUrgent: _isUrgent,
          status: targetStatus,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);

      final actionMsg = targetStatus == NoticeStatus.draft
          ? 'Saved "${_titleController.text.trim()}" to Drafts.'
          : _isEditing
              ? 'CICS notice updated and synced live.'
              : 'Published to ${_selectedProgram.code} students.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF081E3F),
          content: Text(actionMsg),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade800,
          content: Text('Failed to save to Firestore: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  InputDecoration _cleanInputDecoration({
    required String label,
    String? hint,
    Widget? prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF081E3F), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    final formFields = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            decoration: _cleanInputDecoration(
              label: 'Title',
              hint: ' ',
            ),
            validator: (val) => (val == null || val.trim().isEmpty)
                ? 'Headline is required.'
                : null,
          ),
          const SizedBox(height: 16),

          LayoutBuilder(
            builder: (context, constraints) {
              final stackFields = constraints.maxWidth < 460;

              final programDropdown =
                  DropdownButtonFormField<CICSProgramCategory>(
                value: _selectedProgram,
                isExpanded: true,
                decoration: _cleanInputDecoration(
                  label: 'Target Program *',
                ),
                items: CICSProgramCategory.values
                    .map(
                      (prog) => DropdownMenuItem(
                        value: prog,
                        child: Row(
                          children: [
                            Icon(prog.icon, size: 17, color: prog.color),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                prog == CICSProgramCategory.allCics
                                    ? 'All CICS Programs'
                                    : '${prog.code} – ${prog.fullName}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedProgram = val);
                },
              );

              final issuerField = TextFormField(
                controller: _authorController,
                textCapitalization: TextCapitalization.words,
                decoration: _cleanInputDecoration(
                  label: 'Issuing Office *',
                  hint: 'e.g., Office of the CICS Dean',
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Issuing office is required.'
                    : null,
              );

              if (stackFields) {
                return Column(
                  children: [
                    programDropdown,
                    const SizedBox(height: 16),
                    issuerField,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: programDropdown),
                  const SizedBox(width: 12),
                  Expanded(child: issuerField),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          TextFormField(
            controller: _contentController,
            maxLines: 5,
            minLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: _cleanInputDecoration(
              label: 'Details ',
              hint:
                  ' ',
            ),
            validator: (val) => (val == null || val.trim().isEmpty)
                ? 'Announcement content is required.'
                : null,
          ),
          const SizedBox(height: 14),

          InkWell(
            onTap: () => setState(() => _isUrgent = !_isUrgent),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _isUrgent
                    ? const Color(0xFFFFF5F5)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isUrgent
                      ? const Color(0xFFE57373)
                      : Colors.grey.shade300,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 20,
                    color: _isUrgent
                        ? const Color(0xFFB71C1C)
                        : Colors.grey.shade600,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mark as Urgent CICS Advisory',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _isUrgent
                                ? const Color(0xFFB71C1C)
                                : const Color(0xFF1F2937),
                          ),
                        ),
                        Text(
                          'Highlights notice in red at the top of the student feed',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _isUrgent,
                    activeColor: const Color(0xFFB71C1C),
                    onChanged: (val) => setState(() => _isUrgent = val),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final actionButtons = Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 46,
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
              onPressed: _isSaving
                  ? null
                  : () => _submitForm(targetStatus: NoticeStatus.draft),
              icon: const Icon(Icons.edit_note_rounded, size: 19),
              label: const Text(
                'Save as Draft',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 46,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF081E3F),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _isSaving
                  ? null
                  : () => _submitForm(targetStatus: NoticeStatus.published),
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 17),
              label: Text(
                _isEditing && widget.existingAnnouncement!.isPublished
                    ? 'Save Changes'
                    : 'Publish Notice',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    if (widget.isModal) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: screenHeight * 0.88,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(22, 16, 14, 16),
                color: const Color(0xFF081E3F),
                child: Row(
                  children: [
                    const Icon(
                      Icons.campaign_rounded,
                      color: Color(0xFFFFD54F),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEditing
                            ? 'Edit Notice'
                            : 'Create Notice',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                        size: 22,
                      ),
                      onPressed: () => Navigator.pop(context, false),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: formFields,
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFBFD),
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: actionButtons,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F9),
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Notice' : 'Create Notice'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    formFields,
                    const SizedBox(height: 22),
                    actionButtons,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}