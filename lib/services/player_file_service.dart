import 'dart:io';
import 'dart:convert';
import '../models/player_stats.dart';

/// Сервис для работы с файлами статистики игроков
class PlayerFileService {
  static const String _dataDirectory = 'player_data';

  /// Инициализация директории для данных
  static Future<void> initializeDirectory() async {
    final directory = Directory(_dataDirectory);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
  }

  /// Получить путь к файлу игрока
  static String _getPlayerFilePath(String playerName) {
    // Очищаем имя от недопустимых символов для имени файла
    final safeName = playerName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    return '$_dataDirectory/$safeName.json';
  }

  /// Загрузить статистику игрока из файла
  static Future<PlayerStats?> loadPlayerStats(String playerName) async {
    try {
      await initializeDirectory();
      final file = File(_getPlayerFilePath(playerName));
      
      if (!await file.exists()) {
        return null;
      }

      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      return PlayerStats.fromJson(json);
    } catch (e) {
      print('Ошибка при загрузке статистики игрока $playerName: $e');
      return null;
    }
  }

  /// Сохранить статистику игрока в файл
  static Future<void> savePlayerStats(PlayerStats stats) async {
    try {
      await initializeDirectory();
      final file = File(_getPlayerFilePath(stats.name));
      
      final json = stats.toJson();
      final content = jsonEncode(json);
      await file.writeAsString(content);
    } catch (e) {
      print('Ошибка при сохранении статистики игрока ${stats.name}: $e');
    }
  }

  /// Создать или загрузить статистику игрока
  /// Если файл существует, загружает данные, иначе создаёт новую статистику
  static Future<PlayerStats> getOrCreatePlayerStats(String playerName) async {
    final existingStats = await loadPlayerStats(playerName);
    
    if (existingStats != null) {
      return existingStats;
    }

    final newStats = PlayerStats(name: playerName);
    await savePlayerStats(newStats);
    return newStats;
  }

  /// Обновить статистику игрока после игры
  static Future<void> updatePlayerStatsAfterGame(
    String playerName,
    bool won,
  ) async {
    final stats = await getOrCreatePlayerStats(playerName);
    
    if (won) {
      stats.addWin();
    } else {
      stats.addLoss();
    }
    
    await savePlayerStats(stats);
  }

  /// Показать статистику игрока
  static Future<void> displayPlayerStats(String playerName) async {
    final stats = await loadPlayerStats(playerName);
    if (stats != null) {
      print('\n$stats');
    } else {
      print('\nСтатистика для игрока $playerName не найдена.');
    }
  }
}

