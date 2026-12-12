import 'dart:ui';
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

  bool _showQuickDrawer = false;
  bool _showLiveReplyCard = false;
  int _lastSeenMsgCount = 0;

  @override
  void initState() {
    super.initState();
    _jarvis.init();
    _jarvis.navigationEvent.addListener(_onNavEvent);
    _jarvis.messages.addListener(_onMessagesChanged);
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

  void _onMessagesChanged() {
    final msgs = _jarvis.messages.value;
    if (msgs.length > _lastSeenMsgCount && _lastSeenMsgCount > 0) {
      if (mounted) {
        setState(() => _showLiveReplyCard = true);
      }
    }
    _lastSeenMsgCount = msgs.length;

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
    _jarvis.messages.removeListener(_onMessagesChanged);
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

  void _openTranscriptSheet(AppStrings s) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.35,
        maxChildSize: 0.92,
        builder: (ctx, sheetCtrl) => ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xE604111B),
                border: Border(top: BorderSide(color: AppColors.cyan.withValues(alpha: 0.5))),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.cyan.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.forum_rounded, color: AppColors.cyan, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          s.t('JARVIS Neural Transcript', 'జార్విస్ సంభాషణ'),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0x3300F0FF)),
                  Expanded(
                    child: ValueListenableBuilder<List<ChatMessage>>(
                      valueListenable: _jarvis.messages,
                      builder: (_, msgs, __) => ListView.builder(
                        controller: sheetCtrl,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: msgs.length,
                        itemBuilder: (_, idx) => ChatBubble(message: msgs[idx]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppStrings s) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset('assets/icon/genie_logo.png', width: 32, height: 32),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.appTitle,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  s.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.cyan,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () async {
              final next = _settings.isTelugu ? 'en' : 'te';
              await _settings.setUiLanguage(next);
              await _settings.setSpeechLocale(next == 'te' ? 'te-IN' : 'en-US');
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0x66062233),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderCyan),
              ),
              child: Text(
                _settings.isTelugu ? 'EN' : 'తెలుగు',
                style: const TextStyle(
                  color: AppColors.cyan,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.record_voice_over_rounded, color: AppColors.cyanSoft, size: 21),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const JarvisSettingsScreen()),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.tune_rounded, color: AppColors.textPrimary, size: 21),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsBar(AppStrings s) {
    return SizedBox(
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
              onTap: () => _jarvis.handleUserInput(armed ? 'stop sentry' : 'sentry'),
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
    );
  }

  Widget _buildBottomCommandBar(AppStrings s, AppMode mode, {bool compactJarvis = false}) {
    return Padding(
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
                  width: 44,
                  height: 44,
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
                    size: 22,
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
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: mode == AppMode.agent
                    ? s.askHintAgent
                    : (mode == AppMode.jarvis ? s.askHintJarvis : s.askHintChat),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                isDense: true,
              ),
            ),
          ),
          if (compactJarvis) ...[
            const SizedBox(width: 4),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: s.t('Quick Tools', 'టూల్స్'),
              onPressed: () => setState(() => _showQuickDrawer = !_showQuickDrawer),
              icon: Icon(
                _showQuickDrawer ? Icons.keyboard_arrow_down_rounded : Icons.apps_rounded,
                color: _showQuickDrawer ? AppColors.cyan : AppColors.textSecondary,
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: s.t('Transcript', 'చాట్ హిస్టరీ'),
              onPressed: () => _openTranscriptSheet(s),
              icon: const Icon(Icons.forum_outlined, color: AppColors.cyanSoft, size: 20),
            ),
          ],
          ValueListenableBuilder<bool>(
            valueListenable: EdgeTtsService.instance.isSpeaking,
            builder: (_, speaking, __) {
              return IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: speaking ? () => EdgeTtsService.instance.stop() : _submitText,
                icon: Icon(
                  speaking ? Icons.stop_circle_rounded : Icons.send_rounded,
                  color: speaking ? AppColors.crimson : AppColors.cyan,
                  size: 25,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settings,
      builder: (context, _) {
        final s = AppStrings(isTelugu: _settings.isTelugu);
        final mode = _settings.appMode;

        // JARVIS Mode: Full-screen Reference-Video Live Holographic Interface
        if (mode == AppMode.jarvis) {
          final mq = MediaQuery.of(context);
          final topInset = mq.padding.top;
          final effectiveBottom = mq.viewInsets.bottom > 0 ? 4.0 : mq.padding.bottom;
          final commandDockHeight = (_showQuickDrawer ? 104.0 : 62.0) + effectiveBottom;

          return Scaffold(
            resizeToAvoidBottomInset: true,
            body: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Full-Screen Live Portrait + Floating Cyan Glass HUD Panels + Voice Waveform
                Positioned.fill(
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
                            topSafePadding: topInset + 96,
                            bottomSafePadding: commandDockHeight,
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

                // 2. Top Translucent Header & Mode Switcher
                Positioned(
                  top: topInset,
                  left: 0,
                  right: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildHeader(s),
                      LiquidGlassModeSwitcher(
                        current: mode,
                        strings: s,
                        onChanged: (m) => _settings.setAppMode(m),
                      ),
                    ],
                  ),
                ),

                // 3. Collapsible Latest Reply Card (hovers neatly above the waveform when active)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: commandDockHeight + 88,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ValueListenableBuilder<String>(
                        valueListenable: VoiceService.instance.partialTranscript,
                        builder: (_, partial, __) {
                          if (partial.isEmpty) return const SizedBox.shrink();
                          return Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xCC041B29),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.emerald.withValues(alpha: 0.7)),
                            ),
                            child: Text(
                              '🎙️ $partial',
                              style: const TextStyle(color: AppColors.emerald, fontSize: 12.5),
                            ),
                          );
                        },
                      ),
                      if (_showLiveReplyCard)
                        ValueListenableBuilder<List<ChatMessage>>(
                          valueListenable: _jarvis.messages,
                          builder: (_, msgs, __) {
                            if (msgs.isEmpty) return const SizedBox.shrink();
                            final latest = msgs.last;
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xBA041826),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.cyan.withValues(alpha: 0.5)),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => _openTranscriptSheet(s),
                                          child: Text(
                                            latest.text,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 12.5,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(Icons.close_rounded,
                                            size: 16, color: AppColors.textSecondary),
                                        onPressed: () =>
                                            setState(() => _showLiveReplyCard = false),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),

                // 4. Bottom Translucent Dock
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: effectiveBottom,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_showQuickDrawer) ...[
                        _buildQuickActionsBar(s),
                        const SizedBox(height: 4),
                      ],
                      _buildBottomCommandBar(s, mode, compactJarvis: true),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        // CHAT & AGENT MODES: Full Transcript + Subtle Hologram Backdrop
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF04141F), Color(0xFF030B12), Color(0xFF061B29)],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: 0.14,
                  child: Image.asset(
                    _settings.jarvisScreenStyle.assetPath,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      _buildHeader(s),
                      LiquidGlassModeSwitcher(
                        current: mode,
                        strings: s,
                        onChanged: (m) => _settings.setAppMode(m),
                      ),
                      const SizedBox(height: 8),
                      _buildQuickActionsBar(s),
                      const SizedBox(height: 6),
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
                      _buildBottomCommandBar(s, mode),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
