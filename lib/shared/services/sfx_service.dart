import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

final sfxProvider = Provider<SfxService>((ref) {
  final service = SfxService();
  ref.onDispose(service.dispose);
  return service;
});

enum Sfx { pop, success, wrong, levelUp, coin }

class SfxService {
  static const Map<Sfx, String> _files = {
    Sfx.pop: 'assets/audio/pop.mp3',
    Sfx.success: 'assets/audio/success.mp3',
    Sfx.wrong: 'assets/audio/wrong.mp3',
    Sfx.levelUp: 'assets/audio/level_up.mp3',
    Sfx.coin: 'assets/audio/coin.mp3',
  };

  final Map<Sfx, AudioPlayer> _players = {};

  AudioPlayer _player(Sfx sfx) => _players.putIfAbsent(sfx, AudioPlayer.new);

  Future<void> play(Sfx sfx) async {
    try {
      final player = _player(sfx);
      await player.setAsset(_files[sfx]!);
      await player.seek(Duration.zero);
      unawaited(player.play());
    } catch (e) {
      debugPrint('SFX ${sfx.name} unavailable: $e');
    }
  }

  void dispose() {
    for (final p in _players.values) {
      p.dispose();
    }
    _players.clear();
  }
}
