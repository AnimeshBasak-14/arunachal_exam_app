import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/aura.dart';
import '../../theme/motion.dart';

/// Page background: white in light mode, plain black in dark mode.
class AuraBackground extends StatelessWidget {
  final Widget child;
  const AuraBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: context.aura.bg,
        // Taps paint their ink here. Without it the ink lands on the Scaffold,
        // hidden behind this colour.
        child: Material(type: MaterialType.transparency, child: child),
      );
}

/// Solid strip behind the status bar so scrolled content never shows
/// through the clock and icons. Wrap a page body with it.
class StatusBarScrim extends StatelessWidget {
  final Widget child;
  const StatusBarScrim({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(children: [
      child,
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: top,
        child: IgnorePointer(child: ColoredBox(color: context.aura.bg)),
      ),
    ]);
  }
}

/// Back-button header for scrolling pages. It slides away as you scroll
/// down to read and snaps back as soon as you scroll up. Solid background,
/// so text never runs underneath it.
class AuraSliverBar extends StatelessWidget {
  final Widget title;
  final List<Widget> actions;
  final VoidCallback? onBack;
  const AuraSliverBar({
    super.key,
    required this.title,
    this.actions = const [],
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    return SliverAppBar(
      floating: true,
      snap: true,
      backgroundColor: a.bg,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        tooltip: 'Back',
        icon: const Icon(CupertinoIcons.back),
        onPressed: onBack ?? () => Navigator.of(context).maybePop(),
      ),
      title: title,
      actions: [...actions, const SizedBox(width: 6)],
    );
  }
}

/// Plain page header for tab pages: serif title and a quiet subtitle on the
/// page background.
class ChromeHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? eyebrow;
  final List<Widget> actions;
  final Widget? child;
  const ChromeHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.actions = const [],
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Padding(
        padding: EdgeInsets.fromLTRB(AuraSpace.gutter,
            MediaQuery.paddingOf(context).top + 24, AuraSpace.gutter - 6, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (eyebrow != null) ...[
                        Eyebrow(eyebrow!),
                        const SizedBox(height: 6),
                      ],
                      Text(title, style: AuraType.serif(30, a.ink)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 6),
                        Text(subtitle!, style: AuraType.sans(14, a.inkMuted)),
                      ],
                    ],
                  ),
                ),
                ...actions,
              ],
            ),
            if (child != null) ...[const SizedBox(height: 18), child!],
          ],
        ),
      ),
    );
  }
}

/// A soft filled panel. Only dark mode, where the fill is close to the
/// background, draws a thin edge.
///
/// A card with [onTap] dips slightly while a finger is on it.
class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool elevated;
  final Color? borderColor;
  final double radius;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.elevated = false,
    this.borderColor,
    this.radius = AuraSpace.radius,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    final w = widget;
    final shape = BorderRadius.circular(w.radius);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: w.elevated ? a.surfaceSolid : a.surface,
        borderRadius: shape,
        border: Border.all(color: w.borderColor ?? a.cardEdge, width: 0.8),
        boxShadow: w.elevated ? a.elevatedShadow : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: shape,
          onTap: w.onTap,
          onHighlightChanged:
              w.onTap == null ? null : (v) => setState(() => _pressed = v),
          child: Padding(padding: w.padding, child: w.child),
        ),
      ),
    );
    if (w.onTap == null) return card;
    return AnimatedScale(
      scale: _pressed && !MediaQuery.disableAnimationsOf(context) ? 0.985 : 1,
      duration: AuraMotion.quick,
      curve: AuraMotion.curve,
      child: card,
    );
  }
}

class Eyebrow extends StatelessWidget {
  final String text;
  final Color? color;
  const Eyebrow(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: AuraType.eyebrow(color ?? context.aura.inkFaint),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: Text(title, style: AuraType.serif(21, a.ink))),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

/// "2024 · Shift 1 · 100 Qs" in a quiet weight. Empty items are skipped so
/// missing data is simply not shown.
class MetaLine extends StatelessWidget {
  final List<String?> items;
  final Color? color;
  const MetaLine(this.items, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final parts = items.whereType<String>().where((s) => s.isNotEmpty);
    return Text(
      parts.join('  ·  '),
      style: AuraType.sans(12.5, color ?? context.aura.inkMuted),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Text tabs with a thin accent underline.
class SegmentedTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++)
            Semantics(
              button: true,
              selected: i == selected,
              child: InkWell(
                borderRadius: BorderRadius.circular(AuraSpace.radiusXS),
                onTap: () {
                  if (i != selected) HapticFeedback.selectionClick();
                  onChanged(i);
                },
                child: Container(
                  constraints:
                      const BoxConstraints(minHeight: 48, minWidth: 48),
                  padding: const EdgeInsets.fromLTRB(2, 8, 18, 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: AuraMotion.quick,
                        style: AuraType.sans(
                          14,
                          i == selected ? a.ink : a.inkFaint,
                          weight:
                              i == selected ? FontWeight.w600 : FontWeight.w500,
                        ),
                        child: Text(labels[i]),
                      ),
                      const SizedBox(height: 6),
                      AnimatedContainer(
                        duration: AuraMotion.normal,
                        curve: AuraMotion.curve,
                        height: 1.6,
                        width: i == selected ? 22 : 0,
                        color: a.accent,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small rounded label, e.g. "Incomplete" or a subject name.
class Tag extends StatelessWidget {
  final String text;
  final Color? color;
  const Tag(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.aura.inkMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AuraSpace.pill),
        border: Border.all(color: c.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Text(
        text,
        style: AuraType.sans(11.5, c, weight: FontWeight.w500),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class AuraEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AuraEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 34, color: a.inkFaint),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center, style: AuraType.serif(20, a.ink)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: AuraType.sans(14, a.inkMuted, height: 1.5)),
          if (actionLabel != null) ...[
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(minimumSize: const Size(140, 46)),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Quiet placeholder block shown while content loads.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBox(
      {super.key,
      this.width,
      required this.height,
      this.radius = AuraSpace.radiusXS});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: context.aura.skeleton,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      );
}

/// Placeholder for an open list row: a small line, a title and a detail line.
class SkeletonRow extends StatelessWidget {
  final bool photo;
  const SkeletonRow({super.key, this.photo = false});

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
          child: Row(children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 10, width: 110),
                  SizedBox(height: 10),
                  SkeletonBox(height: 16),
                  SizedBox(height: 10),
                  SkeletonBox(height: 12, width: 160),
                ],
              ),
            ),
            if (photo) ...[
              const SizedBox(width: 14),
              const SkeletonBox(
                  height: 84, width: 84, radius: AuraSpace.radiusS),
            ],
          ]),
        ),
      );
}

/// Rows placed straight on the page. Text-only lists set [boxed] to sit in
/// one panel, separated by hairlines.
class GlassList extends StatelessWidget {
  final List<Widget> children;
  final double indent;
  final bool boxed;
  const GlassList(
      {super.key,
      required this.children,
      this.indent = 56,
      this.boxed = false});

  @override
  Widget build(BuildContext context) {
    if (!boxed) {
      return Material(
        type: MaterialType.transparency,
        child: Column(children: children),
      );
    }
    final a = context.aura;
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: indent, color: a.hairline),
            children[i],
          ],
        ],
      ),
    );
  }
}

class GlassListRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  const GlassListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final a = context.aura;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AuraSpace.radiusS),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration:
                  BoxDecoration(color: a.surface, shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: a.inkMuted),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: AuraType.sans(15, a.ink, weight: FontWeight.w500)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: AuraType.sans(12.5, a.inkFaint)),
                  ],
                ],
              ),
            ),
            trailing ??
                Icon(Icons.chevron_right_rounded, size: 20, color: a.inkFaint),
          ],
        ),
      ),
    );
  }
}
