import 'package:flutter/material.dart';

import '../../models/event.dart';
import '../../services/auth_service_backend.dart';
import '../../services/event_service_backend.dart';
import '../../theme/app_colors.dart';
import 'admin_access_denied.dart';

class AdminEventFormScreen extends StatefulWidget {
  final Event? event;

  const AdminEventFormScreen({super.key, this.event});

  @override
  State<AdminEventFormScreen> createState() => _AdminEventFormScreenState();
}

class _AdminEventFormScreenState extends State<AdminEventFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;
  late final TextEditingController _locationController;
  late final TextEditingController _totalSeatsController;
  late final TextEditingController _priceController;
  late final TextEditingController _vipPriceController;
  late final TextEditingController _imageUrlController;
  late final TextEditingController _studentPriceController;

  late String _selectedEventType;
  late String _selectedCurrency;
  late String _selectedEventScope;
  late bool _hasVipPricing;
  late bool _hasStudentPricing;
  late bool _requiresStudentId;

  bool _isLoading = false;
  String _error = '';

  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    _titleController = TextEditingController(text: event?.title ?? '');
    _descriptionController =
        TextEditingController(text: event?.description ?? '');
    _selectedEventType = _eventTypeValue(event?.eventType ?? EventType.festival);
    _selectedEventScope = event?.eventScope ?? 'national';
    _selectedCurrency = event?.currency ?? 'ALL';
    _startDateController = TextEditingController(
      text: event != null ? _formatDateTimeLocal(event.dateTime) : '',
    );
    _endDateController = TextEditingController(
      text: event != null
          ? _formatDateTimeLocal(event.dateTime.add(const Duration(hours: 3)))
          : '',
    );
    _locationController = TextEditingController(text: event?.location ?? '');
    _totalSeatsController = TextEditingController(
      text: event?.totalTickets.toString() ?? '',
    );
    _priceController = TextEditingController(
      text: event != null ? event.price.toStringAsFixed(2) : '',
    );
    _vipPriceController = TextEditingController(
      text: event?.vipPrice?.toStringAsFixed(2) ?? '',
    );
    _imageUrlController = TextEditingController(text: event?.imageUrl ?? '');
    _studentPriceController = TextEditingController(
      text: event?.studentPrice?.toStringAsFixed(2) ?? '',
    );
    _hasVipPricing = event?.vipPrice != null;
    _hasStudentPricing = event?.studentPrice != null;
    _requiresStudentId = event?.requiresStudentId ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _locationController.dispose();
    _totalSeatsController.dispose();
    _priceController.dispose();
    _vipPriceController.dispose();
    _imageUrlController.dispose();
    _studentPriceController.dispose();
    super.dispose();
  }

  String _eventTypeValue(EventType eventType) {
    switch (eventType) {
      case EventType.sports:
        return 'sports';
      case EventType.cinema:
        return 'cinema';
      case EventType.festival:
        return 'festival';
    }
  }

  String _formatDateTimeLocal(DateTime value) {
    final local = value.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$minute';
  }

  DateTime? _parseDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    return DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
  }

  Future<void> _submit() async {
    setState(() {
      _error = '';
      _isLoading = true;
    });

    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final eventType = _selectedEventType;
    final startDate = _parseDate(_startDateController.text);
    final endDate = _parseDate(_endDateController.text);
    final location = _locationController.text.trim();
    final totalSeats = int.tryParse(_totalSeatsController.text.trim());
    final price = double.tryParse(_priceController.text.trim());
    final vipPrice =
        _hasVipPricing ? double.tryParse(_vipPriceController.text.trim()) : null;
    final imageUrl = _imageUrlController.text.trim();
    final studentPrice = _hasStudentPricing
        ? double.tryParse(_studentPriceController.text.trim())
        : null;

    if (title.isEmpty || description.isEmpty || location.isEmpty) {
      setState(() {
        _error = 'Please fill in all required fields.';
        _isLoading = false;
      });
      return;
    }
    if (startDate == null || endDate == null) {
      setState(() {
        _error = 'Please enter valid dates like 2026-03-18 19:30.';
        _isLoading = false;
      });
      return;
    }
    if (endDate.isBefore(startDate)) {
      setState(() {
        _error = 'End date must be after start date.';
        _isLoading = false;
      });
      return;
    }
    if (totalSeats == null || totalSeats <= 0 || price == null || price < 0) {
      setState(() {
        _error = 'Please enter valid numbers for seats and price.';
        _isLoading = false;
      });
      return;
    }
    if (_hasStudentPricing && (studentPrice == null || studentPrice < 0)) {
      setState(() {
        _error = 'Please enter a valid student entry price.';
        _isLoading = false;
      });
      return;
    }
    if (_hasVipPricing && (vipPrice == null || vipPrice < 0)) {
      setState(() {
        _error = 'Please enter a valid VIP price.';
        _isLoading = false;
      });
      return;
    }

    try {
      final success = _isEditing
          ? await EventServiceBackend.updateEvent(
              eventId: widget.event!.id,
              title: title,
              description: description,
              eventType: eventType,
              startDate: startDate,
              endDate: endDate,
              location: location,
              totalSeats: totalSeats,
              pricePerSeat: price,
              currency: _selectedCurrency,
              vipPrice: vipPrice,
              imageUrl: imageUrl.isEmpty ? null : imageUrl,
              studentPrice: studentPrice,
              requiresStudentId: _hasStudentPricing && _requiresStudentId,
              eventScope: _selectedEventScope,
            )
          : await EventServiceBackend.createEvent(
              title: title,
              description: description,
              eventType: eventType,
              startDate: startDate,
              endDate: endDate,
              location: location,
              totalSeats: totalSeats,
              pricePerSeat: price,
              currency: _selectedCurrency,
              vipPrice: vipPrice,
              imageUrl: imageUrl.isEmpty ? null : imageUrl,
              studentPrice: studentPrice,
              requiresStudentId: _hasStudentPricing && _requiresStudentId,
              eventScope: _selectedEventScope,
            );

      if (success && mounted) {
        Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _error = 'Failed to save event.';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = AuthServiceBackend();
    if (!authService.isAdmin) {
      return const AdminAccessDeniedScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Event' : 'Create Event'),
        backgroundColor: AppColors.primaryOrange,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _Field(label: 'Title', controller: _titleController),
            _Field(label: 'Description', controller: _descriptionController),
            _buildSeatingLayoutField(),
            _buildEventScopeField(),
            _Field(
                label: 'Start Date (YYYY-MM-DD HH:MM)',
                controller: _startDateController),
            _Field(
                label: 'End Date (YYYY-MM-DD HH:MM)',
                controller: _endDateController),
            _Field(label: 'Location', controller: _locationController),
            _Field(
              label: _selectedEventType == 'festival' ? 'Capacity' : 'Total Seats',
              controller: _totalSeatsController,
              keyboardType: TextInputType.number,
            ),
            _Field(
              label: 'Regular Entry Price',
              controller: _priceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            _buildCurrencyField(),
            _buildVipPricingSection(),
            _buildStudentPricingSection(),
            _Field(
                label: 'Image URL or Asset Path',
                controller: _imageUrlController),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_error, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(AppColors.white),
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        _isEditing ? 'Save Event' : 'Create Event',
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeatingLayoutField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _selectedEventType,
        decoration: InputDecoration(
          labelText: 'Seating Layout',
          filled: true,
          fillColor: AppColors.orange10,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
        items: const [
          DropdownMenuItem(
            value: 'festival',
            child: Text('Festival / General Admission'),
          ),
          DropdownMenuItem(
            value: 'sports',
            child: Text('Stadium Seating'),
          ),
          DropdownMenuItem(
            value: 'cinema',
            child: Text('Cinema Seating'),
          ),
        ],
        onChanged: (value) {
          if (value == null) return;
          setState(() {
            _selectedEventType = value;
          });
        },
      ),
    );
  }

  Widget _buildEventScopeField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _selectedEventScope,
        decoration: InputDecoration(
          labelText: 'Event Scope',
          filled: true,
          fillColor: AppColors.orange10,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          helperText: 'Is this event available internationally or nationally?',
        ),
        items: const [
          DropdownMenuItem(
            value: 'national',
            child: Text('🇦🇱 National Event'),
          ),
          DropdownMenuItem(
            value: 'international',
            child: Text('🌍 International Event'),
          ),
        ],
        onChanged: (value) {
          if (value == null) return;
          setState(() {
            _selectedEventScope = value;
          });
        },
      ),
    );
  }

  Widget _buildStudentPricingSection() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.orange10,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.orange20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            value: _hasStudentPricing,
            contentPadding: EdgeInsets.zero,
            activeColor: AppColors.primaryOrange,
            title: const Text('Enable Student Pricing'),
            subtitle: const Text(
              'Optional. Use this only for events that offer a student rate.',
            ),
            onChanged: (value) {
              setState(() {
                _hasStudentPricing = value;
                if (!value) {
                  _studentPriceController.clear();
                  _requiresStudentId = false;
                }
              });
            },
          ),
          if (_hasStudentPricing) ...[
            const SizedBox(height: 8),
            _Field(
              label: 'Student Entry Price',
              controller: _studentPriceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            CheckboxListTile(
              value: _requiresStudentId,
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.primaryOrange,
              title: const Text('Require Student ID'),
              subtitle: const Text(
                'Only enable this for events where student pricing must be verified at entry.',
              ),
              onChanged: (value) {
                setState(() {
                  _requiresStudentId = value ?? false;
                });
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVipPricingSection() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.orange10,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.orange20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            value: _hasVipPricing,
            contentPadding: EdgeInsets.zero,
            activeColor: AppColors.primaryOrange,
            title: const Text('Enable VIP Pricing'),
            subtitle: const Text(
              'Optional. Turn this on only if the event has a VIP ticket.',
            ),
            onChanged: (value) {
              setState(() {
                _hasVipPricing = value;
                if (!value) {
                  _vipPriceController.clear();
                }
              });
            },
          ),
          if (_hasVipPricing) ...[
            const SizedBox(height: 8),
            _Field(
              label: 'VIP Price',
              controller: _vipPriceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCurrencyField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _selectedCurrency,
        decoration: InputDecoration(
          labelText: 'Currency',
          filled: true,
          fillColor: AppColors.orange10,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
        items: const [
          DropdownMenuItem(value: 'USD', child: Text('Dollar (USD)')),
          DropdownMenuItem(value: 'EUR', child: Text('Euro (EUR)')),
          DropdownMenuItem(value: 'ALL', child: Text('Lek (ALL)')),
        ],
        onChanged: (value) {
          if (value == null) return;
          setState(() {
            _selectedCurrency = value;
          });
        },
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  const _Field(
      {required this.label, required this.controller, this.keyboardType});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppColors.orange10,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}
