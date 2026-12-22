// ignore_for_file: constant_identifier_names

import 'dart:async';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'volume_button_service.g.dart';

enum VolumeButtonEvent {
  VOLUME_UP,
  VOLUME_DOWN,
}

class VolumeButtonService {
  static const EventChannel _channel =
      EventChannel('com.example.thae_nge_lay/volume_button');

  final StreamController<VolumeButtonEvent>? _testController;
  StreamSubscription? _testSubscription;
  StreamSubscription? _platformSubscription;
  final StreamController<VolumeButtonEvent> _controller =
      StreamController<VolumeButtonEvent>.broadcast();

  VolumeButtonService({StreamController<VolumeButtonEvent>? testController})
      : _testController = testController {
    if (_testController != null) {
      _testSubscription = _testController.stream.listen(_controller.add);
    } else {
      _initPlatformListener();
    }
  }

  void _initPlatformListener() {
    try {
      _platformSubscription = _channel.receiveBroadcastStream().listen(
        (dynamic event) {
          if (event == 'VOLUME_UP') {
            _controller.add(VolumeButtonEvent.VOLUME_UP);
          } else if (event == 'VOLUME_DOWN') {
            _controller.add(VolumeButtonEvent.VOLUME_DOWN);
          }
        },
        onError: (_) {
          // Graceful ignore when running in environments without the native channel
        },
      );
    } catch (_) {
      // Platform channel not available (e.g. tests or desktop)
    }
  }

  Stream<VolumeButtonEvent> get volumeButtonEvents => _controller.stream;

  /// Test helper to simulate volume button presses in unit/widget tests
  void simulateButtonPress(VolumeButtonEvent event) {
    _controller.add(event);
  }

  void dispose() {
    _testSubscription?.cancel();
    _platformSubscription?.cancel();
    _controller.close();
  }
}

@Riverpod(keepAlive: true)
VolumeButtonService volumeButtonService(Ref ref) {
  final service = VolumeButtonService();
  ref.onDispose(() => service.dispose());
  return service;
}
