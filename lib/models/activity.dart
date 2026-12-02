import '../data/friends_repository.dart';
import '../data/supabase_profile_repository.dart';

/// Reações disponíveis (a chave é o que vai para o servidor).
enum Reaction {
  like('👍'),
  fire('🔥'),
  love('❤️'),
  haha('😂'),
  cry('😢');

  const Reaction(this.emoji);
  final String emoji;

  static Reaction? byKey(String? key) => Reaction.values.asNameMap()[key];
}

PublicProfile _author(Object? json) {
  final row = Map<String, dynamic>.from(json as Map);
  return PublicProfile(
    id: row['id'] as String,
    profile: SupabaseProfileRepository.profileFromRow(row),
  );
}

/// Uma notícia do feed: alguém adicionou/começou/zerou/abandonou um jogo.
class Activity {
  const Activity({
    required this.id,
    required this.author,
    required this.kind,
    required this.gameTitle,
    this.coverUrl,
    this.platform = '',
    this.rating,
    required this.createdAt,
    this.reactions = const {},
    this.myReactions = const {},
    this.commentCount = 0,
  });

  final int id;
  final PublicProfile author;
  final String kind; // added, playing, finished, dropped
  final String gameTitle;
  final String? coverUrl;
  final String platform;
  final int? rating;
  final DateTime createdAt;
  final Map<Reaction, int> reactions;
  final Set<Reaction> myReactions;
  final int commentCount;

  /// Verbo da notícia: "@fulano zerou".
  String get verb => switch (kind) {
    'added' => 'adicionou à fila',
    'playing' => 'começou a jogar',
    'finished' => 'zerou',
    'dropped' => 'abandonou',
    _ => 'atualizou',
  };

  int get totalReactions => reactions.values.fold(0, (a, b) => a + b);

  /// Liga/desliga uma reação minha (atualização otimista na tela).
  Activity toggled(Reaction r) {
    final mine = {...myReactions};
    final counts = {...reactions};
    if (mine.remove(r)) {
      final n = (counts[r] ?? 1) - 1;
      if (n <= 0) {
        counts.remove(r);
      } else {
        counts[r] = n;
      }
    } else {
      mine.add(r);
      counts[r] = (counts[r] ?? 0) + 1;
    }
    return copyWith(reactions: counts, myReactions: mine);
  }

  Activity copyWith({
    Map<Reaction, int>? reactions,
    Set<Reaction>? myReactions,
    int? commentCount,
  }) => Activity(
    id: id,
    author: author,
    kind: kind,
    gameTitle: gameTitle,
    coverUrl: coverUrl,
    platform: platform,
    rating: rating,
    createdAt: createdAt,
    reactions: reactions ?? this.reactions,
    myReactions: myReactions ?? this.myReactions,
    commentCount: commentCount ?? this.commentCount,
  );

  factory Activity.fromRow(Map<String, dynamic> r) {
    final counts = <Reaction, int>{};
    (r['reactions'] as Map? ?? {}).forEach((k, v) {
      final reaction = Reaction.byKey(k as String);
      if (reaction != null) counts[reaction] = (v as num).toInt();
    });
    return Activity(
      id: (r['id'] as num).toInt(),
      author: _author(r['author']),
      kind: r['kind'] as String,
      gameTitle: r['game_title'] as String,
      coverUrl: r['cover_url'] as String?,
      platform: r['platform'] as String? ?? '',
      rating: (r['rating'] as num?)?.toInt(),
      createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
      reactions: counts,
      myReactions: {
        for (final k in (r['my_reactions'] as List? ?? []))
          ?Reaction.byKey(k as String),
      },
      commentCount: (r['comment_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ActivityComment {
  const ActivityComment({
    required this.id,
    required this.author,
    required this.body,
    required this.createdAt,
    this.reactions = const {},
    this.myReactions = const {},
  });

  final int id;
  final PublicProfile author;
  final String body;
  final DateTime createdAt;
  final Map<Reaction, int> reactions;
  final Set<Reaction> myReactions;

  /// Liga/desliga uma reação minha (atualização otimista na tela).
  ActivityComment toggled(Reaction r) {
    final (counts, mine) = _toggle(reactions, myReactions, r);
    return ActivityComment(
      id: id,
      author: author,
      body: body,
      createdAt: createdAt,
      reactions: counts,
      myReactions: mine,
    );
  }

  factory ActivityComment.fromRow(Map<String, dynamic> r) => ActivityComment(
    id: (r['id'] as num).toInt(),
    author: _author(r['author']),
    body: r['body'] as String,
    createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
    reactions: _parseCounts(r['reactions']),
    myReactions: _parseMine(r['my_reactions']),
  );
}

Map<Reaction, int> _parseCounts(Object? json) {
  final counts = <Reaction, int>{};
  (json as Map? ?? {}).forEach((k, v) {
    final reaction = Reaction.byKey(k as String);
    if (reaction != null) counts[reaction] = (v as num).toInt();
  });
  return counts;
}

Set<Reaction> _parseMine(Object? json) => {
  for (final k in (json as List? ?? [])) ?Reaction.byKey(k as String),
};

(Map<Reaction, int>, Set<Reaction>) _toggle(
  Map<Reaction, int> reactions,
  Set<Reaction> myReactions,
  Reaction r,
) {
  final mine = {...myReactions};
  final counts = {...reactions};
  if (mine.remove(r)) {
    final n = (counts[r] ?? 1) - 1;
    if (n <= 0) {
      counts.remove(r);
    } else {
      counts[r] = n;
    }
  } else {
    mine.add(r);
    counts[r] = (counts[r] ?? 0) + 1;
  }
  return (counts, mine);
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.actor,
    this.activityId,
    this.detail,
    this.gameTitle,
    required this.read,
    required this.createdAt,
  });

  final int id;
  final String kind; // friend_request, friend_accepted, reaction, comment
  final PublicProfile actor;
  final int? activityId;
  final String? detail;
  final String? gameTitle;
  final bool read;
  final DateTime createdAt;

  String get message {
    final game = gameTitle == null ? 'sua atividade' : gameTitle!;
    return switch (kind) {
      'friend_request' => 'quer ser seu amigo.',
      'friend_accepted' => 'aceitou seu pedido de amizade.',
      'reaction' =>
        'reagiu ${Reaction.byKey(detail)?.emoji ?? ''} em $game.'.replaceAll(
          '  ',
          ' ',
        ),
      'comment' => 'comentou em $game: "${detail ?? ''}"',
      'comment_reaction' =>
        'reagiu ${Reaction.byKey(detail)?.emoji ?? ''} ao seu comentário em $game.',
      _ => 'interagiu com você.',
    };
  }

  AppNotification markedRead() => AppNotification(
    id: id,
    kind: kind,
    actor: actor,
    activityId: activityId,
    detail: detail,
    gameTitle: gameTitle,
    read: true,
    createdAt: createdAt,
  );

  factory AppNotification.fromRow(Map<String, dynamic> r) => AppNotification(
    id: (r['id'] as num).toInt(),
    kind: r['kind'] as String,
    actor: _author(r['actor']),
    activityId: (r['activity_id'] as num?)?.toInt(),
    detail: r['detail'] as String?,
    gameTitle: r['game_title'] as String?,
    read: r['read'] as bool? ?? false,
    createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
  );
}
