import '../../../core/l10n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';

import '../../../core/ui/buttons.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/events.dart';
import '../../../core/ui/fields.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/type.dart';
import '../categories.dart';
import '../data/conference_service.dart';
import '../event_logic.dart';
import '../models/conference_model.dart';

/// Host an event, or edit one when [conference] is given.
class CreateConferenceScreen extends StatefulWidget {
  final CommunityConference? conference;

  const CreateConferenceScreen({super.key, this.conference});

  @override
  State<CreateConferenceScreen> createState() => _CreateConferenceScreenState();
}

class _CreateConferenceScreenState extends State<CreateConferenceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _link = TextEditingController();
  final _date = TextEditingController();
  final _time = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  Duration _length = eventLength;
  String _platform = 'Google Meet';
  String _category = 'General';
  bool _saving = false;

  bool get _editing => widget.conference != null;

  @override
  void initState() {
    super.initState();
    final event = widget.conference;
    if (event == null) return;
    _title.text = event.title;
    _description.text = event.description;
    _link.text = event.meetingLink;
    _platform = eventPlatforms.contains(event.platform)
        ? event.platform
        : 'Other';
    _category = conferenceCategories.contains(event.category)
        ? event.category
        : 'General';
    _selectedDate = event.startTime;
    _selectedTime = TimeOfDay.fromDateTime(event.startTime);
    _length = event.end.difference(event.startTime);
    _date.text = DateFormat('MMM d, yyyy').format(event.startTime);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The time is formatted for the device's locale, which needs the context.
    if (_selectedTime != null && _time.text.isEmpty) {
      _time.text = _selectedTime!.format(context);
    }
  }

  @override
  void dispose() {
    for (final controller in [_title, _description, _link, _date, _time]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _selectedDate = picked;
      _date.text = DateFormat('MMM d, yyyy').format(picked);
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedTime = picked;
      _time.text = picked.format(context);
    });
  }

  DateTime? get _start {
    final date = _selectedDate, time = _selectedTime;
    if (date == null || time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _preview() async {
    final start = _start ?? DateTime.now().add(const Duration(days: 1));
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('Preview'),
              const SizedBox(height: 12),
              EventCard(
                title: _title.text.trim().isEmpty
                    ? 'Your event title'
                    : _title.text.trim(),
                category: _category,
                categoryColor: categoryColor(_category),
                platform: _platform,
                startTime: start,
                meta:
                    '${weekdayTime(start)} · '
                    '${FirebaseAuth.instance.currentUser?.displayName ?? 'You'} · '
                    '0 going',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final start = _start;
    if (start == null) return _say('Please select date and time');

    setState(() => _saving = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final old = widget.conference;
      final event = CommunityConference(
        id: old?.id ?? const Uuid().v4(),
        title: _title.text.trim(),
        hostName: old?.hostName ?? (user?.displayName ?? 'Community Member'),
        hostId: old?.hostId ?? (user?.uid ?? ''),
        platform: _platform,
        meetingLink: _link.text.trim(),
        language: 'English',
        startTime: start,
        endTime: start.add(_length),
        timeZone: DateTime.now().timeZoneName,
        interestedUserIds: old?.interestedUserIds ?? [],
        category: _category,
        description: _description.text.trim(),
      );
      final service = ConferenceService();
      if (_editing) {
        await service.updateConference(event);
      } else {
        await service.createConference(event);
      }
      if (!mounted) return;
      Navigator.pop(context);
      _say(_editing ? 'Event updated' : 'Event published');
    } catch (e) {
      _say('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: c.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Close',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(LucideIcons.x),
        ),
        title: Text(
          _editing ? 'Edit event' : 'Host an event',
          style: text.titleLarge,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            AppTextField(
                              label: 'Title',
                              hint: 'What is it about?',
                              controller: _title,
                              validator: (v) => (v ?? '').trim().isEmpty
                                  ? 'Title is required'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Description',
                              controller: _description,
                              maxLines: 4,
                              validator: (v) => (v ?? '').trim().isEmpty
                                  ? 'Description is required'
                                  : null,
                            ),
                            const SizedBox(height: 20),
                            _label('Category'),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Wrap(
                                spacing: 8,
                                children: [
                                  for (final category in conferenceCategories)
                                    AppChip(
                                      label: category,
                                      dot: categoryColor(category),
                                      selected: _category == category,
                                      onTap: () =>
                                          setState(() => _category = category),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            _label('Where'),
                            _platforms(context),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Meeting link',
                              hint: 'https://…',
                              controller: _link,
                              icon: LucideIcons.link,
                              keyboardType: TextInputType.url,
                              validator: (v) => (v ?? '').trim().isEmpty
                                  ? 'Link is required'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: AppTextField(
                                    label: 'Date',
                                    controller: _date,
                                    icon: LucideIcons.calendar,
                                    readOnly: true,
                                    onTap: _pickDate,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: AppTextField(
                                    label: 'Time',
                                    controller: _time,
                                    icon: LucideIcons.clock,
                                    readOnly: true,
                                    onTap: _pickTime,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const SectionLabel('Length'),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final length in {...eventLengths, _length})
                                  AppChip(
                                    label: lengthLabel(length),
                                    selected: _length == length,
                                    onTap: () =>
                                        setState(() => _length = length),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.divider)),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Row(
                    children: [
                      AppButton(
                        label: context.tr('Preview'),
                        kind: AppButtonKind.soft,
                        onPressed: _preview,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppButton(
                          label: _editing ? 'Update event' : 'Publish event',
                          expand: true,
                          loading: _saving,
                          onPressed: _save,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppType.body(
          13.5,
          weight: FontWeight.w600,
        ).copyWith(color: context.colors.textSecondary),
      ),
    ),
  );

  /// Three tiles per row; the chosen one has a primary border.
  Widget _platforms(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final platform in eventPlatforms)
              SizedBox(
                width: width,
                child: Semantics(
                  button: true,
                  selected: _platform == platform,
                  child: InkWell(
                    onTap: () => setState(() => _platform = platform),
                    borderRadius: BorderRadius.circular(AppRadius.button),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      constraints: const BoxConstraints(minHeight: 64),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _platform == platform
                            ? c.primarySoft
                            : c.surface,
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        border: Border.all(
                          color: _platform == platform ? c.primary : c.border,
                          width: _platform == platform ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: platformColor(platform),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            platform,
                            textAlign: TextAlign.center,
                            style: AppType.body(
                              12.5,
                              weight: FontWeight.w600,
                            ).copyWith(color: c.text),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
