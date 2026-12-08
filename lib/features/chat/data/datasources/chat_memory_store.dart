import 'dart:async';
import 'package:thae_nge_lay/features/chat/domain/models/chat_message.dart';

/// In-memory reactive store for chat messages with broadcast stream capability.
class ChatMemoryStore {
  static final Map<String, List<ChatMessage>> _messagesStore = {};
  static final StreamController<List<ChatMessage>> _chatStreamController =
      StreamController<List<ChatMessage>>.broadcast();

  Stream<List<ChatMessage>> get stream => _chatStreamController.stream;

  List<ChatMessage> getList(String coupleSpaceId) {
    return _messagesStore.putIfAbsent(coupleSpaceId, () => []);
  }

  void addMessage(ChatMessage msg) {
    final list = getList(msg.coupleSpaceId);
    if (!list.any((m) => m.id == msg.id)) {
      list.add(msg);
      _chatStreamController.add(list);
    }
  }

  void addRemoteMessages(String coupleSpaceId, List<ChatMessage> remoteList) {
    final local = getList(coupleSpaceId);
    for (final r in remoteList) {
      if (!local.any((m) => m.id == r.id)) {
        local.add(r);
      }
    }
  }

  int markMessagesAsRead({
    required String coupleSpaceId,
    required String receiverId,
  }) {
    final list = getList(coupleSpaceId);
    int marked = 0;
    for (int i = 0; i < list.length; i++) {
      if (list[i].receiverId == receiverId && !list[i].isRead) {
        list[i] = list[i].copyWith(isRead: true);
        marked++;
      }
    }
    if (marked > 0) {
      _chatStreamController.add(list);
    }
    return marked;
  }

  List<ChatMessage> getSortedList(String coupleSpaceId) {
    final list = getList(coupleSpaceId);
    return List<ChatMessage>.from(list)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}
