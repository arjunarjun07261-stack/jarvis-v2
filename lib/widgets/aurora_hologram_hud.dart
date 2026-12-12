import 'dart:math' as math;
import 'package:flutter/material.dart';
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

  const AuroraHologramHud({
    super.key,
    required this.style,
    required this.phase,
    required this.audioLevel,
    required this.activeModel,
    required this.statusText,
    required this.strings,
    required this.onTapCenter,
  });

  @override
  State<AuroraHologramHud> createState() => _AuroraHologramHudState();
}

class _AuroraHologramHudState extends State<AuroraHologramHud>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _orbitCtrl;
  late final DateTime _bootTime;

  @override
  void initState() {
    super.initState();
    _bootTime = DateTime.now();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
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
    return '00h ${mins}m ${secs}s';
  }

  @override
  Widget build(BuildContext context) {
    final accent = _phaseColor;
    final isAurora = widget.style == JarvisScreenStyle.auroraHologram;
    final isCore = widget.style == JarvisScreenStyle.arcReactorCyan ||
        widget.style == JarvisScreenStyle.arcReactorGold;

    return GestureDetector(
      onTap: widget.onTapCenter,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseCtrl, _orbitCtrl]),
        builder: (context, _) {
          final pulse = _pulseCtrl.value;
          final orbit = _orbitCtrl.value;
          final energy = (0.25 + widget.audioLevel * 0.75).clamp(0.2, 1.0);

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.2),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0A1428), Color(0xFF050914)],
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.16 * energy),
                  blurRadius: 28,
                  spreadRadius: 1,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Background Visual Asset
                if (isAurora)
                  Opacity(
                    opacity: 0.88,
                    child: Image.asset(
                      widget.style.assetPath,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  )
                else
                  Center(
                    child: Transform.rotate(
                      angle: isCore ? orbit * 2 * math.pi : 0.0,
                      child: Transform.scale(
                        scale: 0.92 + 0.06 * math.sin(pulse * 2 * math.pi) * energy,
                        child: Image.asset(
                          widget.style.assetPath,
                          fit: BoxFit.contain,
                          height: 250,
                        ),
                      ),
                    ),
                  ),

                // Subtle Dark Gradient Overlay for readability
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.bgDeep.withValues(alpha: isAurora ? 0.25 : 0.05),
                        Colors.transparent,
                        AppColors.bgDeep.withValues(alpha: 0.88),
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),

                // Holographic Emitter & Orbital Rings Painter
                Positioned.fill(
                  child: CustomPaint(
                    painter: _HologramStagePainter(
                      pulse: pulse,
                      orbit: orbit,
                      energy: energy,
                      accent: accent,
                      isAurora: isAurora,
                    ),
                  ),
                ),

                // Top Left: NEURAL INTERFACE Panel
                Positioned(
                  top: 10,
                  left: 10,
                  child: _HudTelemetryPanel(
                    title: widget.strings.neuralInterface,
                    accent: accent,
                    width: 138,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MODEL: ${widget.activeModel.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: accent, blurRadius: 6)],
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              widget.phase.name.toUpperCase(),
                              style: TextStyle(
                                color: accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.strings.dataStream,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 8,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 3),
                        SizedBox(
                          height: 26,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _DataStreamWavePainter(
                              phaseValue: pulse,
                              energy: energy,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Top Right: AI CORE SYSTEMS Panel
                Positioned(
                  top: 10,
                  right: 10,
                  child: _HudTelemetryPanel(
                    title: widget.strings.aiCoreSystems,
                    accent: AppColors.violet,
                    width: 142,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _metricRow(widget.strings.cognition, '98.7%', AppColors.cyan),
                        _metricRow(widget.strings.learningRate, '0.0021', AppColors.violet),
                        _metricRow(widget.strings.neuralNodes, '12.4B', AppColors.cyanSoft),
                        _metricRow(widget.strings.uptime, _formatUptime(), AppColors.emerald),
                      ],
                    ),
                  ),
                ),

                // Bottom Status & Tap Hint
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          widget.statusText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: accent.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          widget.strings.isTelugu ? 'ట్యాప్ = వాయిస్' : 'TAP = SPEAK',
                          style: TextStyle(
                            color: accent,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _metricRow(String label, String val, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 8.5),
            ),
          ),
          Text(
            val,
            style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _HudTelemetryPanel extends StatelessWidget {
  final String title;
  final Color accent;
  final double width;
  final Widget child;

  const _HudTelemetryPanel({
    required this.title,
    required this.accent,
    required this.width,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xB3070E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.45), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              color: accent,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 5),
          child,
        ],
      ),
    );
  }
}

class _DataStreamWavePainter extends CustomPainter {
  final double phaseValue;
  final double energy;
  final Color color;

  _DataStreamWavePainter({
    required this.phaseValue,
    required this.energy,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final p2 = Paint()
      ..color = AppColors.violet.withValues(alpha: 0.75)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    final path1 = Path();
    final path2 = Path();
    for (double x = 0; x <= size.width; x += 3) {
      final norm = x / size.width;
      final y1 = size.height / 2 +
          math.sin(norm * math.pi * 4 + phaseValue * 2 * math.pi) *
              (size.height * 0.36 * energy);
      final y2 = size.height / 2 +
          math.cos(norm * math.pi * 5 - phaseValue * 2 * math.pi) *
              (size.height * 0.28 * energy);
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
  bool shouldRepaint(covariant _DataStreamWavePainter oldDelegate) =>
      oldDelegate.phaseValue != phaseValue || oldDelegate.energy != energy;
}

class _HologramStagePainter extends CustomPainter {
  final double pulse;
  final double orbit;
  final double energy;
  final Color accent;
  final bool isAurora;

  _HologramStagePainter({
    required this.pulse,
    required this.orbit,
    required this.energy,
    required this.accent,
    required this.isAurora,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Corner HUD brackets
    final bracketPaint = Paint()
      ..color = accent.withValues(alpha: 0.55)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const bLen = 16.0;
    // Bottom-left & bottom-right subtle corners
    canvas.drawLine(Offset(10, size.height - 34), Offset(10, size.height - 34 - bLen), bracketPaint);
    canvas.drawLine(Offset(size.width - 10, size.height - 34), Offset(size.width - 10, size.height - 34 - bLen), bracketPaint);

    // Subtle scanline sweep
    final scanY = (pulse * size.height);
    final scanPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          accent.withValues(alpha: 0.16),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, scanY - 8, size.width, 16));
    canvas.drawRect(Rect.fromLTWH(0, scanY - 8, size.width, 16), scanPaint);

    // Bottom holographic emitter pulse ring (aligned with Aurora platform)
    final emitterCenter = Offset(size.width / 2, isAurora ? size.height * 0.78 : size.height * 0.5);
    final ringRadiusX = isAurora ? size.width * 0.27 : size.height * 0.36;
    final ringRadiusY = isAurora ? 16.0 : size.height * 0.36;

    final ringPaint = Paint()
      ..color = accent.withValues(alpha: 0.35 + 0.3 * energy)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawOval(
      Rect.fromCenter(center: emitterCenter, width: ringRadiusX * 2, height: ringRadiusY * 2),
      ringPaint,
    );

    final waveExpand = 1.0 + 0.14 * math.sin(pulse * 2 * math.pi) * energy;
    canvas.drawOval(
      Rect.fromCenter(
        center: emitterCenter,
        width: ringRadiusX * 1.45 * waveExpand,
        height: ringRadiusY * 1.45 * waveExpand,
      ),
      Paint()
        ..color = AppColors.violet.withValues(alpha: 0.45 * energy)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _HologramStagePainter oldDelegate) =>
      oldDelegate.pulse != pulse || oldDelegate.orbit != orbit || oldDelegate.energy != energy;
}
