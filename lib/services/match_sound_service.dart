import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Plays short match sound effects. Singleton — owns its own AudioPlayer
/// and respects a user-toggleable preference (`match_sound_enabled`).
///
/// Configured to:
///   - route through the MEDIA stream (Android) so volume buttons work
///     like a music app
///   - NOT request audio focus → background music keeps playing
///   - mix with other audio apps on iOS
class MatchSoundService {
  MatchSoundService._();
  static final MatchSoundService instance = MatchSoundService._();

  static const String _prefKey = 'match_sound_enabled';

  final AudioPlayer _player = AudioPlayer();
  bool _initialized = false;
  bool _enabled = true;

  /// Call once at app startup (e.g. from main() or DataUtils.initApp).
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    // Global audio context — mix over other apps, don't steal focus.
    await AudioPlayer.global.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          contentType: AndroidContentType.music,
          usageType: AndroidUsageType.media,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          category: AVAudioSessionCategory.playback,
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
      ),
    );

    // Load the preference
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_prefKey) ?? true;
    } catch (e) {
      print('[sound] prefs load failed: $e');
    }
  }

  bool get enabled => _enabled;

  Future<void> setEnabled(bool value) async {
    if (_enabled == value) return;
    _enabled = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, value);
    } catch (e) {
      print('[sound] prefs save failed: $e');
    }
  }

  // ---- Event sound methods ----

  Future<void> playKickoff() => _play('match/whistle_kickoff.mp3');
  Future<void> playGoal() => _play('match/crowd_cheer_goal.mp3');
  Future<void> playFullTime() => _play('match/whistle_fulltime.mp3');
  Future<void> playCard() => _play('match/card_buzz.mp3');
  Future<void> playHalftime() => _play('match/halftime_buzzer.mp3');
  Future<void> playVar() => _play('match/var_beep.mp3');

  Future<void> _play(String asset) async {
    if (!_enabled) return;
    if (!_initialized) await init();
    try {
      await _player.stop();
      await _player.play(AssetSource(asset));
    } catch (e) {
      print('[sound] play failed for $asset: $e');
    }
  }

  Future<void> dispose() async {
    await _player.dispose();
    _initialized = false;
  }
}