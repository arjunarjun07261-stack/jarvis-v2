import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:uuid/uuid.dart';
import '../models/app_mode.dart';
import '../models/chat_message.dart';
import 'ai_service.dart';
import 'edge_tts_service.dart';
import 'jarvis_tools_service.dart';
import 'native_bridge_service.dart';
import 'security_service.dart';
import 'settings_service.dart';
import 'task_executor.dart';
import 'voice_service.dart';

class JarvisService {
  static final JarvisService instance = JarvisService._();
  JarvisService._();

  final Uuid _uuid = const Uuid();
  final ValueNotifier<JarvisPhase> phase = ValueNotifier<JarvisPhase>(JarvisPhase.standby);
  final ValueNotifier<List<ChatMessage>> messages = ValueNotifier<List<ChatMessage>>([]);
  final ValueNotifier<String?> navigationEvent = ValueNotifier<String?>(null);

  StreamSubscription<Map<String, dynamic>>? _gestureSub;
  StreamSubscription<dynamic>? _overlaySub;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await EdgeTtsService.instance.init();
    SecurityService.instance.init();

    VoiceService.instance.init(onCommand: (transcript) {
      handleUserInput(transcript, fromVoice: true);
    });

    VoiceService.instance.isListening.addListener(() {
      if (VoiceService.instance.isListening.value) {
        phase.value = JarvisPhase.listening;
      } else if (phase.value == JarvisPhase.listening) {
        phase.value = SecurityService.instance.sentryArmed.value
            ? JarvisPhase.sentry
            : JarvisPhase.standby;
      }
    });

    EdgeTtsService.instance.isSpeaking.addListener(() {
      if (EdgeTtsService.instance.isSpeaking.value) {
        phase.value = JarvisPhase.speaking;
      } else if (phase.value == JarvisPhase.speaking) {
        phase.value = SecurityService.instance.sentryArmed.value
            ? JarvisPhase.sentry
            : JarvisPhase.standby;
        if (SettingsService.instance.alwaysOnWake) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (SettingsService.instance.alwaysOnWake &&
                !VoiceService.instance.isListening.value) {
              VoiceService.instance.startListening();
            }
          });
        }
      }
    });

    _gestureSub = NativeBridgeService.instance.gestureStream.listen((event) {
      if (event['type'] == 'air_gesture_wave') {
        final te = SettingsService.instance.isTelugu;
        addAssistantMessage(
          te ? 'ఎయిర్ గెస్చర్ గుర్తించబడింది: వాయిస్ యాక్టివేట్ అవుతోంది.' : 'Air gesture wave detected: activating voice link.',
          badge: 'AIR GESTURE',
        );
        VoiceService.instance.startListening();
      }
    });

    _overlaySub = FlutterOverlayWindow.overlayListener.listen((data) {
      if (data is String && data.isNotEmpty) {
        if (data == 'READ_SCREEN') {
          handleUserInput('read screen', fromVoice: true);
        } else if (data == 'VOICE_TRIG') {
          VoiceService.instance.startListening();
        } else {
          handleUserInput(data, fromVoice: false);
        }
      }
    });

    final te = SettingsService.instance.isTelugu;
    addAssistantMessage(
      te
          ? 'నమస్కారం! **JARVIS v2 (Aurora Neural Core)** సిద్ధంగా ఉంది. తెలుగు లేదా ఇంగ్లీష్‌లో మాట్లాడండి లేదా కమాండ్ ఇవ్వండి.'
          : 'Online and ready. **JARVIS v2 (Aurora Neural Core)** standing by for voice, Telugu/English queries, or device automation.',
      badge: 'ONLINE',
    );
  }

  void addUserMessage(String text) {
    messages.value = [
      ...messages.value,
      ChatMessage(
        id: _uuid.v4(),
        role: MessageRole.user,
        text: text,
        timestamp: DateTime.now(),
      ),
    ];
  }

  void addAssistantMessage(String text, {String? badge, bool isError = false}) {
    messages.value = [
      ...messages.value,
      ChatMessage(
        id: _uuid.v4(),
        role: MessageRole.assistant,
        text: text,
        timestamp: DateTime.now(),
        badge: badge,
        isError: isError,
      ),
    ];
  }

  Future<void> handleUserInput(String rawInput, {bool fromVoice = false}) async {
    var query = rawInput.trim();
    if (query.isEmpty) return;

    if (fromVoice && SettingsService.instance.alwaysOnWake) {
      final extracted = VoiceService.instance.extractWakeCommand(query);
      if (extracted != null) {
        if (extracted.isEmpty) {
          final te = SettingsService.instance.isTelugu;
          await EdgeTtsService.instance.speak(te ? 'చెప్పండి, వింటున్నాను.' : 'Listening, sir.');
          return;
        }
        query = extracted;
      }
    }

    addUserMessage(query);
    phase.value = JarvisPhase.thinking;

    // 1. Check direct hardware/tool intents first
    final toolRes = await JarvisToolsService.instance.tryHandleIntent(query);
    if (toolRes.handled) {
      addAssistantMessage(toolRes.reply, badge: toolRes.badge);
      if (toolRes.navigateTo != null) {
        navigationEvent.value = toolRes.navigateTo;
      }
      if (fromVoice || SettingsService.instance.autoSpeak) {
        await EdgeTtsService.instance.speak(toolRes.reply);
      } else {
        phase.value = JarvisPhase.standby;
      }
      return;
    }

    // 2. If in Agent mode & looks like a device action, run TaskExecutor
    if (SettingsService.instance.appMode == AppMode.agent) {
      phase.value = JarvisPhase.executing;
      final summary = await TaskExecutor.instance.executeAutonomousGoal(query);
      addAssistantMessage(summary, badge: 'AGENT');
      if (fromVoice || SettingsService.instance.autoSpeak) {
        await EdgeTtsService.instance.speak(summary);
      } else {
        phase.value = JarvisPhase.standby;
      }
      return;
    }

    // 3. Otherwise stream AI response
    final msgId = _uuid.v4();
    final te = SettingsService.instance.isTelugu || RegExp(r'[\u0C00-\u0C7F]').hasMatch(query);
    messages.value = [
      ...messages.value,
      ChatMessage(
        id: msgId,
        role: MessageRole.assistant,
        text: '...',
        timestamp: DateTime.now(),
        badge: SettingsService.instance.model,
        isStreaming: true,
      ),
    ];

    final history = messages.value
        .where((m) => m.id != msgId && !m.isError)
        .take(10)
        .map((m) => {
              'role': m.role == MessageRole.user ? 'user' : 'assistant',
              'content': m.text,
            })
        .toList();

    final buffer = StringBuffer();
    await for (final token in AiService.instance.streamChat(
      userMessage: query,
      history: history,
      teluguPreferred: te,
    )) {
      buffer.write(token);
      final current = buffer.toString();
      messages.value = messages.value
          .map((m) => m.id == msgId ? m.copyWith(text: current) : m)
          .toList();
    }

    final finalReply = buffer.toString().trim();
    messages.value = messages.value
        .map((m) => m.id == msgId ? m.copyWith(text: finalReply, isStreaming: false) : m)
        .toList();

    if (fromVoice || SettingsService.instance.autoSpeak) {
      await EdgeTtsService.instance.speak(finalReply);
    } else {
      phase.value = JarvisPhase.standby;
    }
  }

  Future<void> toggleFloatingCopilot() async {
    final granted = await FlutterOverlayWindow.isPermissionGranted();
    if (!granted) {
      await FlutterOverlayWindow.requestPermission();
      return;
    }
    final active = await FlutterOverlayWindow.isActive();
    if (active) {
      await FlutterOverlayWindow.closeOverlay();
    } else {
      await FlutterOverlayWindow.showOverlay(
        enableDrag: true,
        overlayTitle: 'JARVIS v2 Copilot',
        overlayContent: 'Aurora Neural Bubble Active',
        flag: OverlayFlag.defaultFlag,
        visibility: NotificationVisibility.visibilityPublic,
        positionGravity: PositionGravity.auto,
        width: 190,
        height: 190,
      );
    }
  }

  void clearHistory() {
    messages.value = [];
  }

  void dispose() {
    _gestureSub?.cancel();
    _overlaySub?.cancel();
  }
}
