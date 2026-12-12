import 'dart:ui';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/app_mode.dart';
import '../theme/app_theme.dart';

class GlassContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? borderColor;

  const GlassContainer({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(18);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding ?? const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.bgPanel,
            borderRadius: radius,
            border: Border.all(color: borderColor ?? AppColors.borderCyan, width: 1),
          ),
          child: child,
        ),
      ),
    );
  }
}

class LiquidGlassModeSwitcher extends StatelessWidget {
  final AppMode current;
  final AppStrings strings;
  final ValueChanged<AppMode> onChanged;

  const LiquidGlassModeSwitcher({
    super.key,
    required this.current,
    required this.strings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(3.5),
          decoration: BoxDecoration(
            color: const Color(0x88041A28),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.borderCyan),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _item(AppMode.chat, Icons.chat_bubble_outline_rounded, strings.modeChat),
              _item(AppMode.agent, Icons.auto_awesome_motion_rounded, strings.modeAgent),
              _item(AppMode.jarvis, Icons.blur_circular_rounded, strings.modeJarvis),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(AppMode mode, IconData icon, String label) {
    final selected = current == mode;
    return GestureDetector(
      onTap: () => onChanged(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: selected
              ? const LinearGradient(colors: [AppColors.cyan, AppColors.violet])
              : null,
          boxShadow: selected
              ? [BoxShadow(color: AppColors.cyan.withValues(alpha: 0.35), blurRadius: 10)]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? AppColors.bgDeep : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.bgDeep : AppColors.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final VoidCallback? onTap;

  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.48)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
