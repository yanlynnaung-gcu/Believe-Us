import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/utils/image_provider_helper.dart';

part 'audio_playback_service.g.dart';

class PlaybackState {
  final String? activeAudioPath;
  final bool isPlaying;
  final Duration position;
  final Duration totalDuration;

  const PlaybackState({
    this.activeAudioPath,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.totalDuration = Duration.zero,
  });

  PlaybackState copyWith({
    String? activeAudioPath,
    bool? isPlaying,
    Duration? position,
    Duration? totalDuration,
  }) {
    return PlaybackState(
      activeAudioPath: activeAudioPath ?? this.activeAudioPath,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      totalDuration: totalDuration ?? this.totalDuration,
    );
  }
}

class AudioPlaybackService {
  final AudioPlayer _player = AudioPlayer();
  final StreamController<PlaybackState> _stateController =
      StreamController<PlaybackState>.broadcast();

  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;

  PlaybackState _currentState = const PlaybackState();
  Stream<PlaybackState> get stateStream => _stateController.stream;
  PlaybackState get currentState => _currentState;

  AudioPlaybackService() {
    _initStreams();
  }

  void _emitState(PlaybackState nextState) {
    _currentState = nextState;
    if (!_stateController.isClosed) {
      _stateController.add(_currentState);
    }
  }

  void _initStreams() {
    _playerStateSub = _player.playerStateStream.listen((playerState) {
      final isPlaying = playerState.playing &&
          playerState.processingState != ProcessingState.completed;
      _emitState(_currentState.copyWith(isPlaying: isPlaying));

      if (playerState.processingState == ProcessingState.completed) {
        _emitState(_currentState.copyWith(
          isPlaying: false,
          position: Duration.zero,
        ));
      }
    });

    _positionSub = _player.positionStream.listen((position) {
      _emitState(_currentState.copyWith(position: position));
    });

    _durationSub = _player.durationStream.listen((duration) {
      if (duration != null) {
        _emitState(_currentState.copyWith(totalDuration: duration));
      }
    });
  }

  Future<void> playAudio(String path) async {
    try {
      final resolvedPath = getAudioUrl(path) ?? path;

      if (_currentState.activeAudioPath == path) {
        if (_currentState.isPlaying) {
          await _player.pause();
        } else {
          await _player.play();
        }
        return;
      }

      await _player.stop();
      _emitState(PlaybackState(
        activeAudioPath: path,
        isPlaying: true,
      ));

      if (resolvedPath.startsWith('http://') || resolvedPath.startsWith('https://')) {
        await _player.setUrl(resolvedPath);
      } else {
        final cleanFilePath = resolvedPath.startsWith('file://')
            ? resolvedPath.replaceFirst('file://', '')
            : resolvedPath;
        await _player.setFilePath(cleanFilePath);
      }
      await _player.play();
    } catch (e) {
      debugPrint('[AudioPlaybackService] Playback error for $path: $e');
      _emitState(const PlaybackState());
    }
  }

  Future<void> pauseAudio() async {
    await _player.pause();
  }

  Future<void> stopAudio() async {
    await _player.stop();
    _emitState(const PlaybackState());
  }

  Future<void> dispose() async {
    await _playerStateSub?.cancel();
    await _positionSub?.cancel();
    await _durationSub?.cancel();
    await _player.dispose();
    if (!_stateController.isClosed) {
      await _stateController.close();
    }
  }
}

@Riverpod(keepAlive: true)
AudioPlaybackService audioPlaybackService(Ref ref) {
  final service = AudioPlaybackService();
  ref.onDispose(() => service.dispose());
  return service;
}
