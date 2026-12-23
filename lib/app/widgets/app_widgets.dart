import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../config/theme/app_palette.dart';

/// A bordered panel, tappable when [onTap] is set.
class AppPanel extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;

  const AppPanel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.borderColor,
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: color ?? p.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor ?? p.line, width: borderWidth),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A full-width button that shows a spinner, and can't be pressed, while busy.
class BusyButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final IconData? icon;

  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: busy ? null : onPressed,
          child: busy
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20),
                      const SizedBox(width: 8),
                    ],
                    Flexible(child: Text(label, textAlign: TextAlign.center)),
                  ],
                ),
        ),
      );
}

enum PillTone { brand, success, warning, danger, neutral }

class StatusPill extends StatelessWidget {
  final String label;
  final PillTone tone;
  const StatusPill(this.label, {super.key, this.tone = PillTone.brand});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (background, ink) = switch (tone) {
      PillTone.brand => (p.brandSoft, p.brand),
      PillTone.success => (p.successSoft, p.success),
      PillTone.warning => (p.accentSoft, p.accentInk),
      PillTone.danger => (p.dangerSoft, p.danger),
      PillTone.neutral => (p.surfaceAlt, p.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: context.text.labelMedium?.copyWith(color: ink)),
    );
  }
}

/// Grey placeholders in the shape of the cards that are loading.
class SkeletonCards extends StatelessWidget {
  final int count;
  final double height;
  const SkeletonCards({super.key, this.count = 3, this.height = 132});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      label: 'Loading',
      child: Shimmer.fromColors(
        baseColor: p.surfaceAlt,
        highlightColor: p.surface,
        // Cut off at the edge of a small screen instead of overflowing it
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
              children: List.generate(
            count,
            (_) => Container(
              height: height,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: p.surfaceAlt,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          )),
        ),
      ),
    );
  }
}

/// Counts down to [until] as "12:34", then calls [onDone] once.
class Countdown extends StatefulWidget {
  final DateTime until;
  final VoidCallback? onDone;
  final Widget Function(BuildContext context, String left) builder;

  const Countdown({
    super.key,
    required this.until,
    required this.builder,
    this.onDone,
  });

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(Countdown old) {
    super.didUpdateWidget(old);
    if (old.until != widget.until) _start();
  }

  void _start() {
    _timer?.cancel();
    if (!widget.until.isAfter(DateTime.now())) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {});
      if (!widget.until.isAfter(DateTime.now())) {
        timer.cancel();
        widget.onDone?.call();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(DateTime.now());
    final seconds = left.isNegative ? 0 : left.inSeconds;
    return widget.builder(context,
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}');
  }
}

/// Where the passenger is in the booking, drawn as stops on a line.
class BookingSteps extends StatelessWidget implements PreferredSizeWidget {
  static const _stops = ['Class', 'Seat', 'Passenger', 'Pay'];
  final int current;
  const BookingSteps(this.current, {super.key});

  @override
  Size get preferredSize => const Size.fromHeight(50);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget track(bool visible, bool done) => Expanded(
          child: Container(
              height: 3,
              color: !visible
                  ? Colors.transparent
                  : done
                      ? p.brand
                      : p.line),
        );

    return Semantics(
      label: 'Step ${current + 1} of ${_stops.length}: ${_stops[current]}',
      excludeSemantics: true,
      child: SizedBox(
        height: 50,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < _stops.length; i++)
              Expanded(
                child: Column(
                  children: [
                    Row(children: [
                      track(i > 0, i <= current),
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < current ? p.brand : p.background,
                          border: Border.all(
                            width: i == current ? 5 : 3,
                            color: i == current
                                ? p.accent
                                : i < current
                                    ? p.brand
                                    : p.line,
                          ),
                        ),
                      ),
                      track(i < _stops.length - 1, i < current),
                    ]),
                    const SizedBox(height: 5),
                    Text(
                      _stops[i],
                      style: context.text.labelMedium
                          ?.copyWith(color: i == current ? p.ink : p.muted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The bar pinned to the bottom of a screen, holding its main action.
class ActionBar extends StatelessWidget {
  final Widget child;
  const ActionBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14), child: child),
      ),
    );
  }
}

/// Asks before doing something. Returns true if the person confirms.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Not now',
}) async {
  final p = context.palette;
  return await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: Text(cancelLabel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              style: TextButton.styleFrom(foregroundColor: p.danger),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ) ??
      false;
}
