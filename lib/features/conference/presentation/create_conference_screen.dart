import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/conference_model.dart';
import '../data/conference_service.dart';

class CreateConferenceScreen extends StatefulWidget {
  final CommunityConference? conference; // Optional for edit mode
  const CreateConferenceScreen({super.key, this.conference});

  @override
  State<CreateConferenceScreen> createState() => _CreateConferenceScreenState();
}

class _CreateConferenceScreenState extends State<CreateConferenceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _linkController = TextEditingController();
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _selectedPlatform = 'Google Meet';
  String _selectedCategory = 'General';
  bool _isLoading = false;

  final List<String> _platforms = [
    'Google Meet',
    'Zoom',
    'Microsoft Teams',
    'YouTube',
    'Discord',
    'Other',
  ];
  final List<String> _categories = [
    'General',
    'Mobile',
    'AI',
    'Web',
    'Cloud',
    'DevOps',
    'Design',
  ];

  bool get _isEditMode => widget.conference != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      // Pre-populate fields
      _titleController.text = widget.conference!.title;
      _descriptionController.text = widget.conference!.description;
      _linkController.text = widget.conference!.meetingLink;
      _selectedPlatform = widget.conference!.platform;
      _selectedCategory = widget.conference!.category;
      _selectedDate = widget.conference!.startTime;
      _selectedTime = TimeOfDay.fromDateTime(widget.conference!.startTime);
      _dateController.text = DateFormat('MMM d, yyyy').format(_selectedDate!);
      // Don't format time here - will be done in build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _timeController.text = _selectedTime!.format(context);
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _linkController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('MMM d, yyyy').format(picked);
      });
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _timeController.text = picked.format(context);
      });
    }
  }

  Future<void> _saveConference() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select date and time')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final startTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        _selectedTime!.hour,
        _selectedTime!.minute,
      );

      final user = FirebaseAuth.instance.currentUser;

      final conference = CommunityConference(
        id: _isEditMode ? widget.conference!.id : const Uuid().v4(),
        title: _titleController.text.trim(),
        hostName: _isEditMode
            ? widget.conference!.hostName
            : (user?.displayName ?? 'Community Member'),
        hostId: _isEditMode ? widget.conference!.hostId : (user?.uid ?? ''),
        platform: _selectedPlatform,
        meetingLink: _linkController.text.trim(),
        language: 'English',
        startTime: startTime,
        timeZone: DateTime.now().timeZoneName,
        interestedUserIds: _isEditMode
            ? widget.conference!.interestedUserIds
            : [],
        category: _selectedCategory,
        description: _descriptionController.text.trim(),
      );

      if (_isEditMode) {
        await ConferenceService().updateConference(conference);
      } else {
        await ConferenceService().createConference(conference);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode ? 'Conference updated!' : 'Conference created!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1929),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _isEditMode ? 'Edit Conference' : 'Create Conference',
          style: const TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Title
              TextFormField(
                controller: _titleController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Conference Title'),
                validator: (v) => v!.isEmpty ? 'Title is required' : null,
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descriptionController,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: _inputDecoration('Description'),
                validator: (v) => v!.isEmpty ? 'Description is required' : null,
              ),
              const SizedBox(height: 16),

              // Date & Time Row
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _dateController,
                      style: const TextStyle(color: Colors.white),
                      readOnly: true,
                      onTap: _selectDate,
                      decoration: _inputDecoration(
                        'Date',
                        icon: Icons.calendar_today,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _timeController,
                      style: const TextStyle(color: Colors.white),
                      readOnly: true,
                      onTap: _selectTime,
                      decoration: _inputDecoration(
                        'Time',
                        icon: Icons.access_time,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Platform Dropdown
              DropdownButtonFormField<String>(
                value: _selectedPlatform,
                dropdownColor: const Color(0xFF1E293B),
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Platform'),
                items: _platforms
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedPlatform = v!),
              ),
              const SizedBox(height: 16),

              // Link
              TextFormField(
                controller: _linkController,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Meeting Link', icon: Icons.link),
                validator: (v) => v!.isEmpty ? 'Link is required' : null,
              ),
              const SizedBox(height: 16),

              // Category Dropdown
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                dropdownColor: const Color(0xFF1E293B),
                style: const TextStyle(color: Colors.white),
                decoration: _inputDecoration('Category'),
                items: _categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedCategory = v!),
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveConference,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2196F3),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _isEditMode
                              ? 'Update Conference'
                              : 'Create Conference',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, {IconData? icon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.grey),
      prefixIcon: icon != null ? Icon(icon, color: Colors.grey) : null,
      filled: true,
      fillColor: const Color(0xFF1E293B),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2196F3)),
      ),
    );
  }
}
