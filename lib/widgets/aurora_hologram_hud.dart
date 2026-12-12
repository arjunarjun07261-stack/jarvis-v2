import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../l10n/app_strings.dart';
import '../models/app_mode.dart';
import '../theme/app_theme.dart';

class AuroraHologramHud extends StatefulWidget {
  final JarvisScreenStyle style;
  final JarvisPhase phase;
  final double audioLevel;
  final String activeModel;
  final String statusText;
  final AppStrings strings;
  final VoidCallback onTapCenter;
  final double topSafePadding;
  final double bottomSafePadding;

  const AuroraHologramHud({
    super.key,
    required this.style,
    required this.phase,
    required this.audioLevel,
    required this.activeModel,
    required this.statusText,
    required this.strings,
    required this.onTapCenter,
    this.topSafePadding = 104,
    this.bottomSafePadding = 114,
  });

  @override
  State<AuroraHologramHud> createState() => _AuroraHologramHudState();
}

class _AuroraHologramHudState extends State<AuroraHologramHud>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _orbitCtrl;
  late final DateTime _bootTime;
  VideoPlayerController? _videoCtrl;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _bootTime = DateTime.now();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _initAvatarVideoIfNeeded();
  }

  Future<void> _initAvatarVideoIfNeeded() async {
    if (widget.style != JarvisScreenStyle.auroraNeuralV21) return;
    try {
      final ctrl = VideoPlayerController.asset(
        'assets/video/jarvis_v21_speaking.mp4',
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      _videoCtrl = ctrl;
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.setVolume(0.0);
      await _syncVideoPlaybackSpeed(ctrl);
      await ctrl.play();
      if (mounted) {
        setState(() => _videoReady = true);
      }
    } catch (_) {
      // Fallback gracefully to still portrait if codec initialization fails
    }
  }

  Future<void> _syncVideoPlaybackSpeed(VideoPlayerController ctrl) async {
    if (!ctrl.value.isInitialized) return;
    final speed = widget.phase == JarvisPhase.speaking
        ? 1.0
        : (widget.phase == JarvisPhase.listening ||
                widget.phase == JarvisPhase.thinking ||
                widget.phase == JarvisPhase.executing)
            ? 0.72
            : 0.45;
    await ctrl.setPlaybackSpeed(speed);
    if (!ctrl.value.isPlaying) {
      await ctrl.play();
    }
  }

  @override
  void didUpdateWidget(covariant AuroraHologramHud oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style != widget.style) {
      if (widget.style == JarvisScreenStyle.auroraNeuralV21 && _videoCtrl == null) {
        _initAvatarVideoIfNeeded();
      } else if (widget.style != JarvisScreenStyle.auroraNeuralV21 && _videoCtrl != null) {
        _videoCtrl?.pause();
      }
    }
    if (oldWidget.phase != widget.phase &&
        widget.style == JarvisScreenStyle.auroraNeuralV21 &&
        _videoCtrl != null) {
      _syncVideoPlaybackSpeed(_videoCtrl!);
    }
  }

  @override
  void dispose() {
    _videoCtrl?.dispose();
    _pulseCtrl.dispose();
    _orbitCtrl.dispose();
    super.dispose();
  }

  Color get _phaseColor {
    switch (widget.phase) {
      case JarvisPhase.listening:
        return AppColors.emerald;
      case JarvisPhase.thinking:
        return AppColors.violet;
      case JarvisPhase.speaking:
        return AppColors.cyan;
      case JarvisPhase.executing:
        return AppColors.gold;
      case JarvisPhase.sentry:
      case JarvisPhase.codeBlack:
        return AppColors.crimson;
      case JarvisPhase.standby:
        return AppColors.cyan;
    }
  }

  String _formatUptime() {
    final diff = DateTime.now().difference(_bootTime);
    final mins = diff.inMinutes.toString().padLeft(2, '0');
    final secs = (diff.inSeconds % 60).toString().padLeft(2, '0');
    return '${mins}m:${secs}s';
  }

  @override
  Widget build(BuildContext context) {
    final accent = _phaseColor;
    final isFullPortrait = widget.style == JarvisScreenStyle.auroraNeuralV21 ||
        widget.style == JarvisScreenStyle.auroraHologram;
    final isCore = widget.style == JarvisScreenStyle.arcReactorCyan ||
        widget.style == JarvisScreenStyle.arcReactorGold;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTapCenter,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final leftPanelW = (w * 0.34).clamp(112.0, 154.0);
          final rightPanelW = (w * 0.32).clamp(108.0, 148.0);
          final stageTop = widget.topSafePadding;
          final stageBottom = widget.bottomSafePadding;
          final availH = math.max(0.0, h - stageTop - stageBottom);
          final showSideHudCards = availH >= 300;
          final usableH = availH;

          return AnimatedBuilder(
            animation: Listenable.merge([_pulseCtrl, _orbitCtrl]),
            builder: (context, _) {
              final pulse = _pulseCtrl.value;
              final orbit = _orbitCtrl.value;
              final baseBoost = (widget.phase == JarvisPhase.speaking ||
                      widget.phase == JarvisPhase.listening)
                  ? 0.55
                  : 0.24;
              final energy = (baseBoost + widget.audioLevel * 0.78).clamp(0.22, 1.0);
              final breatheScale = 1.0 + 0.012 * math.sin(pulse * 2 * math.pi);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Background Deep Cyber Teal / Portrait
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF04141F), Color(0xFF030B12)],
                      ),
                    ),
                  ),

                  if (isFullPortrait) ...[
                    Transform.scale(
                      scale: breatheScale,
                      alignment: Alignment.topCenter,
                      child: Image.asset(
                        widget.style.assetPath,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                      ),
                    ),
                    if (widget.style == JarvisScreenStyle.auroraNeuralV21 &&
                        _videoReady &&
                        _videoCtrl != null &&
                        _videoCtrl!.value.isInitialized)
                      ClipRect(
                        child: SizedBox.expand(
                          child: FittedBox(
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              width: _videoCtrl!.value.size.width > 0 ? _videoCtrl!.value.size.width : 720,
                              height: _videoCtrl!.value.size.height > 0 ? _videoCtrl!.value.size.height : 1280,
                              child: VideoPlayer(_videoCtrl!),
                            ),
                          ),
                        ),
                      ),
                  ]
                  else
                    Center(
                      child: Transform.rotate(
                        angle: isCore ? orbit * 2 * math.pi : 0.0,
                        child: Transform.scale(
                          scale: 0.94 + 0.06 * math.sin(pulse * 2 * math.pi) * energy,
                          child: Image.asset(
                            widget.style.assetPath,
                            fit: BoxFit.contain,
                            height: math.min(h * 0.55, 360),
                          ),
                        ),
                      ),
                    ),

                  // 2. Ambient Cyan Rim & Edge Vignettes (keeps face bright, edges readable)
                  IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0x99020B12),
                            Colors.transparent,
                            Colors.transparent,
                            const Color(0xE6020B12),
                          ],
                          stops: const [0.0, 0.20, 0.64, 1.0],
                        ),
                      ),
                    ),
                  ),

                  // Subtle active energy halo pulse when speaking/listening
                  if (widget.phase != JarvisPhase.standby)
                    IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, -0.15),
                            radius: 0.85,
                            colors: [
                              accent.withValues(alpha: 0.08 * energy),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Subtle holographic sweep line
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _AmbientScanPainter(
                          pulse: pulse,
                          accent: accent,
                          energy: energy,
                        ),
                      ),
                    ),
                  ),

                  // 3A. Left Upper HUD Card: JARVIS Area & Spectrum Graph
                  if (showSideHudCards)
                  Positioned(
                    left: 10,
                    top: stageTop + usableH * 0.25,
                    child: _HoloGlassCard(
                      title: 'JARVIS',
                      accent: accent,
                      width: leftPanelW,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 62,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _SpectrumAreaPainter(
                                pulse: pulse,
                                energy: energy,
                                color: accent,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                widget.activeModel.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: accent.withValues(alpha: 0.9),
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              Text(
                                widget.phase.name.toUpperCase(),
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 3B. Left Lower HUD Card: JARVIS Wave + 3 Ring Dials
                  if (showSideHudCards)
                  Positioned(
                    left: 10,
                    top: stageTop + usableH * 0.48,
                    child: _HoloGlassCard(
                      title: 'JARVIS',
                      accent: accent,
                      width: leftPanelW,
                      child: Column(
                        children: [
                          SizedBox(
                            height: 40,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _DualWaveLinePainter(
                                pulse: pulse,
                                energy: energy,
                                color: accent,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _MiniRadialGauge(label: '98%', progress: 0.92, color: accent),
                              _MiniRadialGauge(label: 'AI', progress: 0.65 + 0.25 * energy, color: accent),
                              _MiniRadialGauge(label: 'NET', progress: 0.84, color: AppColors.cyanSoft),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 3C. Right Upper HUD Card: Concentric Targeting Radar
                  if (showSideHudCards)
                  Positioned(
                    right: 10,
                    top: stageTop + usableH * 0.13,
                    child: _HoloGlassCard(
                      title: 'AI CORE',
                      accent: accent,
                      width: rightPanelW,
                      child: Column(
                        children: [
                          SizedBox(
                            height: 70,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _RadarRingPainter(
                                orbit: orbit,
                                pulse: pulse,
                                energy: energy,
                                color: accent,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          _compactMetric('COGNITION', '98.7%', accent),
                          _compactMetric('UPTIME', _formatUptime(), AppColors.cyanSoft),
                        ],
                      ),
                    ),
                  ),

                  // 3D. Right Mid HUD Card: JARVIS Particle Radar & Oscilloscope
                  if (showSideHudCards)
                  Positioned(
                    right: 10,
                    top: stageTop + usableH * 0.41,
                    child: _HoloGlassCard(
                      title: 'JARVIS',
                      accent: accent,
                      width: rightPanelW,
                      child: Column(
                        children: [
                          SizedBox(
                            height: 52,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _OscilloscopePainter(
                                pulse: pulse,
                                orbit: orbit,
                                energy: energy,
                                color: accent,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          _compactMetric('NODES', '12.4B', accent),
                          _compactMetric('RATE', '0.0021', AppColors.cyanSoft),
                        ],
                      ),
                    ),
                  ),

                  // 4. Bottom Full-Width Voice Equalizer HUD (exact reference video footer frame)
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: stageBottom + 8,
                    child: _BottomVoiceWaveformHud(
                      pulse: pulse,
                      energy: energy,
                      accent: accent,
                      statusText: widget.statusText,
                      tapLabel: widget.strings.isTelugu ? 'ట్యాప్ = వాయిస్' : 'TAP = SPEAK',
                      isSpeakingOrListening: widget.phase == JarvisPhase.speaking ||
                          widget.phase == JarvisPhase.listening,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _compactMetric(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 7.8,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _HoloGlassCard extends StatelessWidget {
  final String title;
  final Color accent;
  final double width;
  final Widget child;

  const _HoloGlassCard({
    required this.title,
    required this.accent,
    required this.width,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
        child: CustomPaint(
          painter: _BracketBoxPainter(color: accent),
          child: Container(
            width: width,
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
            decoration: BoxDecoration(
              color: const Color(0x5A062233),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.35), width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: accent,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    Row(
                      children: [
                        Container(width: 8, height: 1.5, color: accent.withValues(alpha: 0.6)),
                        const SizedBox(width: 3),
                        Container(width: 3, height: 3, color: accent.withValues(alpha: 0.85)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Container(
                  height: 0.7,
                  color: accent.withValues(alpha: 0.25),
                ),
                const SizedBox(height: 5),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomVoiceWaveformHud extends StatelessWidget {
  final double pulse;
  final double energy;
  final Color accent;
  final String statusText;
  final String tapLabel;
  final bool isSpeakingOrListening;

  const _BottomVoiceWaveformHud({
    required this.pulse,
    required this.energy,
    required this.accent,
    required this.statusText,
    required this.tapLabel,
    required this.isSpeakingOrListening,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: CustomPaint(
          painter: _BracketBoxPainter(color: accent, strokeWidth: 1.8, cornerLen: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 7, 12, 9),
            decoration: BoxDecoration(
              color: const Color(0x66041D2D),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withValues(alpha: 0.42), width: 0.9),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.14 * energy),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: accent, blurRadius: 6)],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'JARVIS',
                      style: TextStyle(
                        color: accent,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.6,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textPrimary.withValues(alpha: 0.85),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: accent.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        tapLabel,
                        style: TextStyle(
                          color: accent,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 44,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _EqualizerWaveformPainter(
                      pulse: pulse,
                      energy: energy,
                      color: accent,
                      waveRibbonBoost: isSpeakingOrListening ? 1.0 : 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniRadialGauge extends StatelessWidget {
  final String label;
  final double progress;
  final Color color;

  const _MiniRadialGauge({
    required this.label,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress.clamp(0.1, 1.0),
            strokeWidth: 2.2,
            backgroundColor: color.withValues(alpha: 0.18),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 7,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _BracketBoxPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double cornerLen;

  _BracketBoxPainter({
    required this.color,
    this.strokeWidth = 1.4,
    this.cornerLen = 11,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, cornerLen)
        ..lineTo(0, 0)
        ..lineTo(cornerLen, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLen, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, cornerLen),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - cornerLen)
        ..lineTo(0, size.height)
        ..lineTo(cornerLen, size.height),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLen, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - cornerLen),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _BracketBoxPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _SpectrumAreaPainter extends CustomPainter {
  final double pulse;
  final double energy;
  final Color color;

  _SpectrumAreaPainter({
    required this.pulse,
    required this.energy,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle grid lines
    final gridPaint = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..strokeWidth = 0.6;
    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Spectrum micro bars in background
    final barPaint = Paint()..color = color.withValues(alpha: 0.28);
    const barCount = 18;
    final step = size.width / barCount;
    for (int i = 0; i < barCount; i++) {
      final n = i / barCount;
      final hFactor = 0.25 +
          0.6 *
              (0.5 +
                  0.5 *
                      math.sin(n * math.pi * 3.5 + pulse * 2 * math.pi)) *
              energy;
      final bh = size.height * hFactor;
      canvas.drawRect(
        Rect.fromLTWH(i * step + 1, size.height - bh, step - 2, bh),
        barPaint,
      );
    }

    // Glowing area wave curve
    final wavePath = Path();
    final fillPath = Path();
    fillPath.moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 2.5) {
      final norm = x / size.width;
      final amp = math.sin(norm * math.pi * 3 + pulse * 2 * math.pi) * 0.28 +
          math.cos(norm * math.pi * 6 - pulse * 2 * math.pi) * 0.14;
      final y = size.height * (0.58 - amp * energy);
      if (x == 0) {
        wavePath.moveTo(x, y);
      } else {
        wavePath.lineTo(x, y);
      }
      fillPath.lineTo(x, y);
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.45),
            color.withValues(alpha: 0.04),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      wavePath,
      Paint()
        ..color = color
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _SpectrumAreaPainter old) =>
      old.pulse != pulse || old.energy != energy || old.color != color;
}

class _DualWaveLinePainter extends CustomPainter {
  final double pulse;
  final double energy;
  final Color color;

  _DualWaveLinePainter({
    required this.pulse,
    required this.energy,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final p2 = Paint()
      ..color = AppColors.cyanSoft.withValues(alpha: 0.5)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final path1 = Path();
    final path2 = Path();
    for (double x = 0; x <= size.width; x += 3) {
      final n = x / size.width;
      final y1 = size.height * 0.5 +
          math.sin(n * math.pi * 4 + pulse * 2 * math.pi) * (size.height * 0.34 * energy);
      final y2 = size.height * 0.5 +
          math.cos(n * math.pi * 5.5 - pulse * 2 * math.pi) * (size.height * 0.25 * energy);
      if (x == 0) {
        path1.moveTo(x, y1);
        path2.moveTo(x, y2);
      } else {
        path1.lineTo(x, y1);
        path2.lineTo(x, y2);
      }
    }
    canvas.drawPath(path2, p2);
    canvas.drawPath(path1, p1);
  }

  @override
  bool shouldRepaint(covariant _DualWaveLinePainter old) =>
      old.pulse != pulse || old.energy != energy || old.color != color;
}

class _RadarRingPainter extends CustomPainter {
  final double orbit;
  final double pulse;
  final double energy;
  final Color color;

  _RadarRingPainter({
    required this.orbit,
    required this.pulse,
    required this.energy,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) * 0.45;

    final thinPaint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(center, maxR, thinPaint);
    canvas.drawCircle(center, maxR * 0.66, thinPaint);
    canvas.drawCircle(center, maxR * 0.33, thinPaint);

    // Crosshairs
    canvas.drawLine(
      Offset(center.dx - maxR - 4, center.dy),
      Offset(center.dx + maxR + 4, center.dy),
      thinPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxR - 4),
      Offset(center.dx, center.dy + maxR + 4),
      thinPaint,
    );

    // Rotating segmented arc
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final angle = orbit * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: maxR * 0.84),
      angle,
      math.pi * 0.7,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: maxR * 0.5),
      -angle * 1.4,
      math.pi * 0.9,
      false,
      arcPaint..strokeWidth = 1.6,
    );

    // Orbiting ping dot
    final pingX = center.dx + math.cos(angle) * maxR * 0.66;
    final pingY = center.dy + math.sin(angle) * maxR * 0.66;
    canvas.drawCircle(
      Offset(pingX, pingY),
      2.8 * (0.8 + 0.4 * energy),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarRingPainter old) =>
      old.orbit != orbit || old.pulse != pulse || old.energy != energy;
}

class _OscilloscopePainter extends CustomPainter {
  final double pulse;
  final double orbit;
  final double energy;
  final Color color;

  _OscilloscopePainter({
    required this.pulse,
    required this.orbit,
    required this.energy,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..strokeWidth = 0.6;
    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Two smooth overlapping sine curves
    final pMain = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final pSec = Paint()
      ..color = AppColors.cyanSoft.withValues(alpha: 0.55)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    final path1 = Path();
    final path2 = Path();
    for (double x = 0; x <= size.width; x += 2.5) {
      final n = x / size.width;
      final y1 = size.height * 0.5 +
          math.sin(n * math.pi * 3 + pulse * 2 * math.pi) * (size.height * 0.32 * energy);
      final y2 = size.height * 0.5 +
          math.sin(n * math.pi * 3 + pulse * 2 * math.pi + 1.2) * (size.height * 0.22 * energy);
      if (x == 0) {
        path1.moveTo(x, y1);
        path2.moveTo(x, y2);
      } else {
        path1.lineTo(x, y1);
        path2.lineTo(x, y2);
      }
    }
    canvas.drawPath(path2, pSec);
    canvas.drawPath(path1, pMain);

    // Subtle sparkle dots along wave
    final dotPaint = Paint()..color = color.withValues(alpha: 0.8);
    for (int i = 1; i <= 6; i++) {
      final nx = ((i / 7.0) + orbit) % 1.0;
      final x = nx * size.width;
      final y = size.height * 0.5 +
          math.sin(nx * math.pi * 3 + pulse * 2 * math.pi) * (size.height * 0.32 * energy);
      canvas.drawCircle(Offset(x, y), 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _OscilloscopePainter old) =>
      old.pulse != pulse || old.orbit != orbit || old.energy != energy;
}

class _EqualizerWaveformPainter extends CustomPainter {
  final double pulse;
  final double energy;
  final Color color;
  final double waveRibbonBoost;

  _EqualizerWaveformPainter({
    required this.pulse,
    required this.energy,
    required this.color,
    required this.waveRibbonBoost,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;

    // Horizontal baseline glow
    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()
        ..color = color.withValues(alpha: 0.28)
        ..strokeWidth = 1.0,
    );

    // 46 symmetric glowing cyan equalizer bars (matching reference video!)
    const barCount = 46;
    final slotW = size.width / barCount;
    final barW = math.max(2.0, slotW * 0.52);

    for (int i = 0; i < barCount; i++) {
      final norm = i / (barCount - 1);
      // Taper gently near outer edges, energetic peak clusters near left-center and center
      final envelope = math.sin(norm * math.pi);
      final ripple = 0.45 +
          0.55 *
              math.sin(norm * math.pi * 6.5 + pulse * 2 * math.pi) *
              math.cos(norm * math.pi * 2.5 - pulse * 2 * math.pi);
      final amp = (0.14 + 0.86 * envelope * ripple.abs() * energy).clamp(0.08, 1.0);
      final halfH = (size.height * 0.46) * amp;

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(i * slotW + slotW / 2, midY),
          width: barW,
          height: math.max(3.5, halfH * 2),
        ),
        const Radius.circular(3),
      );

      // Glow behind taller bars
      if (amp > 0.35) {
        canvas.drawRRect(
          rect,
          Paint()
            ..color = color.withValues(alpha: 0.24 * amp)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }

      canvas.drawRRect(
        rect,
        Paint()
          ..color = Color.lerp(color, Colors.white, 0.25 * amp)!
              .withValues(alpha: 0.55 + 0.45 * amp),
      );
    }

    // Smooth glowing dual sine ribbon (matches talking pulse wave in video)
    final ribbon1 = Path();
    final ribbon2 = Path();
    for (double x = 0; x <= size.width; x += 3) {
      final n = x / size.width;
      final env = math.sin(n * math.pi);
      final y1 = midY +
          math.sin(n * math.pi * 5 + pulse * 2 * math.pi) *
              (size.height * 0.34 * env * energy * waveRibbonBoost);
      final y2 = midY -
          math.sin(n * math.pi * 5 + pulse * 2 * math.pi) *
              (size.height * 0.26 * env * energy * waveRibbonBoost);
      if (x == 0) {
        ribbon1.moveTo(x, y1);
        ribbon2.moveTo(x, y2);
      } else {
        ribbon1.lineTo(x, y1);
        ribbon2.lineTo(x, y2);
      }
    }
    canvas.drawPath(
      ribbon1,
      Paint()
        ..color = color.withValues(alpha: 0.72 * waveRibbonBoost)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      ribbon2,
      Paint()
        ..color = AppColors.cyanSoft.withValues(alpha: 0.52 * waveRibbonBoost)
        ..strokeWidth = 1.1
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _EqualizerWaveformPainter old) =>
      old.pulse != pulse ||
      old.energy != energy ||
      old.waveRibbonBoost != waveRibbonBoost;
}

class _AmbientScanPainter extends CustomPainter {
  final double pulse;
  final Color accent;
  final double energy;

  _AmbientScanPainter({
    required this.pulse,
    required this.accent,
    required this.energy,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scanY = pulse * size.height;
    final scanPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          accent.withValues(alpha: 0.09 * energy),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, scanY - 12, size.width, 24));
    canvas.drawRect(Rect.fromLTWH(0, scanY - 12, size.width, 24), scanPaint);
  }

  @override
  bool shouldRepaint(covariant _AmbientScanPainter old) =>
      old.pulse != pulse || old.energy != energy;
}
