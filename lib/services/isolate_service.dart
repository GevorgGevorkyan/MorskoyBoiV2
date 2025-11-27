import 'dart:isolate';
import 'dart:async';

/// Данные для проверки размещения корабля в изоляте
class ShipPlacementData {
  final int boardSize;
  final int shipSize;
  final int row;
  final int col;
  final bool isHorizontal;
  final List<List<int>> occupiedCells; // Список занятых ячеек [row, col]

  ShipPlacementData({
    required this.boardSize,
    required this.shipSize,
    required this.row,
    required this.col,
    required this.isHorizontal,
    required this.occupiedCells,
  });

  Map<String, dynamic> toJson() {
    return {
      'boardSize': boardSize,
      'shipSize': shipSize,
      'row': row,
      'col': col,
      'isHorizontal': isHorizontal,
      'occupiedCells': occupiedCells,
    };
  }

  factory ShipPlacementData.fromJson(Map<String, dynamic> json) {
    return ShipPlacementData(
      boardSize: json['boardSize'] as int,
      shipSize: json['shipSize'] as int,
      row: json['row'] as int,
      col: json['col'] as int,
      isHorizontal: json['isHorizontal'] as bool,
      occupiedCells: (json['occupiedCells'] as List)
          .map((e) => (e as List).cast<int>())
          .toList(),
    );
  }
}

/// Результат проверки размещения корабля
class ShipPlacementResult {
  final bool isValid;
  final List<List<int>>? shipCells; // Координаты ячеек корабля [row, col]

  ShipPlacementResult({
    required this.isValid,
    this.shipCells,
  });

  Map<String, dynamic> toJson() {
    return {
      'isValid': isValid,
      'shipCells': shipCells,
    };
  }

  factory ShipPlacementResult.fromJson(Map<String, dynamic> json) {
    return ShipPlacementResult(
      isValid: json['isValid'] as bool,
      shipCells: json['shipCells'] != null
          ? (json['shipCells'] as List)
              .map((e) => (e as List).cast<int>())
              .toList()
          : null,
    );
  }
}

/// Валидация размещения корабля (выполняется в изоляте)
ShipPlacementResult _validateShipPlacement(ShipPlacementData data) {
  // Проверка границ
  if (data.isHorizontal) {
    if (data.col + data.shipSize > data.boardSize) {
      return ShipPlacementResult(isValid: false);
    }
  } else {
    if (data.row + data.shipSize > data.boardSize) {
      return ShipPlacementResult(isValid: false);
    }
  }

  // Создаём множество занятых ячеек для быстрого поиска
  final occupiedSet = data.occupiedCells.map((cell) => '${cell[0]},${cell[1]}').toSet();

  // Проверяем ячейки корабля и соседние
  List<List<int>> shipCells = [];
  for (int i = 0; i < data.shipSize; i++) {
    int r = data.isHorizontal ? data.row : data.row + i;
    int c = data.isHorizontal ? data.col + i : data.col;

    // Проверка границ
    if (r < 0 || r >= data.boardSize || c < 0 || c >= data.boardSize) {
      return ShipPlacementResult(isValid: false);
    }

    // Проверка, что ячейка не занята
    if (occupiedSet.contains('$r,$c')) {
      return ShipPlacementResult(isValid: false);
    }

    // Проверка соседних ячеек
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        int nr = r + dr;
        int nc = c + dc;
        if (nr >= 0 &&
            nr < data.boardSize &&
            nc >= 0 &&
            nc < data.boardSize &&
            occupiedSet.contains('$nr,$nc')) {
          return ShipPlacementResult(isValid: false);
        }
      }
    }

    shipCells.add([r, c]);
  }

  return ShipPlacementResult(isValid: true, shipCells: shipCells);
}

/// Обработчик в изоляте для проверки размещения корабля
void _shipPlacementIsolateHandler(SendPort mainSendPort) {
  final receivePort = ReceivePort();
  mainSendPort.send(receivePort.sendPort);

  receivePort.listen((message) {
    if (message is List && message.length == 2) {
      final dataJson = message[0] as Map<String, dynamic>;
      final responsePort = message[1] as SendPort;
      
      final data = ShipPlacementData.fromJson(dataJson);
      final result = _validateShipPlacement(data);
      responsePort.send(result.toJson());
    }
  });
}

/// Сервис для работы с изолятами
class IsolateService {
  static Isolate? _isolate;
  static SendPort? _sendPort;
  static ReceivePort? _receivePort;

  /// Инициализация изолята
  static Future<void> initialize() async {
    if (_isolate != null) return;

    _receivePort = ReceivePort();
    _isolate = await Isolate.spawn(
      _shipPlacementIsolateHandler,
      _receivePort!.sendPort,
    );

    _sendPort = await _receivePort!.first as SendPort;
  }

  /// Проверить размещение корабля в изоляте
  static Future<ShipPlacementResult> validateShipPlacement(
    ShipPlacementData data,
  ) async {
    await initialize();

    final completer = Completer<ShipPlacementResult>();
    final responsePort = ReceivePort();

    responsePort.listen((message) {
      if (message is Map<String, dynamic>) {
        completer.complete(ShipPlacementResult.fromJson(message));
        responsePort.close();
      }
    });

    _sendPort!.send([
      data.toJson(),
      responsePort.sendPort,
    ]);

    return completer.future;
  }

  /// Закрыть изолят
  static void dispose() {
    _isolate?.kill(priority: Isolate.immediate);
    _receivePort?.close();
    _isolate = null;
    _sendPort = null;
    _receivePort = null;
  }
}

