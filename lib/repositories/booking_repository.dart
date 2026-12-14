import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/property_model.dart';

class BookingRepository {
  final _db = FirebaseFirestore.instance;

  String get uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference<Map<String, dynamic>> get bookings =>
      _db.collection('bookings');

  Future<void> book(Property property, DateTime date) async {
    if (!date.isAfter(DateTime.now())) {
      throw StateError('Select a future appointment');
    }

    if (property.sellerId == uid) {
      throw StateError('Cannot book your own property');
    }

    final slot = date.toUtc().millisecondsSinceEpoch ~/ 60000;
    final id = '${property.id}_$slot';
    final ref = bookings.doc(id);

    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(ref);

      if (existing.exists) {
        throw StateError('This time slot is unavailable');
      }

      transaction.set(ref, {
        'propertyId': property.id,
        'propertyTitle': property.title,
        'buyerId': uid,
        'sellerId': property.sellerId,
        'participants': [uid, property.sellerId],
        'slot': slot,
        'appointmentAt': Timestamp.fromDate(date),
        'status': 'confirmed',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchBookings() {
    return bookings.where('participants', arrayContains: uid).snapshots();
  }

  Future<void> cancel(String id) async {
    await bookings.doc(id).update({'status': 'cancelled'});
  }
}
