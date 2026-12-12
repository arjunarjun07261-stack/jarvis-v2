import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import '../theme/app_theme.dart';

class JarvisOverlayApp extends StatefulWidget {
  const JarvisOverlayApp({super.key});

  @override
  State<JarvisOverlayApp> createState() => _JarvisOverlayAppState();
}

class _JarvisOverlayAppState extends State<JarvisOverlayApp> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xE6050914),
            borderRadius: BorderRadius.circular(_expanded ? 22 : 40),
            border: Border.all(color: AppColors.cyan, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.cyan.withValues(alpha: 0.35),
                blurRadius: 16,
              ),
            ],
          ),
          child: _expanded
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.mic, color: AppColors.emerald),
                          onPressed: () =>
                              FlutterOverlayWindow.shareData('VOICE_TRIG'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.visibility, color: AppColors.cyan),
                          onPressed: () =>
                              FlutterOverlayWindow.shareData('READ_SCREEN'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: AppColors.crimson),
                          onPressed: () => setState(() => _expanded = false),
                        ),
                      ],
                    ),
                    const Text(
                      'JARVIS v2 COPILOT',
                      style: TextStyle(
                        color: AppColors.cyan,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                )
              : GestureDetector(
                  onTap: () => setState(() => _expanded = true),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/jarvis_core_cyan.png',
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
