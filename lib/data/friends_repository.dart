import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/game.dart';
import '../models/user_profile.dart';
import 'supabase_game_repository.dart';

/// Relação entre mim e outra pessoa.
enum FriendState {
  none,

  /// Eu pedi; esperando a outra pessoa.
  outgoing,

  /// A outra pessoa pediu; eu posso aceitar.
  incoming,
  friends,
}

/// Perfil de outra pessoa (com o id da conta).
class PublicProfile {
  const PublicProfile({required this.id, required this.profile});
  final String id;
  final UserProfile profile;
}

/// Minhas amizades separadas por situação.
class FriendLists {
  const FriendLists({
    this.friends = const [],
    this.incoming = const [],
    this.outgoing = const [],
  });
  final List<PublicProfile> friends;
  final List<PublicProfile> incoming;
  final List<PublicProfile> outgoing;

  FriendState stateOf(String id) {
    if (friends.any((p) => p.id == id)) return FriendState.friends;
    if (incoming.any((p) => p.id == id)) return FriendState.incoming;
    if (outgoing.any((p) => p.id == id)) return FriendState.outgoing;
    return FriendState.none;
  }
}

/// Amizades no Supabase. Veja `supabase/03_friends.sql`.
class FriendsRepository {
  FriendsRepository(this._client);

  final SupabaseClient _client;

  String get _uid {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Nenhum usuário logado.');
    return user.id;
  }

  static PublicProfile _profileFromRow(Map<String, dynamic> row) =>
      PublicProfile(
        id: row['id'] as String,
        profile: UserProfile(
          nickname: row['username'] as String? ?? '',
          name: row['name'] as String? ?? '',
          bio: row['bio'] as String? ?? '',
          favoritePlatform: row['favorite_platform'] as String? ?? '',
          favoriteGenre: row['favorite_genre'] as String? ?? '',
          borderColor: (row['border_color'] as num?)?.toInt(),
          photoPath: row['avatar_url'] as String?,
          bannerPath: row['banner_url'] as String?,
        ),
      );

  /// Busca pelo começo do @apelido (sem diferenciar maiúsculas).
  Future<List<PublicProfile>> search(String query) async {
    final q = query.trim().replaceFirst(RegExp(r'^@'), '');
    if (q.isEmpty) return [];
    // Escapa os curingas do LIKE para buscar o texto literal.
    final pattern =
        '${q.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_')}%';
    final rows = await _client
        .from('profiles')
        .select()
        .ilike('username', pattern)
        .neq('id', _uid)
        .order('username')
        .limit(20);
    return rows.map(_profileFromRow).toList();
  }

  Future<PublicProfile?> profile(String id) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : _profileFromRow(row);
  }

  Future<FriendLists> lists() async {
    final me = _uid;
    final rows = await _client
        .from('friendships')
        .select('requester, addressee, status')
        .or('requester.eq.$me,addressee.eq.$me');

    final friendIds = <String>[],
        incomingIds = <String>[],
        outgoingIds = <String>[];
    for (final r in rows) {
      final requester = r['requester'] as String;
      final other = requester == me ? r['addressee'] as String : requester;
      if (r['status'] == 'accepted') {
        friendIds.add(other);
      } else if (requester == me) {
        outgoingIds.add(other);
      } else {
        incomingIds.add(other);
      }
    }

    final allIds = [...friendIds, ...incomingIds, ...outgoingIds];
    if (allIds.isEmpty) return const FriendLists();
    final profiles = await _client
        .from('profiles')
        .select()
        .inFilter('id', allIds);
    final byId = {
      for (final row in profiles) row['id'] as String: _profileFromRow(row),
    };

    List<PublicProfile> pick(List<String> ids) {
      final list = [for (final id in ids) ?byId[id]];
      list.sort((a, b) => a.profile.nickname.compareTo(b.profile.nickname));
      return list;
    }

    return FriendLists(
      friends: pick(friendIds),
      incoming: pick(incomingIds),
      outgoing: pick(outgoingIds),
    );
  }

  /// Devolve true se já virou amizade (a outra pessoa tinha pedido antes).
  Future<bool> sendRequest(String id) async {
    final result = await _client.rpc(
      'send_friend_request',
      params: {'target': id},
    );
    return result == 'accepted';
  }

  Future<void> accept(String id) =>
      _client.rpc('accept_friend_request', params: {'other': id});

  /// Recusa, cancela o pedido ou desfaz a amizade.
  Future<void> remove(String id) =>
      _client.rpc('remove_friend', params: {'other': id});

  /// Jogos de um amigo (a nuvem só libera se forem amigos).
  Future<List<Game>> games(String userId) async {
    final rows = await _client
        .from('games')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.map(SupabaseGameRepository.gameFromRow).toList();
  }
}
