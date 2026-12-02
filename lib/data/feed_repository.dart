import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/activity.dart';

/// Atividades, reações, comentários e notificações.
/// Veja `supabase/05_feed.sql`.
class FeedRepository {
  FeedRepository(this._client);

  final SupabaseClient _client;

  String get _uid {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Nenhum usuário logado.');
    return user.id;
  }

  static List<Map<String, dynamic>> _rows(dynamic result) => [
    for (final r in result as List) Map<String, dynamic>.from(r as Map),
  ];

  /// Página do feed (mais recentes primeiro). [before] = data da última
  /// atividade já carregada, para buscar as anteriores.
  Future<List<Activity>> feed({DateTime? before, int limit = 20}) async {
    final result = await _client.rpc(
      'activity_feed',
      params: {'before': before?.toUtc().toIso8601String(), 'lim': limit},
    );
    return _rows(result).map(Activity.fromRow).toList();
  }

  Future<Activity?> activity(int id) async {
    final result = await _client.rpc(
      'activity_feed',
      params: {'only_id': id, 'lim': 1},
    );
    final rows = _rows(result);
    return rows.isEmpty ? null : Activity.fromRow(rows.first);
  }

  Future<void> setReaction(int activityId, Reaction r, bool on) async {
    if (on) {
      await _client.from('activity_reactions').upsert({
        'activity_id': activityId,
        'user_id': _uid,
        'reaction': r.name,
      }, ignoreDuplicates: true);
    } else {
      await _client
          .from('activity_reactions')
          .delete()
          .eq('activity_id', activityId)
          .eq('user_id', _uid)
          .eq('reaction', r.name);
    }
  }

  Future<void> setCommentReaction(int commentId, Reaction r, bool on) async {
    if (on) {
      await _client.from('comment_reactions').upsert({
        'comment_id': commentId,
        'user_id': _uid,
        'reaction': r.name,
      }, ignoreDuplicates: true);
    } else {
      await _client
          .from('comment_reactions')
          .delete()
          .eq('comment_id', commentId)
          .eq('user_id', _uid)
          .eq('reaction', r.name);
    }
  }

  Future<List<ActivityComment>> comments(int activityId) async {
    final result = await _client.rpc(
      'activity_comment_list',
      params: {'aid': activityId},
    );
    return _rows(result).map(ActivityComment.fromRow).toList();
  }

  Future<void> addComment(int activityId, String body) => _client
      .from('activity_comments')
      .insert({'activity_id': activityId, 'user_id': _uid, 'body': body});

  Future<void> deleteComment(int id) =>
      _client.from('activity_comments').delete().eq('id', id);

  Future<List<AppNotification>> notifications() async {
    final result = await _client.rpc('my_notifications', params: {'lim': 50});
    return _rows(result).map(AppNotification.fromRow).toList();
  }

  Future<void> markAllRead() => _client
      .from('notifications')
      .update({'read': true})
      .eq('user_id', _uid)
      .eq('read', false);

  /// Avisa [onNew] sempre que chegar uma notificação nova (tempo real).
  RealtimeChannel listenNotifications(void Function() onNew) {
    final uid = _uid;
    return _client
        .channel('notifications:$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: uid,
          ),
          callback: (_) => onNew(),
        )
        .subscribe();
  }

  Future<void> stopListening(RealtimeChannel channel) =>
      _client.removeChannel(channel);
}
