import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/property_model.dart';

class ChatRepository {
  final _db = FirebaseFirestore.instance;

  String get uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference<Map<String, dynamic>> get chats =>
      _db.collection('chats');

  Future<String> startChat(Property property) async {
    if (property.sellerId == uid) {
      throw StateError('Cannot message yourself');
    }

    final id = '${property.id}_$uid';
    final ref = chats.doc(id);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        transaction.set(ref, {
          'propertyId': property.id,
          'propertyTitle': property.title,
          'buyerId': uid,
          'sellerId': property.sellerId,
          'participants': [uid, property.sellerId],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'lastMessage': '',
        });
      }
    });

    return id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchChats() {
    return chats.where('participants', arrayContains: uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMessages(String chatId) {
    return chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots();
  }

  Future<void> sendMessage(String chatId, String message) async {
    final text = message.trim();

    if (text.isEmpty || text.length > 2000) {
      throw ArgumentError('Invalid message');
    }

    final chat = chats.doc(chatId);
    final messageRef = chat.collection('messages').doc();

    final batch = _db.batch();

    batch.set(messageRef, {
      'senderId': uid,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.update(chat, {
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }
}
