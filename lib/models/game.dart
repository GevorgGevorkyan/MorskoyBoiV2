import 'dart:io';
import 'dart:async';
import '../models/player.dart';
import '../models/ship.dart';
import '../services/game_event_service.dart';
import '../services/player_file_service.dart';
import '../services/isolate_service.dart';

/// Основной класс игры
class Game {
  late Player player1;
  late Player player2;
  Player? currentPlayer;
  Player? opponent;
  final int boardSize;
  final GameEventService eventService = GameEventService();
  StreamSubscription<GameEvent>? _eventSubscription;

  // Конфигурация кораблей в зависимости от размера поля
  static Map<int, List<Map<String, dynamic>>> shipConfigs = {
    10: [
      {'name': 'Линкор', 'size': 4, 'count': 1},
      {'name': 'Крейсер', 'size': 3, 'count': 2},
      {'name': 'Эсминец', 'size': 2, 'count': 3},
      {'name': 'Катер', 'size': 1, 'count': 4},
    ],
    12: [
      {'name': 'Линкор', 'size': 4, 'count': 2},
      {'name': 'Крейсер', 'size': 3, 'count': 3},
      {'name': 'Эсминец', 'size': 2, 'count': 4},
      {'name': 'Катер', 'size': 1, 'count': 5},
    ],
    14: [
      {'name': 'Линкор', 'size': 5, 'count': 1},
      {'name': 'Линкор', 'size': 4, 'count': 2},
      {'name': 'Крейсер', 'size': 3, 'count': 3},
      {'name': 'Эсминец', 'size': 2, 'count': 4},
      {'name': 'Катер', 'size': 1, 'count': 5},
    ],
  };

  Game({
    required String player1Name,
    required String player2Name,
    required this.boardSize,
  }) {
    player1 = Player(name: player1Name, boardSize: boardSize);
    player2 = Player(name: player2Name, boardSize: boardSize);
    currentPlayer = player1;
    opponent = player2;
    
    // Подписка на события игры
    _eventSubscription = eventService.subscribeToEvents((event) {
      // Можно добавить логирование событий
      // print('Событие: ${event.message}');
    });
  }

  /// Освобождение ресурсов
  void dispose() {
    _eventSubscription?.cancel();
    eventService.dispose();
    IsolateService.dispose();
  }

  /// Очистка консоли
  void clearConsole() {
    print('\x1B[2J\x1B[0;0H');
  }

  /// Выбор размера поля (асинхронный)
  static Future<int?> selectBoardSize() async {
    print('Выберите размер игрового поля:');
    print('1. 10x10 (стандартный)');
    print('2. 12x12 (средний)');
    print('3. 14x14 (большой)');
    print('Введите номер (1-3): ');

    String? input = stdin.readLineSync();
    int? choice = int.tryParse(input ?? '');

    switch (choice) {
      case 1:
        return 10;
      case 2:
        return 12;
      case 3:
        return 14;
      default:
        print('Неверный выбор. Используется размер 10x10.');
        return 10;
    }
  }

  /// Получить список кораблей для размещения
  List<Ship> getShipsToPlace() {
    List<Ship> ships = [];
    List<Map<String, dynamic>> config = shipConfigs[boardSize] ?? shipConfigs[10]!;

    for (var shipConfig in config) {
      for (int i = 0; i < shipConfig['count']; i++) {
        ships.add(Ship(
          name: shipConfig['name'],
          size: shipConfig['size'],
        ));
      }
    }

    return ships;
  }

  /// Размещение кораблей игрока (асинхронное с использованием изолятов)
  Future<void> placeShips(Player player) async {
    clearConsole();
    print('${player.name}, разместите свои корабли!\n');
    displayBoard(player, showShips: true);

    List<Ship> shipsToPlace = getShipsToPlace();

    // Получаем список занятых ячеек для изолята
    List<List<int>> getOccupiedCells() {
      List<List<int>> occupied = [];
      for (var ship in player.ships) {
        for (var cell in ship.cells) {
          occupied.add([cell.row, cell.col]);
        }
      }
      return occupied;
    }

    for (var ship in shipsToPlace) {
      bool placed = false;
      while (!placed) {
        print('\nРазместите ${ship.name} (размер: ${ship.size})');
        print('Введите координаты (строка, столбец) и направление:');
        print('Формат: строка столбец направление (h - горизонтально, v - вертикально)');
        print('Например: 0 0 h');

        String? input = stdin.readLineSync();
        if (input == null || input.trim().isEmpty) {
          print('Неверный ввод. Попробуйте снова.');
          continue;
        }

        List<String> parts = input.trim().split(' ');
        if (parts.length != 3) {
          print('Неверный формат. Используйте: строка столбец направление');
          continue;
        }

        int? row = int.tryParse(parts[0]);
        int? col = int.tryParse(parts[1]);
        String direction = parts[2].toLowerCase();

        if (row == null || col == null) {
          print('Неверные координаты.');
          continue;
        }

        if (direction != 'h' && direction != 'v') {
          print('Направление должно быть "h" (горизонтально) или "v" (вертикально).');
          continue;
        }

        bool isHorizontal = direction == 'h';
        
        // Используем изолят для проверки размещения (для демонстрации)
        // В реальности для простых проверок это может быть избыточно,
        // но это демонстрирует использование изолятов
        print('Проверка размещения корабля...');
        final placementData = ShipPlacementData(
          boardSize: boardSize,
          shipSize: ship.size,
          row: row,
          col: col,
          isHorizontal: isHorizontal,
          occupiedCells: getOccupiedCells(),
        );
        
        final result = await IsolateService.validateShipPlacement(placementData);
        
        if (result.isValid) {
          // Размещаем корабль используя метод Player (который также проверяет)
          placed = player.placeShip(ship, row, col, isHorizontal);
          
          if (placed) {
            eventService.emitShipPlaced(player.name, ship.name);
            clearConsole();
            print('${player.name}, разместите свои корабли!\n');
            displayBoard(player, showShips: true);
          } else {
            print('Нельзя разместить корабль здесь. Попробуйте другие координаты.');
          }
        } else {
          print('Нельзя разместить корабль здесь. Попробуйте другие координаты.');
        }
      }
    }

    print('\n${player.name}, все корабли размещены! Нажмите Enter для продолжения...');
    stdin.readLineSync();
  }

  /// Отображение игрового поля
  void displayBoard(Player player, {bool showShips = false}) {
    print('Поле ${player.name}:');
    print('   ${List.generate(player.board.size, (i) => i.toString().padLeft(2)).join(' ')}');
    for (int i = 0; i < player.board.size; i++) {
      String row = '${i.toString().padLeft(2)} ';
      for (int j = 0; j < player.board.size; j++) {
        String symbol = showShips
            ? player.board.getOwnCellSymbol(i, j)
            : player.board.getEnemyCellSymbol(i, j);
        row += ' $symbol ';
      }
      print(row);
    }
    print('');
  }

  /// Отображение обоих полей
  void displayBothBoards() {
    print('Ваше поле:');
    displayBoard(currentPlayer!, showShips: true);
    print('Поле противника:');
    displayBoard(opponent!, showShips: false);
  }

  /// Ход игрока (асинхронный)
  /// Возвращает true, если игра продолжается, false если игра окончена
  Future<bool> makeMove() async {
    clearConsole();
    print('Ход игрока: ${currentPlayer!.name}\n');
    displayBothBoards();

    bool validMove = false;
    while (!validMove) {
      print('${currentPlayer!.name}, введите координаты для атаки:');
      print('Формат: строка столбец');
      print('Например: 5 7');

      String? input = stdin.readLineSync();
      if (input == null || input.trim().isEmpty) {
        print('Неверный ввод. Попробуйте снова.');
        continue;
      }

      List<String> parts = input.trim().split(' ');
      if (parts.length != 2) {
        print('Неверный формат. Используйте: строка столбец');
        continue;
      }

      int? row = int.tryParse(parts[0]);
      int? col = int.tryParse(parts[1]);

      if (row == null || col == null) {
        print('Неверные координаты.');
        continue;
      }

      AttackResult result = opponent!.attack(row, col);
      validMove = true;

      // Отправляем событие атаки
      String resultMessage = '';
      switch (result) {
        case AttackResult.hit:
          resultMessage = 'Попадание!';
          eventService.emitAttackMade(currentPlayer!.name, row, col, 'Попадание');
          break;
        case AttackResult.destroyed:
          resultMessage = 'Корабль уничтожен!';
          eventService.emitAttackMade(currentPlayer!.name, row, col, 'Корабль уничтожен');
          eventService.emitShipDestroyed(currentPlayer!.name, 'Корабль');
          break;
        case AttackResult.miss:
          resultMessage = 'Промах!';
          eventService.emitAttackMade(currentPlayer!.name, row, col, 'Промах');
          break;
        case AttackResult.invalid:
          resultMessage = 'Неверные координаты. Попробуйте снова.';
          validMove = false;
          break;
        case AttackResult.alreadyAttacked:
          resultMessage = 'Вы уже атаковали эту ячейку. Попробуйте снова.';
          validMove = false;
          break;
      }

      clearConsole();
      print('Ход игрока: ${currentPlayer!.name}\n');
      displayBothBoards();
      print(resultMessage);

      if (validMove) {
        // Проверка на победу
        if (opponent!.hasLost()) {
          print('\n🎉 ${currentPlayer!.name} победил! Все корабли противника уничтожены!');
          eventService.emitGameEnded(currentPlayer!.name);
          
          // Обновляем статистику игроков асинхронно
          await PlayerFileService.updatePlayerStatsAfterGame(
            currentPlayer!.name,
            true,
          );
          await PlayerFileService.updatePlayerStatsAfterGame(
            opponent!.name,
            false,
          );
          
          // Показываем статистику
          print('\n--- Статистика игроков ---');
          await PlayerFileService.displayPlayerStats(currentPlayer!.name);
          await PlayerFileService.displayPlayerStats(opponent!.name);
          
          return false; // Игра окончена
        }

        print('\nНажмите Enter для передачи хода...');
        stdin.readLineSync();

        // Смена игрока
        Player? temp = currentPlayer;
        currentPlayer = opponent;
        opponent = temp;
        
        eventService.emitPlayerTurn(currentPlayer!.name);

        clearConsole();
        print('Теперь ходит: ${currentPlayer!.name}');
        print('Нажмите Enter для продолжения...');
        stdin.readLineSync();
        
        return true; // Игра продолжается
      }
    }
    return true; // Игра продолжается (на случай, если цикл завершится)
  }

  /// Статический метод для запуска игры (асинхронный)
  static Future<void> startGame() async {
    print('=== МОРСКОЙ БОЙ ===\n');

    // Инициализация изолята
    await IsolateService.initialize();
    
    // Инициализация директории для данных игроков
    await PlayerFileService.initializeDirectory();

    // Ввод имен игроков
    print('Введите имя первого игрока: ');
    String? player1Name = stdin.readLineSync() ?? 'Игрок 1';
    print('Введите имя второго игрока: ');
    String? player2Name = stdin.readLineSync() ?? 'Игрок 2';

    // Загружаем или создаём статистику игроков
    print('\nЗагрузка статистики игроков...');
    final player1Stats = await PlayerFileService.getOrCreatePlayerStats(player1Name);
    final player2Stats = await PlayerFileService.getOrCreatePlayerStats(player2Name);
    
    print('\n--- Статистика игроков ---');
    print(player1Stats);
    print(player2Stats);
    print('\nНажмите Enter для продолжения...');
    stdin.readLineSync();

    // Выбор размера поля
    int? size = await selectBoardSize();
    if (size == null) {
      size = 10;
    }

    // Создание игры с выбранными параметрами
    Game game = Game(
      player1Name: player1Name,
      player2Name: player2Name,
      boardSize: size,
    );

    // Отправляем событие начала игры
    game.eventService.emitGameStarted(player1Name, player2Name);

    // Размещение кораблей (асинхронное)
    await game.placeShips(game.player1);
    await game.placeShips(game.player2);

    // Отправляем событие первого хода
    game.eventService.emitPlayerTurn(game.currentPlayer!.name);

    // Игровой цикл (асинхронный)
    bool gameContinues = true;
    while (gameContinues && !game.player1.hasLost() && !game.player2.hasLost()) {
      gameContinues = await game.makeMove();
    }
    
    // Освобождение ресурсов
    game.dispose();
  }
}

