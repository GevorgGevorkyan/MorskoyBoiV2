/// Статистика игрока
class PlayerStats {
  final String name;
  int gamesPlayed;
  int wins;
  int losses;

  PlayerStats({
    required this.name,
    this.gamesPlayed = 0,
    this.wins = 0,
    this.losses = 0,
  });

  /// Создать из JSON
  factory PlayerStats.fromJson(Map<String, dynamic> json) {
    return PlayerStats(
      name: json['name'] as String,
      gamesPlayed: json['gamesPlayed'] as int? ?? 0,
      wins: json['wins'] as int? ?? 0,
      losses: json['losses'] as int? ?? 0,
    );
  }

  /// Преобразовать в JSON
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'gamesPlayed': gamesPlayed,
      'wins': wins,
      'losses': losses,
    };
  }

  /// Добавить победу
  void addWin() {
    gamesPlayed++;
    wins++;
  }

  /// Добавить поражение
  void addLoss() {
    gamesPlayed++;
    losses++;
  }

  /// Получить процент побед
  double get winRate {
    if (gamesPlayed == 0) return 0.0;
    return (wins / gamesPlayed) * 100;
  }

  @override
  String toString() {
    return 'Игрок: $name\n'
        'Игр сыграно: $gamesPlayed\n'
        'Побед: $wins\n'
        'Поражений: $losses\n'
        'Процент побед: ${winRate.toStringAsFixed(1)}%';
  }
}

