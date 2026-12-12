import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shizuku_api/shizuku_api.dart';
import '../models/skill.dart';

class NativeBridgeService {
  static final NativeBridgeService instance = NativeBridgeService._();
  NativeBridgeService._();

  static const MethodChannel _channel = MethodChannel('com.privateagent/accessibility');
  static const MethodChannel _speechChannel = MethodChannel('com.privateagent/speech');
  static const EventChannel _speechEvents = EventChannel('com.privateagent/speech_events');
  static const EventChannel _sentryEvents = EventChannel('com.privateagent/sentry_events');
  static const EventChannel _gestureEvents = EventChannel('com.privateagent/gesture_events');

  final ShizukuApi _shizuku = ShizukuApi();

  Stream<Map<String, dynamic>> get speechStream => _speechEvents
      .receiveBroadcastStream()
      .map((e) => Map<String, dynamic>.from(e as Map));

  Stream<Map<String, dynamic>> get sentryStream => _sentryEvents
      .receiveBroadcastStream()
      .map((e) => Map<String, dynamic>.from(e as Map));

  Stream<Map<String, dynamic>> get gestureStream => _gestureEvents
      .receiveBroadcastStream()
      .map((e) => Map<String, dynamic>.from(e as Map));

  Future<bool> isAccessibilityEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isAccessibilityEnabled') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }

  Future<void> openOverlaySettings() async {
    try {
      await _channel.invokeMethod('openOverlaySettings');
    } catch (_) {}
  }

  Future<void> openBatteryOptimizationSettings() async {
    try {
      await _channel.invokeMethod('openBatteryOptimizationSettings');
    } catch (_) {}
  }

  Future<bool> isNotificationListenerEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isNotificationListenerEnabled') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openNotificationListenerSettings() async {
    try {
      await _channel.invokeMethod('openNotificationListenerSettings');
    } catch (_) {}
  }

  Future<List<ScreenNode>> dumpScreen() async {
    try {
      final raw = await _channel.invokeMethod<String>('dumpScreen') ?? '[]';
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => ScreenNode.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (e) {
      debugPrint('[NativeBridge] dumpScreen error: $e');
      return [];
    }
  }

  Future<bool> tap(int x, int y) async {
    try {
      return await _channel.invokeMethod<bool>('tap', {'x': x, 'y': y}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> swipe(int x1, int y1, int x2, int y2, {int durationMs = 350}) async {
    try {
      return await _channel.invokeMethod<bool>('swipe', {
            'x1': x1,
            'y1': y1,
            'x2': x2,
            'y2': y2,
            'durationMs': durationMs,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> inputText(String text) async {
    try {
      return await _channel.invokeMethod<bool>('inputText', {'text': text}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> performGlobalAction(String action) async {
    try {
      return await _channel.invokeMethod<bool>('performGlobalAction', {'action': action}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> takeScreenshot() async {
    try {
      return await _channel.invokeMethod<String>('takeScreenshot');
    } catch (_) {
      return null;
    }
  }

  Future<String?> captureCameraPhoto({bool front = true}) async {
    try {
      return await _channel.invokeMethod<String>('captureCameraPhoto', {'front': front});
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getInstalledApps() async {
    try {
      final raw = await _channel.invokeMethod<String>('getInstalledApps') ?? '[]';
      final list = jsonDecode(raw) as List;
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> launchApp(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>('launchApp', {'packageName': packageName}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getContacts() async {
    try {
      final raw = await _channel.invokeMethod<String>('getContacts') ?? '[]';
      final list = jsonDecode(raw) as List;
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getSmsMessages({int limit = 15}) async {
    try {
      final raw =
          await _channel.invokeMethod<String>('getSmsMessages', {'limit': limit}) ?? '[]';
      final list = jsonDecode(raw) as List;
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> sendSms(String number, String message) async {
    try {
      return await _channel.invokeMethod<bool>('sendSms', {
            'number': number,
            'message': message,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getEmailNotifications() async {
    try {
      final raw = await _channel.invokeMethod<String>('getEmailNotifications') ?? '[]';
      final list = jsonDecode(raw) as List;
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getBatteryStatus() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getBatteryStatus');
      return res ?? {};
    } catch (_) {
      return {};
    }
  }

  Future<Map<String, dynamic>> getDeviceInfo() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getDeviceInfo');
      return res ?? {};
    } catch (_) {
      return {};
    }
  }

  Future<bool> setBrightness(double level) async {
    try {
      return await _channel.invokeMethod<bool>('setBrightness', {'level': level}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setVolume(double level) async {
    try {
      return await _channel.invokeMethod<bool>('setVolume', {'level': level}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setAlarm(int hour, int minute, String label) async {
    try {
      return await _channel.invokeMethod<bool>('setAlarm', {
            'hour': hour,
            'minute': minute,
            'label': label,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  // Sentry & Air Gestures & Macro Recorder
  Future<bool> startSentryMode() async {
    try {
      return await _channel.invokeMethod<bool>('startSentryMode') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> stopSentryMode() async {
    try {
      return await _channel.invokeMethod<bool>('stopSentryMode') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> startAirGestures() async {
    try {
      return await _channel.invokeMethod<bool>('startAirGestures') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> stopAirGestures() async {
    try {
      return await _channel.invokeMethod<bool>('stopAirGestures') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> startMacroRecording() async {
    try {
      return await _channel.invokeMethod<bool>('startMacroRecording') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<List<MacroStep>> stopMacroRecording() async {
    try {
      final raw = await _channel.invokeMethod<String>('stopMacroRecording') ?? '[]';
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => MacroStep.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> showLocalNotification(String title, String body) async {
    try {
      await _channel.invokeMethod('showLocalNotification', {'title': title, 'body': body});
    } catch (_) {}
  }

  // Speech & Audio playback
  Future<bool> startVoiceRecognition({String locale = 'te-IN'}) async {
    try {
      return await _speechChannel.invokeMethod<bool>(
            'startVoiceRecognition',
            {'locale': locale},
          ) ??
          false;
    } catch (e) {
      debugPrint('[NativeBridge] startVoiceRecognition error: $e');
      return false;
    }
  }

  Future<void> stopVoiceRecognition() async {
    try {
      await _speechChannel.invokeMethod('stopVoiceRecognition');
    } catch (_) {}
  }

  Future<bool> playAudioFile(String filePath) async {
    try {
      return await _speechChannel.invokeMethod<bool>(
            'playAudioFile',
            {'path': filePath},
          ) ??
          false;
    } catch (e) {
      debugPrint('[NativeBridge] playAudioFile error: $e');
      return false;
    }
  }

  Future<void> stopAudioFile() async {
    try {
      await _speechChannel.invokeMethod('stopAudioFile');
    } catch (_) {}
  }

  Future<void> startAlwaysOnService() async {
    try {
      await _speechChannel.invokeMethod('startAlwaysOnService');
    } catch (_) {}
  }

  Future<void> stopAlwaysOnService() async {
    try {
      await _speechChannel.invokeMethod('stopAlwaysOnService');
    } catch (_) {}
  }

  // Shizuku status & shell runner
  Future<Map<String, bool>> getShizukuStatus() async {
    try {
      final active = await _shizuku.pingBinder() ?? false;
      final granted = active ? (await _shizuku.checkPermission() ?? false) : false;
      return {'active': active, 'granted': granted};
    } catch (_) {
      return {'active': false, 'granted': false};
    }
  }

  Future<bool> requestShizukuPermission() async {
    try {
      return await _shizuku.requestPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> runShizukuCommand(String command) async {
    try {
      final status = await getShizukuStatus();
      if (status['active'] != true || status['granted'] != true) return null;
      return await _shizuku.runCommand(command);
    } catch (e) {
      return 'Shizuku error: $e';
    }
  }
}
