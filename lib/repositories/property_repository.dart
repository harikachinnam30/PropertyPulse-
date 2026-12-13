import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/property_model.dart';

class PropertyRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _properties =>
      _db.collection('properties');

  Stream<List<Property>> getPublishedProperties() {
    return _properties
        .where('status', isEqualTo: 'published')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Property.fromFirestore).toList());
  }

  Stream<List<Property>> getSellerProperties(String sellerId) {
    return _properties
        .where('sellerId', isEqualTo: sellerId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Property.fromFirestore).toList());
  }

  Future<void> createProperty(Property property) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != property.sellerId) {
      throw StateError('Unauthorized operation');
    }

    if (property.price <= 0 || property.area <= 0) {
      throw ArgumentError('Price and area must be positive');
    }

    await _properties.add({
      ...property.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateProperty(Property property) async {
    await _properties.doc(property.id).update({
      ...property.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> archiveProperty(String id) async {
    await _properties.doc(id).update({
      'status': 'archived',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
