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
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String title;
  final String platform;
  final GameStatus status;
  final int? rating; // 1 a 5, opcional
  final String notes;
  final DateTime createdAt;

  Game copyWith({
    String? title,
    String? platform,
    GameStatus? status,
    int? rating,
    String? notes,
  }) {
    return Game(
      id: id,
      title: title ?? this.title,
      platform: platform ?? this.platform,
      status: status ?? this.status,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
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
        'createdAt': createdAt.toIso8601String(),
      };

  factory Game.fromJson(Map<String, dynamic> json) => Game(
        id: json['id'] as String,
        title: json['title'] as String,
        platform: json['platform'] as String? ?? '',
        status: GameStatus.values.byName(json['status'] as String),
        rating: json['rating'] as int?,
        notes: json['notes'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
