import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Motion tokens. Movement is short and small: it explains where something
/// came from or went, never decorates. Every helper here becomes instant
/// when the phone asks for reduced motion.
abstract final class TazeMotion {
  /// Press feedback and icon swaps (Astryx Matcha `motion.fast`).
  static const quick = Duration(milliseconds: 125);

  /// Small state changes: counts, selections, row exits.
  static const short = Duration(milliseconds: 200);

  /// Page pushes and pops (Astryx Matcha `motion.medium`).
  static const page = Duration(milliseconds: 300);

  /// Page pops are a little faster than pushes.
  static const pageBack = Duration(milliseconds: 220);

  /// Astryx `--ease-entrance` / `--ease-move`: fast start, long soft landing.
  static const enter = Cubic(0.24, 1, 0.4, 1);

  /// Astryx `--ease-exit`.
  static const exit = Cubic(0.3, 0, 0.6, 0.6);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true ||
      MediaQuery.maybeAccessibleNavigationOf(context) == true;
}

/// Page transition for every MaterialPageRoute: the new page fades in while
/// moving a short distance from the right; the page underneath drifts left
/// and dims a little. No zoom, no full-width slide.
class TazePageTransitionsBuilder extends PageTransitionsBuilder {
  const TazePageTransitionsBuilder();

  @override
  Duration get transitionDuration => TazeMotion.page;

  @override
  Duration get reverseTransitionDuration => TazeMotion.pageBack;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (TazeMotion.reduced(context)) return child;
    final incoming = CurvedAnimation(
      parent: animation,
      curve: TazeMotion.enter,
      reverseCurve: TazeMotion.exit,
    );
    final outgoing = CurvedAnimation(
      parent: secondaryAnimation,
      curve: TazeMotion.enter,
      reverseCurve: TazeMotion.exit,
    );
    return SlideTransition(
      position: Tween(
        begin: Offset.zero,
        end: const Offset(-.04, 0),
      ).animate(outgoing),
      child: FadeTransition(
        opacity: Tween<double>(begin: 1, end: .85).animate(outgoing),
        child: SlideTransition(
          position: Tween(
            begin: const Offset(.08, 0),
            end: Offset.zero,
          ).animate(incoming),
          child: FadeTransition(
            // Short fade: the page turns opaque early so the two pages'
            // text never overlaps while it settles.
            opacity: CurvedAnimation(
              parent: animation,
              curve: const Interval(0, .3, curve: Curves.easeOut),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Shrinks its child slightly while a finger is down. Uses a raw pointer
/// listener, so the child's own taps, ripples and semantics are unchanged.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = .96,
  });
  final Widget child;
  final bool enabled;
  final double scale;
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool down = false;

  void set(bool value) {
    if (down != value && mounted) setState(() => down = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || TazeMotion.reduced(context)) return widget.child;
    return Listener(
      onPointerDown: (_) => set(true),
      onPointerUp: (_) => set(false),
      onPointerCancel: (_) => set(false),
      child: AnimatedScale(
        scale: down ? widget.scale : 1,
        duration: TazeMotion.quick,
        curve: down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// A number that rolls to its new value: the old one slides up and fades,
/// the new one comes in from below.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount(this.value, {super.key, this.style});
  final int value;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    final text = Text('$value', key: ValueKey(value), style: style);
    if (TazeMotion.reduced(context)) return text;
    return AnimatedSwitcher(
      duration: TazeMotion.short,
      switchInCurve: TazeMotion.enter,
      switchOutCurve: TazeMotion.exit,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) {
        final incoming = child.key == ValueKey(value);
        return ClipRect(
          child: SlideTransition(
            position: Tween(
              begin: Offset(0, incoming ? .5 : -.5),
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          ),
        );
      },
      child: text,
    );
  }
}

/// Cross-fades and gently scales between two icons, e.g. bell on/off.
class AnimatedIconSwap extends StatelessWidget {
  const AnimatedIconSwap({super.key, required this.child});

  /// Give the child a key that changes with its state.
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (TazeMotion.reduced(context)) return child;
    return AnimatedSwitcher(
      duration: TazeMotion.short,
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: TazeMotion.exit,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: .7, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// A light tick under the finger for actions that change stock.
void confirmHaptic() => HapticFeedback.selectionClick();
