import 'dart:async';

/// Типы событий игры
enum GameEventType {
  gameStarted,
  playerTurn,
  attackMade,
  shipDestroyed,
  gameEnded,
  shipPlaced,
}

/// Событие игры
class GameEvent {
  final GameEventType type;
  final String message;
  final Map<String, dynamic>? data;
  final DateTime timestamp;

  GameEvent({
    required this.type,
    required this.message,
    this.data,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() {
    return '[$timestamp] $type: $message';
  }
}

/// Сервис для управления событиями игры через Stream
class GameEventService {
  final StreamController<GameEvent> _eventController = StreamController<GameEvent>.broadcast();

  /// Stream событий игры
  Stream<GameEvent> get events => _eventController.stream;

  /// Отправить событие
  void emitEvent(GameEvent event) {
    _eventController.add(event);
  }

  /// Отправить событие начала игры
  void emitGameStarted(String player1, String player2) {
    emitEvent(GameEvent(
      type: GameEventType.gameStarted,
      message: 'Игра началась между $player1 и $player2',
      data: {'player1': player1, 'player2': player2},
    ));
  }

  /// Отправить событие хода игрока
  void emitPlayerTurn(String playerName) {
    emitEvent(GameEvent(
      type: GameEventType.playerTurn,
      message: 'Ход игрока: $playerName',
      data: {'player': playerName},
    ));
  }

  /// Отправить событие атаки
  void emitAttackMade(String playerName, int row, int col, String result) {
    emitEvent(GameEvent(
      type: GameEventType.attackMade,
      message: '$playerName атаковал ($row, $col): $result',
      data: {
        'player': playerName,
        'row': row,
        'col': col,
        'result': result,
      },
    ));
  }

  /// Отправить событие уничтожения корабля
  void emitShipDestroyed(String playerName, String shipName) {
    emitEvent(GameEvent(
      type: GameEventType.shipDestroyed,
      message: '$playerName уничтожил корабль: $shipName',
      data: {'player': playerName, 'ship': shipName},
    ));
  }

  /// Отправить событие окончания игры
  void emitGameEnded(String winner) {
    emitEvent(GameEvent(
      type: GameEventType.gameEnded,
      message: 'Игра окончена! Победитель: $winner',
      data: {'winner': winner},
    ));
  }

  /// Отправить событие размещения корабля
  void emitShipPlaced(String playerName, String shipName) {
    emitEvent(GameEvent(
      type: GameEventType.shipPlaced,
      message: '$playerName разместил корабль: $shipName',
      data: {'player': playerName, 'ship': shipName},
    ));
  }

  /// Подписаться на события и выводить их в консоль
  StreamSubscription<GameEvent> subscribeToEvents(void Function(GameEvent) onEvent) {
    return events.listen(onEvent);
  }

  /// Закрыть контроллер
  void dispose() {
    _eventController.close();
  }
}

