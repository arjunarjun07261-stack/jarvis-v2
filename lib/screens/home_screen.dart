import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/app_mode.dart';
import '../models/chat_message.dart';
import '../services/edge_tts_service.dart';
import '../services/jarvis_service.dart';
import '../services/security_service.dart';
import '../services/settings_service.dart';
import '../services/task_executor.dart';
import '../services/voice_service.dart';
import '../theme/app_theme.dart';
import '../widgets/aurora_hologram_hud.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/liquid_glass_mode_switcher.dart';
import '../widgets/tactical_dialogs.dart';
import 'code_black_screen.dart';
import 'jarvis_settings_screen.dart';
import 'permissions_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _settings = SettingsService.instance;
  final _jarvis = JarvisService.instance;
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _jarvis.init();
    _jarvis.navigationEvent.addListener(_onNavEvent);
    _jarvis.messages.addListener(_scrollToBottom);
  }

  void _onNavEvent() {
    final target = _jarvis.navigationEvent.value;
    if (target == 'code_black' && mounted) {
      _jarvis.navigationEvent.value = null;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const CodeBlackScreen()),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _jarvis.navigationEvent.removeListener(_onNavEvent);
    _jarvis.messages.removeListener(_scrollToBottom);
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _phaseLabel(JarvisPhase phase, AppStrings s) {
    switch (phase) {
      case JarvisPhase.listening:
        return s.listeningStatus;
      case JarvisPhase.thinking:
        return s.thinkingStatus;
      case JarvisPhase.speaking:
        return s.speakingStatus;
      case JarvisPhase.executing:
        return s.executingStatus;
      case JarvisPhase.sentry:
        return s.sentryStatus;
      case JarvisPhase.codeBlack:
        return 'CODE BLACK // LOCKED';
      case JarvisPhase.standby:
        return s.standbyStatus;
    }
  }

  void _submitText() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    _jarvis.handleUserInput(text);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) {
        final s = AppStrings(isTelugu: _settings.isTelugu);
        final mode = _settings.appMode;

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF070E20), Color(0xFF050914), Color(0xFF0A0820)],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Top Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset('assets/icon/genie_logo.png',
                              width: 34, height: 34),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.appTitle,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              Text(
                                s.subtitle,
                                style: const TextStyle(
                                  color: AppColors.cyan,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Language quick toggle
                        TextButton(
                          onPressed: () async {
                            final next = _settings.isTelugu ? 'en' : 'te';
                            await _settings.setUiLanguage(next);
                            await _settings.setSpeechLocale(next == 'te' ? 'te-IN' : 'en-US');
                          },
                          child: Text(
                            _settings.isTelugu ? 'EN' : 'తెలుగు',
                            style: const TextStyle(
                              color: AppColors.cyan,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.record_voice_over_rounded,
                              color: AppColors.cyanSoft),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const JarvisSettingsScreen()),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.tune_rounded, color: AppColors.textPrimary),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SettingsScreen()),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Liquid Glass Mode Switcher
                  LiquidGlassModeSwitcher(
                    current: mode,
                    strings: s,
                    onChanged: (m) => _settings.setAppMode(m),
                  ),
                  const SizedBox(height: 6),

                  // JARVIS Hologram HUD Stage (in JARVIS mode)
                  if (mode == AppMode.jarvis)
                    SizedBox(
                      height: 252,
                      child: ValueListenableBuilder<JarvisPhase>(
                        valueListenable: _jarvis.phase,
                        builder: (context, phase, _) {
                          return ValueListenableBuilder<double>(
                            valueListenable: VoiceService.instance.audioLevel,
                            builder: (context, level, _) {
                              return AuroraHologramHud(
                                style: _settings.jarvisScreenStyle,
                                phase: phase,
                                audioLevel: level,
                                activeModel: _settings.model,
                                statusText: _phaseLabel(phase, s),
                                strings: s,
                                onTapCenter: () {
                                  if (VoiceService.instance.isListening.value) {
                                    VoiceService.instance.stopListening();
                                  } else {
                                    VoiceService.instance.startListening();
                                  }
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),

                  // Tactical Quick Actions Bar
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        StatusChip(
                          label: s.quickBriefing,
                          icon: Icons.newspaper_rounded,
                          color: AppColors.cyan,
                          onTap: () => _jarvis.handleUserInput('briefing'),
                        ),
                        const SizedBox(width: 8),
                        ValueListenableBuilder<bool>(
                          valueListenable: SecurityService.instance.sentryArmed,
                          builder: (_, armed, __) => StatusChip(
                            label: armed ? 'SENTRY ON' : s.quickSentry,
                            icon: Icons.shield_rounded,
                            color: armed ? AppColors.crimson : AppColors.emerald,
                            onTap: () => _jarvis.handleUserInput(
                                armed ? 'stop sentry' : 'sentry'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.quickCodeBlack,
                          icon: Icons.lock_outline_rounded,
                          color: AppColors.crimson,
                          onTap: () => _jarvis.handleUserInput('code black'),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.quickReactor,
                          icon: Icons.bolt_rounded,
                          color: AppColors.gold,
                          onTap: () => TacticalDialogs.showArcReactorTelemetry(context, s),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.quickPolyglot,
                          icon: Icons.translate_rounded,
                          color: AppColors.cyanSoft,
                          onTap: () => TacticalDialogs.showPolyglotDiplomat(context, s),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.quickOptical,
                          icon: Icons.center_focus_strong_rounded,
                          color: AppColors.violet,
                          onTap: () => TacticalDialogs.showOpticalSolver(context, s),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.quickRadar,
                          icon: Icons.radar_rounded,
                          color: AppColors.cyan,
                          onTap: () => TacticalDialogs.showAirspaceRadar(context, s),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.quickNetwork,
                          icon: Icons.wifi_tethering_rounded,
                          color: AppColors.emerald,
                          onTap: () => TacticalDialogs.showNetworkAudit(context, s),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.quickHermes,
                          icon: Icons.psychology_rounded,
                          color: AppColors.violet,
                          onTap: () => TacticalDialogs.showHermesEditor(context, s),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.quickMacros,
                          icon: Icons.playlist_play_rounded,
                          color: AppColors.gold,
                          onTap: () => TacticalDialogs.showMacroManager(context, s),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.quickCopilot,
                          icon: Icons.bubble_chart_rounded,
                          color: AppColors.cyan,
                          onTap: () => _jarvis.toggleFloatingCopilot(),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          label: s.t('Perms', 'పర్మిషన్లు'),
                          icon: Icons.admin_panel_settings_rounded,
                          color: AppColors.textSecondary,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const PermissionsScreen()),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Agent Live Steps Banner
                  if (mode == AppMode.agent)
                    ValueListenableBuilder<bool>(
                      valueListenable: TaskExecutor.instance.isRunning,
                      builder: (_, running, __) {
                        if (!running) return const SizedBox.shrink();
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.gold),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  s.executingStatus,
                                  style: const TextStyle(color: AppColors.gold, fontSize: 12),
                                ),
                              ),
                              TextButton(
                                onPressed: () => TaskExecutor.instance.cancel(),
                                child: Text(s.cancel,
                                    style: const TextStyle(color: AppColors.crimson)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),

                  // Chat / Transcript List
                  Expanded(
                    child: ValueListenableBuilder<List<ChatMessage>>(
                      valueListenable: _jarvis.messages,
                      builder: (context, msgs, _) {
                        return ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.only(top: 4, bottom: 8),
                          itemCount: msgs.length,
                          itemBuilder: (_, idx) => ChatBubble(message: msgs[idx]),
                        );
                      },
                    ),
                  ),

                  // Live Partial Transcript
                  ValueListenableBuilder<String>(
                    valueListenable: VoiceService.instance.partialTranscript,
                    builder: (_, partial, __) {
                      if (partial.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: Text(
                          '🎙️ $partial',
                          style: const TextStyle(color: AppColors.emerald, fontSize: 12.5),
                        ),
                      );
                    },
                  ),

                  // Bottom Input & Voice Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: Row(
                      children: [
                        ValueListenableBuilder<bool>(
                          valueListenable: VoiceService.instance.isListening,
                          builder: (_, listening, __) {
                            return GestureDetector(
                              onTap: () {
                                if (listening) {
                                  VoiceService.instance.stopListening();
                                } else {
                                  VoiceService.instance.startListening();
                                }
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: listening
                                        ? [AppColors.emerald, AppColors.cyan]
                                        : [AppColors.cyan, AppColors.violet],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (listening ? AppColors.emerald : AppColors.cyan)
                                          .withValues(alpha: 0.45),
                                      blurRadius: listening ? 16 : 8,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  listening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                                  color: AppColors.bgDeep,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _inputCtrl,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submitText(),
                            decoration: InputDecoration(
                              hintText: mode == AppMode.agent
                                  ? s.askHintAgent
                                  : (mode == AppMode.jarvis ? s.askHintJarvis : s.askHintChat),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ValueListenableBuilder<bool>(
                          valueListenable: EdgeTtsService.instance.isSpeaking,
                          builder: (_, speaking, __) {
                            return IconButton(
                              onPressed: speaking
                                  ? () => EdgeTtsService.instance.stop()
                                  : _submitText,
                              icon: Icon(
                                speaking ? Icons.stop_circle_rounded : Icons.send_rounded,
                                color: speaking ? AppColors.crimson : AppColors.cyan,
                                size: 28,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
