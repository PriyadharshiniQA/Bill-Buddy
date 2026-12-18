import 'package:audioplayers/audioplayers.dart';

class AchievementSound {
  static final AudioPlayer _player = AudioPlayer();

  static Future<void> play() async {
    try {
      print('STEP 1: Starting audio test');

      await _player.stop();

      print('STEP 2: Loading MP3 asset');

      await _player.setSource(
        AssetSource('sounds/achievement.mp3'),
      );

      print('STEP 3: MP3 loaded successfully');

      await _player.resume();

      print('STEP 4: Playing audio');
    } catch (e, stackTrace) {
      print('ACHIEVEMENT AUDIO ERROR: $e');
      print('STACK TRACE: $stackTrace');
    }
  }

  static Future<void> stop() async {
    await _player.stop();
  }
}