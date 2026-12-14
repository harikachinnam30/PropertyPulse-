import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/property_model.dart';
import '../../repositories/booking_repository.dart';
import '../../core/theme/app_theme.dart';

class BookPropertyScreen extends StatefulWidget {
  final Property property;

  const BookPropertyScreen({super.key, required this.property});

  @override
  State<BookPropertyScreen> createState() => _BookPropertyScreenState();
}

class _BookPropertyScreenState extends State<BookPropertyScreen> {
  DateTime _date = DateTime.now().add(const Duration(days: 1));

  int? _hour;
  bool _loading = false;

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final result = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
    );

    if (result != null && mounted) {
      setState(() {
        _date = result;
        _hour = null;
      });
    }
  }

  Future<void> _confirm() async {
    if (_hour == null || _loading) return;

    final appointment = DateTime(_date.year, _date.month, _date.day, _hour!);

    setState(() => _loading = true);

    try {
      await BookingRepository().book(widget.property, appointment);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Viewing booked successfully')),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError
                ? error.message
                : 'Booking unavailable. Try another slot.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Schedule a viewing')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.calendar_month, color: Colors.white, size: 40),
                const SizedBox(height: 14),
                Text(
                  widget.property.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.property.city,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Select a date',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loading ? null : _selectDate,
            icon: const Icon(Icons.calendar_today),
            label: Text(DateFormat('EEEE, MMMM d, yyyy').format(_date)),
          ),
          const SizedBox(height: 28),
          const Text(
            'Select a time',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text('One-hour viewing slots. Device local time.'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [9, 10, 11, 12, 13, 14, 15, 16].map((hour) {
              final time = DateTime(_date.year, _date.month, _date.day, hour);

              return ChoiceChip(
                label: Text(DateFormat('h:mm a').format(time)),
                selected: _hour == hour,
                onSelected: _loading || !time.isAfter(DateTime.now())
                    ? null
                    : (_) {
                        setState(() => _hour = hour);
                      },
              );
            }).toList(),
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: _hour == null || _loading ? null : _confirm,
            icon: const Icon(Icons.event_available),
            label: Text(_loading ? 'Confirming...' : 'Confirm appointment'),
          ),
        ],
      ),
    );
  }
}
