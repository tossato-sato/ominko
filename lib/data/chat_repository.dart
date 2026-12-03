import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/message.dart';

/// Mensagens entre amigos no Supabase. Veja `supabase/09_messages.sql`.
class ChatRepository {
  ChatRepository(this._client);

  final SupabaseClient _client;

  String get uid {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Nenhum usuário logado.');
    return user.id;
  }

  Future<List<Conversation>> conversations() async {
    final me = uid;
    final rows = await _client.rpc('my_conversations') as List<dynamic>;
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        Conversation(
          otherId: r['other'] as String,
          lastBody: r['last_body'] as String,
          lastFromMe: r['last_sender'] == me,
          lastAt: DateTime.parse(r['last_at'] as String).toLocal(),
          unread: (r['unread'] as num).toInt(),
        ),
    ];
  }

  /// Últimas [limit] mensagens com [other], da mais nova para a mais antiga.
  /// [beforeId] carrega as anteriores (rolando para cima).
  Future<List<ChatMessage>> messages(
    String other, {
    int? beforeId,
    int limit = 50,
  }) async {
    final me = uid;
    var query = _client
        .from('messages')
        .select()
        .or(
          'and(sender.eq.$me,recipient.eq.$other),'
          'and(sender.eq.$other,recipient.eq.$me)',
        );
    if (beforeId != null) query = query.lt('id', beforeId);
    final rows = await query.order('id', ascending: false).limit(limit);
    return rows.map(ChatMessage.fromRow).toList();
  }

  Future<ChatMessage> send(String other, String body) async {
    final row = await _client
        .from('messages')
        .insert({'sender': uid, 'recipient': other, 'body': body})
        .select()
        .single();
    return ChatMessage.fromRow(row);
  }

  Future<void> markRead(String other) =>
      _client.rpc('mark_chat_read', params: {'other': other});

  /// Avisa [onNew] a cada mensagem recebida (tempo real).
  RealtimeChannel listen(void Function(ChatMessage) onNew) {
    final me = uid;
    return _client
        .channel('messages:$me')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'recipient',
            value: me,
          ),
          callback: (payload) =>
              onNew(ChatMessage.fromRow(payload.newRecord)),
        )
        .subscribe();
  }

  Future<void> stopListening(RealtimeChannel channel) =>
      _client.removeChannel(channel);
}
