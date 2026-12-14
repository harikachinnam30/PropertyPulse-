import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoritesRepository {
  CollectionReference<Map<String, dynamic>> get _favorites {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('Sign in required');
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('favorites');
  }

  Stream<Set<String>> watchFavorites() {
    return _favorites.snapshots().map(
      (snapshot) => snapshot.docs.map((doc) => doc.id).toSet(),
    );
  }

  Future<void> toggleFavorite(String propertyId) async {
    final ref = _favorites.doc(propertyId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (snapshot.exists) {
        transaction.delete(ref);
      } else {
        transaction.set(ref, {
          'propertyId': propertyId,
          'savedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}
