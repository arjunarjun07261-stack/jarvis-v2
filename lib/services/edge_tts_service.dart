import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'native_bridge_service.dart';
import 'settings_service.dart';

class EdgeTtsService {
  static final EdgeTtsService instance = EdgeTtsService._();
  EdgeTtsService._();

  static const String _trustedToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  static const String _secMsGecVersion = '1-130.0.2849.68';
  static const int _winEpoch = 11644473600;

  final FlutterTts _localTts = FlutterTts();
  final Uuid _uuid = const Uuid();
  bool _localInit = false;
  DateTime? _neuralCooldownUntil;

  final ValueNotifier<bool> isSpeaking = ValueNotifier<bool>(false);
  VoidCallback? onSpeechComplete;

  Future<void> init() async {
    if (_localInit) return;
    _localInit = true;
    _localTts.setStartHandler(() => isSpeaking.value = true);
    _localTts.setCompletionHandler(() {
      isSpeaking.value = false;
      onSpeechComplete?.call();
    });
    _localTts.setCancelHandler(() {
      isSpeaking.value = false;
    });
    _localTts.setErrorHandler((_) {
      isSpeaking.value = false;
    });
    await _localTts.setSpeechRate(0.48);
    await _localTts.setPitch(1.0);
    await _localTts.setVolume(1.0);
  }

  String _generateSecMsGec() {
    final unixSeconds = DateTime.now().toUtc().millisecondsSinceEpoch / 1000.0;
    var ticks = unixSeconds + _winEpoch;
    ticks -= ticks % 300;
    final intTicks = (ticks * 10000000).round();
    final strToHash = '$intTicks$_trustedToken';
    return sha256.convert(utf8.encode(strToHash)).toString().toUpperCase();
  }

  String _pickVoiceForText(String text, String configuredVoice) {
    final hasTelugu = RegExp(r'[\u0C00-\u0C7F]').hasMatch(text);
    final hasHindi = RegExp(r'[\u0900-\u097F]').hasMatch(text);
    if (hasTelugu && !configuredVoice.startsWith('te-IN')) {
      return 'te-IN-ShrutiNeural';
    }
    if (hasHindi && !configuredVoice.startsWith('hi-IN')) {
      return 'hi-IN-SwaraNeural';
    }
    return configuredVoice;
  }

  String sanitizeForSpeech(String raw) {
    return raw
        .replaceAll(RegExp(r'```[\s\S]*?```'), ' code snippet ')
        .replaceAll(RegExp(r'[*_`#>\[\]()]'), ' ')
        .replaceAll(RegExp(r'https?://\S+'), ' link ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<void> speak(String rawText) async {
    await init();
    final text = sanitizeForSpeech(rawText);
    if (text.isEmpty) return;

    await stop();

    final settings = SettingsService.instance;
    final voice = _pickVoiceForText(text, settings.neuralVoice);

    final canTryNeural = settings.useNeuralVoice &&
        (_neuralCooldownUntil == null || DateTime.now().isAfter(_neuralCooldownUntil!));

    if (canTryNeural) {
      try {
        final mp3File = await _synthesizeEdgeMp3(text, voice);
        if (mp3File != null && await mp3File.exists()) {
          isSpeaking.value = true;
          final started = await NativeBridgeService.instance.playAudioFile(mp3File.path);
          if (started) return;
        }
      } catch (e) {
        debugPrint('[EdgeTtsService] Neural voice error, falling back to local TTS: $e');
        _neuralCooldownUntil = DateTime.now().add(const Duration(minutes: 3));
      }
    }

    await _speakLocalFallback(text, voice);
  }

  Future<File?> _synthesizeEdgeMp3(String text, String voice) async {
    final secMsGec = _generateSecMsGec();
    final reqId = _uuid.v4().replaceAll('-', '');
    final url =
        'wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1'
        '?TrustedClientToken=$_trustedToken'
        '&Sec-MS-GEC=$secMsGec'
        '&Sec-MS-GEC-Version=$_secMsGecVersion'
        '&ConnectionId=$reqId';

    final ws = await WebSocket.connect(
      url,
      headers: {
        'Origin': 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36 Edg/130.0.0.0',
      },
    ).timeout(const Duration(seconds: 7));

    final audioChunks = <int>[];
    final completer = Completer<void>();
    final nowRfc = DateTime.now().toUtc().toIso8601String();

    ws.listen(
      (data) {
        if (data is String) {
          if (data.contains('Path:turn.end')) {
            if (!completer.isCompleted) completer.complete();
          }
        } else if (data is List<int>) {
          // Binary Edge message: 2-byte big-endian header length + header + audio payload
          if (data.length > 2) {
            final headerLen = (data[0] << 8) | data[1];
            final payloadStart = 2 + headerLen;
            if (payloadStart < data.length) {
              audioChunks.addAll(data.sublist(payloadStart));
            }
          }
        }
      },
      onError: (e) {
        if (!completer.isCompleted) completer.completeError(e);
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete();
      },
    );

    final configMsg =
        'X-Timestamp:$nowRfc\r\n'
        'Content-Type:application/json; charset=utf-8\r\n'
        'Path:speech.config\r\n\r\n'
        '{"context":{"synthesis":{"audio":{"metadataoptions":{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"},"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}';
    ws.add(configMsg);

    final escapedText = const HtmlEscape().convert(text);
    final lang = voice.split('-').take(2).join('-');
    final ssml =
        "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='$lang'>"
        "<voice name='$voice'><prosody pitch='+0Hz' rate='+4%' volume='+0%'>$escapedText</prosody></voice>"
        "</speak>";

    final ssmlMsg =
        'X-RequestId:$reqId\r\n'
        'Content-Type:application/ssml+xml\r\n'
        'X-Timestamp:$nowRfc\r\n'
        'Path:ssml\r\n\r\n$ssml';
    ws.add(ssmlMsg);

    await completer.future.timeout(const Duration(seconds: 12));
    await ws.close();

    if (audioChunks.isEmpty) return null;
    final dir = await getTemporaryDirectory();
    final outFile = File('${dir.path}/jarvis_tts_$reqId.mp3');
    await outFile.writeAsBytes(audioChunks, flush: true);
    return outFile;
  }

  Future<void> _speakLocalFallback(String text, String voice) async {
    String locale = 'en-IN';
    if (voice.startsWith('te-IN') || RegExp(r'[\u0C00-\u0C7F]').hasMatch(text)) {
      locale = 'te-IN';
    } else if (voice.startsWith('hi-IN') || RegExp(r'[\u0900-\u097F]').hasMatch(text)) {
      locale = 'hi-IN';
    } else if (voice.startsWith('en-GB')) {
      locale = 'en-GB';
    } else if (voice.startsWith('en-US')) {
      locale = 'en-US';
    }
    await _localTts.setLanguage(locale);
    isSpeaking.value = true;
    await _localTts.speak(text);
  }

  Future<void> stop() async {
    isSpeaking.value = false;
    await NativeBridgeService.instance.stopAudioFile();
    await _localTts.stop();
  }
}
