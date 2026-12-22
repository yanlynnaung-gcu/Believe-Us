import 'dart:async';
import 'package:thae_nge_lay/features/chat/domain/models/chat_message.dart';

/// In-memory reactive store for chat messages with O(1) ID deduplication and bounded retention.
class ChatMemoryStore {
  static const int maxMessagesPerSpace = 200;

  static final Map<String, Map<String, ChatMessage>> _messagesStore = {};
  static final StreamController<List<ChatMessage>> _chatStreamController =
      StreamController<List<ChatMessage>>.broadcast();

  Stream<List<ChatMessage>> get stream => _chatStreamController.stream;

  static void clearAll() {
    _messagesStore.clear();
  }

  Map<String, ChatMessage> _getMap(String coupleSpaceId) {
    return _messagesStore.putIfAbsent(coupleSpaceId, () => {});
  }

  List<ChatMessage> getList(String coupleSpaceId) {
    return _getMap(coupleSpaceId).values.toList();
  }

  void _enforceCap(Map<String, ChatMessage> map) {
    if (map.length <= maxMessagesPerSpace) return;
    final sorted = map.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final keep = sorted.take(maxMessagesPerSpace);
    map
      ..clear()
      ..addEntries(keep.map((m) => MapEntry(m.id, m)));
  }

  void addMessage(ChatMessage msg) {
    final map = _getMap(msg.coupleSpaceId);
    if (!map.containsKey(msg.id)) {
      map[msg.id] = msg;
      _enforceCap(map);
      if (!_chatStreamController.isClosed) {
        _chatStreamController.add(getSortedList(msg.coupleSpaceId));
      }
    }
  }

  void addRemoteMessages(String coupleSpaceId, List<ChatMessage> remoteList) {
    final map = _getMap(coupleSpaceId);
    bool changed = false;
    for (final r in remoteList) {
      if (!map.containsKey(r.id)) {
        map[r.id] = r;
        changed = true;
      }
    }
    if (changed) {
      _enforceCap(map);
      if (!_chatStreamController.isClosed) {
        _chatStreamController.add(getSortedList(coupleSpaceId));
      }
    }
  }

  int markMessagesAsRead({
    required String coupleSpaceId,
    required String receiverId,
  }) {
    final map = _getMap(coupleSpaceId);
    int marked = 0;
    for (final entry in map.entries.toList()) {
      final msg = entry.value;
      if (msg.receiverId == receiverId && !msg.isRead) {
        map[entry.key] = msg.copyWith(isRead: true);
        marked++;
      }
    }
    if (marked > 0 && !_chatStreamController.isClosed) {
      _chatStreamController.add(getSortedList(coupleSpaceId));
    }
    return marked;
  }

  List<ChatMessage> getSortedList(String coupleSpaceId) {
    final list = _getMap(coupleSpaceId).values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }
}
