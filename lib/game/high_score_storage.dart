import 'package:flutter/services.dart';

abstract class HighScoreStorage {
  Future<int> loadBestScore();
  Future<void> saveBestScore(int score);
}

class MethodChannelHighScoreStorage implements HighScoreStorage {
  static const MethodChannel _channel = MethodChannel(
    'com.example.myfirstapp/storage',
  );

  int _memoryFallback = 0;

  @override
  Future<int> loadBestScore() async {
    try {
      final result = await _channel.invokeMethod<int>('getBestScore');
      if (result != null && result >= 0) {
        _memoryFallback = result;
        return result;
      }
    } on MissingPluginException {
      // Fallback for tests or non-Android targets without channel implementation.
    } on PlatformException {
      // Ignore platform errors and return fallback.
    }
    return _memoryFallback;
  }

  @override
  Future<void> saveBestScore(int score) async {
    _memoryFallback = score;
    try {
      await _channel.invokeMethod<void>('setBestScore', {'score': score});
    } on MissingPluginException {
      // Ignore in test/desktop environments.
    } on PlatformException {
      // Ignore platform errors.
    }
  }
}

class InMemoryHighScoreStorage implements HighScoreStorage {
  InMemoryHighScoreStorage([this._bestScore = 0]);

  int _bestScore;

  @override
  Future<int> loadBestScore() async => _bestScore;

  @override
  Future<void> saveBestScore(int score) async {
    _bestScore = score;
  }
}
