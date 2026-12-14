import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../repositories/booking_repository.dart';
import '../../core/theme/app_theme.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final _repository = BookingRepository();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _bookings;

  @override
  void initState() {
    super.initState();
    _bookings = _repository.watchBookings();
  }

  Future<void> _cancel(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel appointment?'),
        content: const Text('This viewing will be marked as cancelled.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep appointment'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel appointment'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _repository.cancel(id);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to cancel appointment')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _bookings,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Unable to load appointments'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final bookings = snapshot.data!.docs.toList();

        bookings.sort((a, b) {
          final first = a.data()['appointmentAt'] as Timestamp;
          final second = b.data()['appointmentAt'] as Timestamp;

          return first.compareTo(second);
        });

        if (bookings.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  size: 70,
                  color: AppTheme.primary,
                ),
                SizedBox(height: 16),
                Text('No appointments yet', style: TextStyle(fontSize: 22)),
                Text('Your property viewings appear here.'),
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Your appointments',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ...bookings.map((booking) {
              final data = booking.data();

              final date = (data['appointmentAt'] as Timestamp)
                  .toDate()
                  .toLocal();

              final cancelled = data['status'] == 'cancelled';

              final past = date.isBefore(DateTime.now());

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.home_work_outlined,
                            color: AppTheme.primary,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${data['propertyTitle']}',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(DateFormat('EEEE, MMMM d, yyyy').format(date)),
                      const SizedBox(height: 8),
                      Text(DateFormat('h:mm a').format(date)),
                      const SizedBox(height: 12),
                      Chip(
                        label: Text(
                          cancelled
                              ? 'Cancelled'
                              : past
                              ? 'Past appointment'
                              : 'Confirmed',
                        ),
                      ),
                      if (!cancelled && !past)
                        TextButton.icon(
                          onPressed: () => _cancel(booking.id),
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('Cancel viewing'),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
