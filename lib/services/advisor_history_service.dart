import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// One saved message of an advisor chat. Photos are not saved,
// only how many photos were sent with the message.
class SavedAdvisorMessage {
  final String text;
  final bool isUser;
  final int photoCount;

  SavedAdvisorMessage(this.text, this.isUser, this.photoCount);
}

// Short info about a chat for the chats list.
class AdvisorChatInfo {
  final String id;
  final String title;
  final DateTime? updatedAt;

  AdvisorChatInfo(this.id, this.title, this.updatedAt);
}

// Saves the advisor chats in Firestore:
// users/{uid}/advisorChats/{chatId}/messages/{messageId}
class AdvisorHistoryService {
  CollectionReference<Map<String, dynamic>>? get _chats {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('advisorChats');
  }

  // the chats of the student, newest first
  Future<List<AdvisorChatInfo>> listChats() async {
    final chats = _chats;
    if (chats == null) return [];
    final snap =
        await chats.orderBy('updatedAt', descending: true).limit(30).get();
    return snap.docs.map((d) {
      final data = d.data();
      final t = data['updatedAt'];
      return AdvisorChatInfo(
        d.id,
        (data['title'] ?? '') as String,
        t is Timestamp ? t.toDate() : null,
      );
    }).toList();
  }

  // id of the last chat the student used (null if there is none)
  Future<String?> latestChatId() async {
    final chats = _chats;
    if (chats == null) return null;
    final snap =
        await chats.orderBy('updatedAt', descending: true).limit(1).get();
    return snap.docs.isEmpty ? null : snap.docs.first.id;
  }

  Future<List<SavedAdvisorMessage>> loadMessages(String chatId) async {
    final chats = _chats;
    if (chats == null) return [];
    final snap = await chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .get();
    return snap.docs.map((d) {
      final data = d.data();
      return SavedAdvisorMessage(
        (data['text'] ?? '') as String,
        data['isUser'] == true,
        (data['photoCount'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  // makes a new chat, the title is the first question
  Future<String?> createChat(String firstQuestion) async {
    final chats = _chats;
    if (chats == null) return null;
    var title = firstQuestion.trim().replaceAll('\n', ' ');
    if (title.length > 40) title = '${title.substring(0, 40)}...';
    final doc = await chats.add({
      'title': title,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  Future<void> addMessage(String chatId, String text, bool isUser,
      {int photoCount = 0}) async {
    final chats = _chats;
    if (chats == null) return;
    final chat = chats.doc(chatId);
    await chat.collection('messages').add({
      'text': text,
      'isUser': isUser,
      'photoCount': photoCount,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await chat.update({'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> deleteChat(String chatId) async {
    final chats = _chats;
    if (chats == null) return;
    final chat = chats.doc(chatId);
    final msgs = await chat.collection('messages').get();
    final batch = FirebaseFirestore.instance.batch();
    for (final m in msgs.docs) {
      batch.delete(m.reference);
    }
    batch.delete(chat);
    await batch.commit();
  }
}