import 'dart:async';
import 'package:flutter/foundation.dart';
import 'edge_tts_service.dart';
import 'native_bridge_service.dart';
import 'settings_service.dart';

class VoiceService {
  static final VoiceService instance = VoiceService._();
  VoiceService._();

  final ValueNotifier<bool> isListening = ValueNotifier<bool>(false);
  final ValueNotifier<String> partialTranscript = ValueNotifier<String>('');
  final ValueNotifier<double> audioLevel = ValueNotifier<double>(0.0);

  StreamSubscription<Map<String, dynamic>>? _sub;
  void Function(String transcript)? onFinalTranscript;
  Completer<bool?>? _confirmationCompleter;

  void init({void Function(String transcript)? onCommand}) {
    onFinalTranscript = onCommand;
    _sub?.cancel();
    _sub = NativeBridgeService.instance.speechStream.listen((event) {
      final type = (event['type'] ?? '').toString();
      switch (type) {
        case 'status':
          final status = (event['status'] ?? '').toString();
          isListening.value = status == 'listening' || status == 'ready';
          if (status == 'audioDone') {
            EdgeTtsService.instance.isSpeaking.value = false;
            EdgeTtsService.instance.onSpeechComplete?.call();
          }
          break;
        case 'rms':
          final rms = (event['rms'] as num?)?.toDouble() ?? 0.0;
          audioLevel.value = ((rms + 2.0) / 12.0).clamp(0.0, 1.0);
          break;
        case 'partial':
          partialTranscript.value = (event['text'] ?? '').toString();
          break;
        case 'final':
          final text = (event['text'] ?? '').toString().trim();
          partialTranscript.value = '';
          isListening.value = false;
          audioLevel.value = 0.0;
          if (text.isEmpty) return;

          if (EdgeTtsService.instance.isSpeaking.value) {
            debugPrint('[VoiceService] Ignoring speech result during TTS: "$text"');
            return;
          }

          if (_confirmationCompleter != null && !_confirmationCompleter!.isCompleted) {
            final ans = _parseYesNo(text);
            if (ans != null) {
              _confirmationCompleter!.complete(ans);
              return;
            }
          }

          onFinalTranscript?.call(text);
          break;
        case 'error':
          isListening.value = false;
          audioLevel.value = 0.0;
          if (SettingsService.instance.alwaysOnWake &&
              !EdgeTtsService.instance.isSpeaking.value) {
            Future.delayed(const Duration(milliseconds: 900), () {
              if (SettingsService.instance.alwaysOnWake && !isListening.value) {
                startListening();
              }
            });
          }
          break;
      }
    });
  }

  Future<bool> startListening({String? locale}) async {
    await EdgeTtsService.instance.stop();
    final targetLocale = locale ?? SettingsService.instance.speechLocale;
    final ok = await NativeBridgeService.instance.startVoiceRecognition(locale: targetLocale);
    isListening.value = ok;
    return ok;
  }

  Future<void> stopListening() async {
    isListening.value = false;
    audioLevel.value = 0.0;
    await NativeBridgeService.instance.stopVoiceRecognition();
  }

  String? extractWakeCommand(String input) {
    final cleaned = input.trim();
    final wakeRegex = RegExp(
      r'^(?:hey|ok|hi|hello|wake\s+up|హే|ఓకే|హలో)?\s*(?:jarvis|aurora|జార్విస్|అరోరా)[,:\s]*(.*)$',
      caseSensitive: false,
    );
    final match = wakeRegex.firstMatch(cleaned);
    if (match != null) {
      return (match.group(1) ?? '').trim();
    }
    return null;
  }

  bool? _parseYesNo(String text) {
    final low = text.toLowerCase().trim();
    if (RegExp(r'\b(yes|yeah|yep|sure|okay|ok|confirm|do it|proceed)\b').hasMatch(low) ||
        low.contains('అవును') ||
        low.contains('సరే') ||
        low.contains('ఓకే') ||
        low.contains('చెయ్')) {
      return true;
    }
    if (RegExp(r'\b(no|nope|cancel|stop|nevermind|dont)\b').hasMatch(low) ||
        low.contains('కాదు') ||
        low.contains('వద్దు') ||
        low.contains('ఆపు')) {
      return false;
    }
    return null;
  }

  Future<bool?> awaitYesNoConfirmation({Duration timeout = const Duration(seconds: 7)}) async {
    if (!SettingsService.instance.voiceConfirmEnabled) return null;
    _confirmationCompleter = Completer<bool?>();
    await startListening();
    return _confirmationCompleter!.future.timeout(timeout, onTimeout: () {
      stopListening();
      return null;
    });
  }

  void dispose() {
    _sub?.cancel();
  }
}
