/// Status de um jogo no backlog.
enum GameStatus {
  backlog('Na fila'),
  playing('Jogando'),
  finished('Zerado'),
  dropped('Abandonado');

  const GameStatus(this.label);
  final String label;
}

/// Modelo de um jogo catalogado.
class Game {
  Game({
    required this.id,
    required this.title,
    this.platform = '',
    this.status = GameStatus.backlog,
    this.rating,
    this.notes = '',
    this.coverUrl,
    this.rawgId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String title;
  final String platform;
  final GameStatus status;
  final int? rating; // 1 a 5, opcional
  final String notes;

  /// Imagem do jogo vinda da RAWG (opcional).
  final String? coverUrl;
  final int? rawgId;
  final DateTime createdAt;

  Game copyWith({
    String? title,
    String? platform,
    GameStatus? status,
    int? rating,
    String? notes,
    String? coverUrl,
    int? rawgId,
  }) {
    return Game(
      id: id,
      title: title ?? this.title,
      platform: platform ?? this.platform,
      status: status ?? this.status,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      coverUrl: coverUrl ?? this.coverUrl,
      rawgId: rawgId ?? this.rawgId,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'platform': platform,
        'status': status.name,
        'rating': rating,
        'notes': notes,
        'coverUrl': coverUrl,
        'rawgId': rawgId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Game.fromJson(Map<String, dynamic> json) => Game(
        id: json['id'] as String,
        title: json['title'] as String,
        platform: json['platform'] as String? ?? '',
        status: GameStatus.values.byName(json['status'] as String),
        rating: json['rating'] as int?,
        notes: json['notes'] as String? ?? '',
        coverUrl: json['coverUrl'] as String?,
        rawgId: json['rawgId'] as int?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
