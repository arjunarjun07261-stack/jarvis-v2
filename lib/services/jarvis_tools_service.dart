import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'ai_service.dart';
import 'native_bridge_service.dart';
import 'security_service.dart';
import 'settings_service.dart';

class ToolExecutionResult {
  final bool handled;
  final String reply;
  final String? badge;
  final String? navigateTo;

  const ToolExecutionResult({
    required this.handled,
    required this.reply,
    this.badge,
    this.navigateTo,
  });
}

class JarvisToolsService {
  static final JarvisToolsService instance = JarvisToolsService._();
  JarvisToolsService._();

  Future<ToolExecutionResult> tryHandleIntent(String rawInput) async {
    final text = rawInput.trim();
    final low = text.toLowerCase();
    final te = SettingsService.instance.isTelugu || _containsTelugu(text);

    // 1. Code Black
    if (low.contains('code black') ||
        low.contains('కోడ్ బ్లాక్') ||
        low.contains('lockout')) {
      if (low.contains('stop') || low.contains('disarm') || low.contains('ఆపు')) {
        SecurityService.instance.disarmCodeBlack('override alpha');
        return ToolExecutionResult(
          handled: true,
          badge: 'CODE BLACK',
          reply: te
              ? 'కోడ్ బ్లాక్ డిజేబుల్ చేయబడింది. స్వాగతం!'
              : 'Code Black disarmed. Biometrics verified, welcome back.',
        );
      }
      SecurityService.instance.activateCodeBlack();
      return ToolExecutionResult(
        handled: true,
        badge: 'CODE BLACK',
        navigateTo: 'code_black',
        reply: te
            ? 'కోడ్ బ్లాక్ హార్డ్‌వేర్ లాకౌట్ ప్రారంభించబడింది.'
            : 'Code Black deceptive lockout protocol engaged.',
      );
    }

    // 2. Sentry Watchdog
    if (low.contains('sentry') || low.contains('సెంట్రీ')) {
      if (low.contains('stop') || low.contains('disarm') || low.contains('ఆపు')) {
        await SecurityService.instance.disarmSentry();
        return ToolExecutionResult(
          handled: true,
          badge: 'SENTRY OFF',
          reply: te
              ? 'సెంట్రీ సెక్యూరిటీ ప్రోటోకాల్ ఆపివేయబడింది.'
              : 'Standing down Sentry Protocol. Watchdog disarmed.',
        );
      }
      final ok = await SecurityService.instance.armSentry();
      return ToolExecutionResult(
        handled: true,
        badge: ok ? 'SENTRY ON' : 'SENTRY ERR',
        reply: ok
            ? (te
                ? 'సెంట్రీ వాచ్‌డాగ్ యాక్టివ్ అయింది. ఫోన్ కదిలిస్తే వెంటనే అలర్ట్ వస్తుంది.'
                : 'Sentry Protocol armed. Motion perimeter established.')
            : (te
                ? 'సెంట్రీ సెన్సార్లను యాక్టివేట్ చేయలేకపోయాను.'
                : 'Sentry sensors could not be engaged.'),
      );
    }

    // 3. Air Gestures
    if (low.contains('air gesture') || low.contains('ఎయిర్ గెస్చర్')) {
      if (low.contains('stop') || low.contains('off') || low.contains('ఆపు')) {
        await NativeBridgeService.instance.stopAirGestures();
        return ToolExecutionResult(
          handled: true,
          badge: 'AIR GESTURES OFF',
          reply: te
              ? 'జీరో-టచ్ ఎయిర్ గెస్చర్ సెన్సార్లు ఆపివేయబడ్డాయి.'
              : 'Air gesture sensors disengaged.',
        );
      }
      final ok = await NativeBridgeService.instance.startAirGestures();
      return ToolExecutionResult(
        handled: true,
        badge: ok ? 'AIR GESTURES ON' : 'SENSOR N/A',
        reply: ok
            ? (te
                ? 'జీరో-టచ్ ఎయిర్ గెస్చర్లు సిద్ధం! స్క్రీన్ పై చేయి ఊపి కంట్రోల్ చేయండి.'
                : 'Zero-touch air gestures engaged. Proximity sensor monitoring active.')
            : (te
                ? 'ఈ డివైస్‌లో ప్రాక్సిమిటీ సెన్సార్ అందుబాటులో లేదు.'
                : 'Proximity sensor unavailable for air gestures.'),
      );
    }

    // 4. Battery / Arc Reactor Telemetry
    if (low.contains('battery') ||
        low.contains('arc reactor') ||
        low.contains('బ్యాటరీ') ||
        low.contains('ఛార్జింగ్')) {
      final info = await NativeBridgeService.instance.getBatteryStatus();
      final level = info['level'] ?? '--';
      final temp = info['tempC'] ?? '--';
      final charging = info['isCharging'] == true;
      final watts = info['watts'] ?? '0.0';
      return ToolExecutionResult(
        handled: true,
        badge: 'ARC REACTOR',
        reply: te
            ? 'ఆర్క్ రియాక్టర్ స్థితి: బ్యాటరీ $level% (${charging ? "ఛార్జింగ్ $watts W" : "రిజర్వ్ మోడ్"}), ఉష్ణోగ్రత $temp°C.'
            : 'Arc Reactor telemetry: Battery at $level% (${charging ? "charging at $watts W" : "internal reserves"}), core temp $temp°C.',
      );
    }

    // 5. Brightness / Volume
    final brightMatch = RegExp(r'(?:brightness|బ్రైట్‌నెస్)\s*(\d+)').firstMatch(low);
    if (brightMatch != null) {
      final pct = (int.tryParse(brightMatch.group(1)!) ?? 50).clamp(5, 100);
      await NativeBridgeService.instance.setBrightness(pct / 100.0);
      return ToolExecutionResult(
        handled: true,
        badge: 'BRIGHTNESS',
        reply: te ? 'స్క్రీన్ బ్రైట్‌నెస్ $pct% కు మార్చబడింది.' : 'Screen brightness set to $pct%.',
      );
    }

    final volMatch = RegExp(r'(?:volume|వాల్యూమ్)\s*(\d+)').firstMatch(low);
    if (volMatch != null) {
      final pct = (int.tryParse(volMatch.group(1)!) ?? 60).clamp(0, 100);
      await NativeBridgeService.instance.setVolume(pct / 100.0);
      return ToolExecutionResult(
        handled: true,
        badge: 'AUDIO',
        reply: te ? 'వాల్యూమ్ $pct% కు సెట్ చేయబడింది.' : 'System volume set to $pct%.',
      );
    }

    // 6. Open App (e.g., "open whatsapp", "youtube ఓపెన్ చెయ్")
    final openMatch = RegExp(
      r'^(?:open|launch|start)\s+([a-zA-Z0-9 ._-]+)$',
      caseSensitive: false,
    ).firstMatch(text);
    final openTeMatch = RegExp(r'^(.+?)\s*(?:ఓపెన్|తెరువు)').firstMatch(text);
    final targetApp = (openMatch?.group(1) ?? openTeMatch?.group(1))?.trim();
    if (targetApp != null && targetApp.isNotEmpty) {
      final apps = await NativeBridgeService.instance.getInstalledApps();
      final match = apps.cast<Map<String, dynamic>?>().firstWhere(
        (a) =>
            (a?['name'] ?? '').toString().toLowerCase().contains(targetApp.toLowerCase()),
        orElse: () => null,
      );
      if (match != null) {
        final ok = await NativeBridgeService.instance
            .launchApp(match['packageName'].toString());
        if (ok) {
          return ToolExecutionResult(
            handled: true,
            badge: 'APP LAUNCH',
            reply: te
                ? '${match['name']} ఓపెన్ చేస్తున్నాను.'
                : 'Launching ${match['name']}.',
          );
        }
      }
    }

    // 7. Weather
    if (low.contains('weather') || low.contains('వాతావరణం')) {
      final cityMatch = RegExp(r'(?:weather in|వాతావరణం)\s+([a-zA-Z ]+)').firstMatch(low);
      final city = cityMatch?.group(1)?.trim() ?? 'Hyderabad';
      final w = await fetchWeather(city);
      return ToolExecutionResult(handled: true, badge: 'WEATHER', reply: w);
    }

    // 8. Notes save / read
    if (low.startsWith('save note ') || low.startsWith('నోట్ సేవ్ ')) {
      final content = text.replaceFirst(RegExp(r'^(save note|నోట్ సేవ్)\s+', caseSensitive: false), '');
      await SettingsService.instance.addNote(content);
      return ToolExecutionResult(
        handled: true,
        badge: 'KNOWLEDGE',
        reply: te ? 'మీ నోట్ సేవ్ చేయబడింది: "$content"' : 'Note saved in knowledge base: "$content"',
      );
    }

    // 9. Read Screen / Summarize Screen
    if (low.contains('read screen') ||
        low.contains('what is on my screen') ||
        low.contains('స్క్రీన్ చదువు')) {
      final enabled = await NativeBridgeService.instance.isAccessibilityEnabled();
      if (!enabled) {
        return ToolExecutionResult(
          handled: true,
          badge: 'ACCESSIBILITY',
          reply: te
              ? 'స్క్రీన్ చదవడానికి ముందు Accessibility Service ని ఆన్ చేయండి.'
              : 'Accessibility service is OFF. Please enable JARVIS v2 Screen Control in settings.',
        );
      }
      final nodes = await NativeBridgeService.instance.dumpScreen();
      final dump = nodes.take(45).map((n) => n.toCompactString()).join('\n');
      final summary = await AiService.instance.chat(
        userMessage: 'Summarize what is on this Android screen in 2-3 clear sentences:\n$dump',
        teluguPreferred: te,
      );
      return ToolExecutionResult(handled: true, badge: 'SCREEN VISION', reply: summary);
    }

    // 10. News Briefing
    if (low.contains('news') || low.contains('వార్తలు') || low.contains('briefing')) {
      final briefing = await fetchTopNews(te);
      return ToolExecutionResult(handled: true, badge: 'BRIEFING', reply: briefing);
    }

    // 11. YouTube search shortcut
    final ytMatch = RegExp(r'(?:play|search youtube for)\s+(.+)', caseSensitive: false).firstMatch(text);
    if (ytMatch != null && (low.contains('youtube') || low.startsWith('play '))) {
      final q = Uri.encodeComponent(ytMatch.group(1)!.trim());
      await launchUrl(
        Uri.parse('https://www.youtube.com/results?search_query=$q'),
        mode: LaunchMode.externalApplication,
      );
      return ToolExecutionResult(
        handled: true,
        badge: 'MEDIA',
        reply: te ? 'YouTube లో వెతుకుతున్నాను.' : 'Opening YouTube search.',
      );
    }

    return const ToolExecutionResult(handled: false, reply: '');
  }

  Future<String> fetchWeather(String city) async {
    try {
      final resp = await http
          .get(Uri.parse('https://wttr.in/${Uri.encodeComponent(city)}?format=j1'))
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final cur = (data['current_condition'] as List).first as Map<String, dynamic>;
        final temp = cur['temp_C'];
        final feels = cur['FeelsLikeC'];
        final desc = ((cur['weatherDesc'] as List).first as Map)['value'];
        final humidity = cur['humidity'];
        return SettingsService.instance.isTelugu
            ? '$city లో ప్రస్తుత వాతావరణం: $temp°C (Feels like $feels°C), $desc, తేమ $humidity%.'
            : 'Current weather in $city: $temp°C (feels like $feels°C), $desc, humidity $humidity%.';
      }
    } catch (_) {}
    return 'Unable to fetch weather for $city right now.';
  }

  Future<String> fetchTopNews(bool telugu) async {
    try {
      final resp = await http
          .get(Uri.parse('https://news.google.com/rss?hl=en-IN&gl=IN&ceid=IN:en'))
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final titles = RegExp(r'<title><!\[CDATA\[(.*?)\]\]></title>|<title>(.*?)</title>')
            .allMatches(resp.body)
            .map((m) => (m.group(1) ?? m.group(2) ?? '').trim())
            .where((t) => t.isNotEmpty && !t.contains('Google News'))
            .take(5)
            .toList();
        if (titles.isNotEmpty) {
          final raw = titles.map((t) => '- $t').join('\n');
          if (telugu) {
            return await AiService.instance.chat(
              userMessage: 'Summarize these top 5 headlines concisely in natural Telugu bullet points:\n$raw',
              teluguPreferred: true,
            );
          }
          return 'Top Headlines:\n$raw';
        }
      }
    } catch (_) {}
    return telugu ? 'వార్తలు లోడ్ కాలేదు.' : 'Could not fetch live headlines right now.';
  }

  Future<String> translateDiplomatic(String sourceText, String targetLang) async {
    final prompt =
        'You are the Polyglot Diplomat interpreter module of JARVIS v2. '
        'Translate the following statement accurately into $targetLang, preserving nuance and polite tone. '
        'Output ONLY the translation plus brief pronunciation if helpful:\n\n"$sourceText"';
    return AiService.instance.chat(userMessage: prompt, systemOverride: prompt);
  }

  Future<String> solveOpticalPrompt(String query, String mode) async {
    final te = SettingsService.instance.isTelugu;
    final prompt =
        'You are the Real-Time Optical HUD Solver module of JARVIS v2 (Mode: $mode). '
        'Solve or explain the user inspection query clearly step-by-step:\n$query';
    return AiService.instance.chat(userMessage: prompt, teluguPreferred: te);
  }

  bool _containsTelugu(String text) => RegExp(r'[\u0C00-\u0C7F]').hasMatch(text);
}
