import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Light haptic taps. Kept in one place so every control feels the same.
class Haptics {
  static void tap() => HapticFeedback.lightImpact();
  static void toggle() => HapticFeedback.selectionClick();
}

/// Rounded card with a faint top-to-bottom gradient and a soft shadow.
/// No blur filters: shadows are cheap and keep low-end Android at 60 fps.
class ZCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? tint;
  const ZCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.tint});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final top = tint == null ? z.cardHi : Color.alphaBlend(fade(tint!, 0.10), z.cardHi);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, z.card],
        ),
        borderRadius: BorderRadius.circular(ZSpace.radius),
        border: Border.all(color: tint == null ? z.line : fade(tint!, 0.35)),
        boxShadow: [BoxShadow(color: z.shadow, blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: child,
    );
  }
}

/// Animates a number from its previous value to the new one.
class AnimatedNumber extends StatelessWidget {
  final double? value;
  final int decimals;
  final TextStyle style;
  final Duration duration;
  const AnimatedNumber({
    super.key,
    required this.value,
    required this.style,
    this.decimals = 0,
    this.duration = const Duration(milliseconds: 600),
  });

  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v == null || v.isNaN) return Text('--', style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: v),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, x, __) => Text(x.toStringAsFixed(decimals), style: style),
    );
  }
}

class StatTile extends StatelessWidget {
  final String label;

  /// Either a numeric [number] (animated) or a plain [value] string.
  final double? number;
  final int decimals;
  final String? value;
  final String unit;
  final IconData icon;
  final Color? color;
  const StatTile({
    super.key,
    required this.label,
    this.number,
    this.decimals = 0,
    this.value,
    this.unit = '',
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    final c = color ?? z.accent;
    final valueStyle = TextStyle(
      color: z.text,
      fontSize: ZType.value,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return ZCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(color: fade(c, 0.14), borderRadius: BorderRadius.circular(9)),
              child: Icon(icon, size: 16, color: c),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label,
                  overflow: TextOverflow.ellipsis, style: TextStyle(color: z.muted, fontSize: ZType.label)),
            ),
          ]),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                if (value != null)
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(value!, key: ValueKey(value), style: valueStyle),
                  )
                else
                  AnimatedNumber(value: number, decimals: decimals, style: valueStyle),
                if (unit.isNotEmpty) Text(' $unit', style: TextStyle(color: z.muted, fontSize: ZType.label)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Text(text.toUpperCase(),
            style: TextStyle(
                color: context.z.muted, fontSize: ZType.caption, letterSpacing: 1.4, fontWeight: FontWeight.w600)),
      );
}

class PageTitle extends StatelessWidget {
  final String text;
  const PageTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(text,
      style: zDisplay(TextStyle(
          color: context.z.text, fontSize: ZType.title, fontWeight: FontWeight.w700, letterSpacing: -0.4)));
}

/// SwitchListTile inside a card, with a haptic tick.
class ZSwitchTile extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String title;
  final String? subtitle;
  const ZSwitchTile({super.key, required this.value, required this.onChanged, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return SwitchListTile(
      value: value,
      onChanged: onChanged == null
          ? null
          : (v) {
              Haptics.toggle();
              onChanged!(v);
            },
      title: Text(title, style: TextStyle(color: z.text)),
      subtitle: subtitle == null ? null : Text(subtitle!, style: TextStyle(color: z.muted, fontSize: ZType.label)),
    );
  }
}

/// A soft pulsing placeholder block for the loading skeleton.
/// Opacity-only animation: no shader, no blur, cheap on any phone.
class Skeleton extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;
  const Skeleton({super.key, this.width, required this.height, this.radius = 12});

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(color: context.z.skeleton, borderRadius: BorderRadius.circular(widget.radius)),
      ),
    );
  }
}

/// Small pill label, e.g. "Live", "Auto".
class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const Pill(this.text, {super.key, required this.color, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: fade(color, 0.15), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon ?? Icons.circle, size: icon == null ? 8 : 13, color: color),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(color: color, fontSize: ZType.caption, fontWeight: FontWeight.w600)),
        ]),
      );
}
