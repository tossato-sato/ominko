/// Mensagem do chat entre amigos.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.recipient,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  final int id;
  final String sender;
  final String recipient;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  /// A outra pessoa da conversa, do ponto de vista de [me].
  String otherOf(String me) => sender == me ? recipient : sender;

  factory ChatMessage.fromRow(Map<String, dynamic> row) => ChatMessage(
    id: (row['id'] as num).toInt(),
    sender: row['sender'] as String,
    recipient: row['recipient'] as String,
    body: row['body'] as String,
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    readAt: row['read_at'] == null
        ? null
        : DateTime.parse(row['read_at'] as String).toLocal(),
  );
}

/// Resumo de uma conversa na lista: última mensagem e não lidas.
class Conversation {
  const Conversation({
    required this.otherId,
    required this.lastBody,
    required this.lastFromMe,
    required this.lastAt,
    required this.unread,
  });

  final String otherId;
  final String lastBody;
  final bool lastFromMe;
  final DateTime lastAt;
  final int unread;
}
