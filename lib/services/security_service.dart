import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'edge_tts_service.dart';
import 'native_bridge_service.dart';
import 'settings_service.dart';

class SecurityService {
  static final SecurityService instance = SecurityService._();
  SecurityService._();

  final ValueNotifier<bool> sentryArmed = ValueNotifier<bool>(false);
  final ValueNotifier<bool> codeBlackActive = ValueNotifier<bool>(false);
  final ValueNotifier<String?> lastIntruderPhoto = ValueNotifier<String?>(null);

  StreamSubscription<Map<String, dynamic>>? _sentrySub;

  void init() {
    _sentrySub?.cancel();
    _sentrySub = NativeBridgeService.instance.sentryStream.listen((event) async {
      final type = (event['type'] ?? '').toString();
      if (type == 'sentry_breach' && sentryArmed.value) {
        final te = SettingsService.instance.isTelugu;
        await EdgeTtsService.instance.speak(
          te
              ? 'హెచ్చరిక! అనధికార కదలిక గుర్తించబడింది. భద్రతా ఫోటో తీస్తున్నాను.'
              : 'Alert! Unauthorized movement detected. Capturing intruder telemetry.',
        );
        final photoPath =
            await NativeBridgeService.instance.captureCameraPhoto(front: true);
        if (photoPath != null) {
          lastIntruderPhoto.value = photoPath;
          await _sendTelegramAlert(photoPath);
        }
      }
    });
  }

  Future<bool> armSentry() async {
    final ok = await NativeBridgeService.instance.startSentryMode();
    sentryArmed.value = ok;
    return ok;
  }

  Future<void> disarmSentry() async {
    await NativeBridgeService.instance.stopSentryMode();
    sentryArmed.value = false;
  }

  void activateCodeBlack() {
    codeBlackActive.value = true;
  }

  bool disarmCodeBlack(String spokenOrPin) {
    final clean = spokenOrPin.toLowerCase().trim();
    final pin = SettingsService.instance.codeBlackPin;
    if (clean.contains('override alpha') ||
        clean.contains('ఓవర్‌రైడ్ ఆల్ఫా') ||
        clean == pin) {
      codeBlackActive.value = false;
      return true;
    }
    return false;
  }

  Future<void> _sendTelegramAlert(String imagePath) async {
    final s = SettingsService.instance;
    if (s.telegramBotToken.isEmpty || s.telegramChatId.isEmpty) return;
    try {
      final uri = Uri.parse(
        'https://api.telegram.org/bot${s.telegramBotToken}/sendPhoto',
      );
      final req = http.MultipartRequest('POST', uri)
        ..fields['chat_id'] = s.telegramChatId
        ..fields['caption'] =
            '🚨 JARVIS v2 SENTRY BREACH DETECTED at ${DateTime.now().toIso8601String()}'
        ..files.add(await http.MultipartFile.fromPath('photo', imagePath));
      await req.send().timeout(const Duration(seconds: 12));
    } catch (e) {
      debugPrint('[SecurityService] Telegram alert error: $e');
    }
  }

  Future<Map<String, dynamic>> runNetworkAudit() async {
    final interfaces = await NetworkInterface.list(
      includeLoopback: false,
      type: InternetAddressType.IPv4,
    );
    final localIps = interfaces
        .expand((iface) => iface.addresses.map((a) => '${iface.name}: ${a.address}'))
        .toList();

    bool internetOk = false;
    int dnsLatencyMs = -1;
    try {
      final sw = Stopwatch()..start();
      final res = await InternetAddress.lookup('one.one.one.one')
          .timeout(const Duration(seconds: 4));
      sw.stop();
      internetOk = res.isNotEmpty;
      dnsLatencyMs = sw.elapsedMilliseconds;
    } catch (_) {}

    return {
      'interfaces': localIps,
      'internetOk': internetOk,
      'dnsLatencyMs': dnsLatencyMs,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  Future<Map<String, dynamic>> scanAirspace() async {
    String iss = 'Unavailable';
    int aircraftCount = 0;
    try {
      final issResp = await http
          .get(Uri.parse('http://api.open-notify.org/iss-now.json'))
          .timeout(const Duration(seconds: 5));
      if (issResp.statusCode == 200) {
        final data = jsonDecode(issResp.body) as Map<String, dynamic>;
        final pos = data['iss_position'] as Map?;
        iss = 'Lat ${pos?['latitude']}, Lon ${pos?['longitude']}';
      }
    } catch (_) {}

    try {
      // India corridor bounding box
      final skyResp = await http
          .get(Uri.parse(
              'https://opensky-network.org/api/states/all?lamin=12.0&lomin=74.0&lamax=22.0&lomax=84.0'))
          .timeout(const Duration(seconds: 6));
      if (skyResp.statusCode == 200) {
        final data = jsonDecode(skyResp.body) as Map<String, dynamic>;
        final states = data['states'] as List?;
        aircraftCount = states?.length ?? 0;
      }
    } catch (_) {}

    return {
      'issPosition': iss,
      'aircraftDetected': aircraftCount,
      'scannedAt': DateTime.now().toIso8601String(),
    };
  }

  void dispose() {
    _sentrySub?.cancel();
  }
}
