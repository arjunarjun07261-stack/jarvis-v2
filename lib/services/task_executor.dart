import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/skill.dart';
import 'ai_service.dart';
import 'hermes_evolution_service.dart';
import 'native_bridge_service.dart';
import 'settings_service.dart';

class TaskExecutor {
  static final TaskExecutor instance = TaskExecutor._();
  TaskExecutor._();

  final ValueNotifier<bool> isRunning = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isRecordingMacro = ValueNotifier<bool>(false);
  final ValueNotifier<List<TaskStep>> steps = ValueNotifier<List<TaskStep>>([]);

  bool _cancelRequested = false;

  void cancel() {
    _cancelRequested = true;
  }

  Future<String> executeAutonomousGoal(String goal) async {
    final te = SettingsService.instance.isTelugu;
    final enabled = await NativeBridgeService.instance.isAccessibilityEnabled();
    if (!enabled) {
      return te
          ? 'ఆటోమేషన్ కోసం Accessibility Service ("JARVIS v2 Screen Control") ను ఆన్ చేయండి.'
          : 'Accessibility service is OFF. Enable "JARVIS v2 Screen Control" in Permissions first.';
    }

    isRunning.value = true;
    _cancelRequested = false;
    steps.value = [];

    try {
      for (int stepIdx = 1; stepIdx <= 8; stepIdx++) {
        if (_cancelRequested) {
          return te ? 'టాస్క్ రద్దు చేయబడింది.' : 'Task cancelled.';
        }

        final nodes = await NativeBridgeService.instance.dumpScreen();
        final screenDump = nodes.take(55).map((n) => n.toCompactString()).join('\n');

        final plannerPrompt = '''You are JARVIS v2 Autonomous Android UI Agent.
Goal: "$goal"
Current Android UI Nodes:
$screenDump

Choose ONE next action as strict JSON:
{"action":"tap","x":500,"y":800,"reason":"Tap Search"}
or {"action":"input","text":"query","reason":"Type query"}
or {"action":"swipe","x1":540,"y1":1500,"x2":540,"y2":500,"reason":"Scroll down"}
or {"action":"back","reason":"Navigate back"}
or {"action":"home","reason":"Go home"}
or {"action":"done","summary":"Completed goal"}

Respond with ONLY valid JSON.''';

        final raw = await AiService.instance.chat(
          userMessage: 'Execute step $stepIdx for: $goal',
          systemOverride: plannerPrompt,
        );

        final parsed = _parseActionJson(raw);
        if (parsed == null) {
          _appendStep(stepIdx, 'parse', 'AI returned non-JSON plan', false);
          return raw;
        }

        final action = (parsed['action'] ?? 'done').toString();
        final reason = (parsed['reason'] ?? parsed['summary'] ?? action).toString();

        if (action == 'done') {
          _appendStep(stepIdx, 'done', reason, true);
          return reason;
        }

        bool ok = false;
        if (action == 'tap') {
          final x = (parsed['x'] as num?)?.toInt() ?? 540;
          final y = (parsed['y'] as num?)?.toInt() ?? 960;
          ok = await NativeBridgeService.instance.tap(x, y);
        } else if (action == 'input') {
          ok = await NativeBridgeService.instance
              .inputText((parsed['text'] ?? '').toString());
        } else if (action == 'swipe') {
          ok = await NativeBridgeService.instance.swipe(
            (parsed['x1'] as num?)?.toInt() ?? 540,
            (parsed['y1'] as num?)?.toInt() ?? 1500,
            (parsed['x2'] as num?)?.toInt() ?? 540,
            (parsed['y2'] as num?)?.toInt() ?? 500,
          );
        } else if (action == 'back' || action == 'home') {
          ok = await NativeBridgeService.instance.performGlobalAction(action);
        }

        _appendStep(stepIdx, action, reason, ok);
        await Future.delayed(const Duration(milliseconds: 900));
      }

      return te
          ? 'గరిష్ట అడుగులు పూర్తయ్యాయి.'
          : 'Autonomous execution reached step limit.';
    } finally {
      isRunning.value = false;
    }
  }

  void _appendStep(int num, String action, String detail, bool ok) {
    steps.value = [
      ...steps.value,
      TaskStep(stepNumber: num, action: action, detail: detail, success: ok),
    ];
  }

  Map<String, dynamic>? _parseActionJson(String raw) {
    try {
      final start = raw.indexOf('{');
      final end = raw.lastIndexOf('}');
      if (start == -1 || end <= start) return null;
      return jsonDecode(raw.substring(start, end + 1)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<bool> startMacroRecording() async {
    final ok = await NativeBridgeService.instance.startMacroRecording();
    isRecordingMacro.value = ok;
    return ok;
  }

  Future<MacroSkill?> stopAndSaveMacro(String goal) async {
    isRecordingMacro.value = false;
    final recorded = await NativeBridgeService.instance.stopMacroRecording();
    if (recorded.isEmpty) return null;
    final macro = MacroSkill(
      id: const Uuid().v4(),
      goal: goal,
      steps: recorded,
      createdAt: DateTime.now(),
    );
    final existing = SettingsService.instance.getMacros();
    await SettingsService.instance.saveMacros([macro, ...existing]);
    await HermesEvolutionService.instance.evolveFromSkill('Macro learned: $goal');
    return macro;
  }

  Future<void> replayMacro(MacroSkill macro) async {
    isRunning.value = true;
    try {
      for (final step in macro.steps) {
        if (step.action == 'tap' && step.x != null && step.y != null) {
          await NativeBridgeService.instance.tap(step.x!, step.y!);
        } else if (step.action == 'input' && step.text != null) {
          await NativeBridgeService.instance.inputText(step.text!);
        }
        await Future.delayed(Duration(milliseconds: step.delayMs.clamp(250, 2500)));
      }
    } finally {
      isRunning.value = false;
    }
  }
}
