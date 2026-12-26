import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../theme/tokens.dart';
import 'mobile.dart';
import 'tvc_button.dart';

/// Shows [child] as a skeleton while [loading]: the real layout with its text and images
/// replaced by soft bones, so the skeleton always matches the screen. Pass the real widget tree
/// built from placeholder-length data. Spinners are only for buttons.
class TvcSkeleton extends StatelessWidget {
  const TvcSkeleton({super.key, required this.loading, required this.child});

  final bool loading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final reduce = tvcReduceMotion(context);
    final from = s.surfaceContainerHighest;
    final to = Color.lerp(from, s.onSurface, 0.06)!;
    return Semantics(
      label: loading ? 'Loading' : null,
      liveRegion: loading,
      child: Skeletonizer(
        enabled: loading,
        effect: reduce ? SolidColorEffect(color: from) : PulseEffect(from: from, to: to, duration: const Duration(milliseconds: 900)),
        textBoneBorderRadius: const TextBoneBorderRadius.fromHeightFactor(.5),
        enableSwitchAnimation: !reduce,
        switchAnimationConfig: const SwitchAnimationConfig(duration: TvcMotion.standard),
        child: child,
      ),
    );
  }
}

/// Something failed: say what, in plain words, and offer one way out. Never show raw exception
/// text to the user (log it instead).
class TvcErrorState extends StatelessWidget {
  const TvcErrorState({
    super.key,
    this.title = 'Something went wrong',
    required this.body,
    this.onRetry,
    this.retryLabel = 'Try again',
    this.icon = Icons.cloud_off_outlined,
  });

  final String title, body, retryLabel;
  final VoidCallback? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(k.xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          DecoratedBox(
            decoration: BoxDecoration(color: s.surfaceContainerHigh, shape: BoxShape.circle),
            child: Padding(padding: EdgeInsets.all(k.lg), child: Icon(icon, size: 32, color: s.onSurfaceVariant)),
          ),
          SizedBox(height: k.lg),
          Semantics(header: true, child: Text(title, textAlign: TextAlign.center, style: text.titleLarge)),
          SizedBox(height: k.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(body, textAlign: TextAlign.center, style: text.bodyLarge?.copyWith(color: s.onSurfaceVariant)),
          ),
          if (onRetry != null) ...[
            SizedBox(height: k.xl),
            TvcButton(label: retryLabel, kind: TvcButtonKind.outline, compact: true, icon: Icons.refresh, onPressed: onRetry),
          ],
        ]),
      ),
    );
  }
}

/// The one big number of a screen (balance, calories left, km this week). Tabular figures,
/// optional [caption] above and [delta] below in a semantic colour with a sign so it never
/// relies on colour alone.
class TvcHeroNumber extends StatelessWidget {
  const TvcHeroNumber({
    super.key,
    required this.value,
    this.caption,
    this.unit,
    this.delta,
    this.deltaPositive,
    this.center = false,
    this.semanticsLabel,
  });

  final String value;
  final String? caption, unit, delta;

  /// true = good (positive colour), false = needs attention (secondary/accent), null = neutral.
  final bool? deltaPositive;
  final bool center;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final deltaColour = switch (deltaPositive) {
      true => k.positive,
      false => s.secondary,
      null => s.onSurfaceVariant,
    };
    final align = center ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    return Semantics(
      label: semanticsLabel ?? [caption, '$value${unit == null ? '' : ' $unit'}', delta].whereType<String>().join(', '),
      excludeSemantics: true,
      liveRegion: true,
      child: Column(crossAxisAlignment: align, mainAxisSize: MainAxisSize.min, children: [
        if (caption != null) Text(caption!, style: text.bodyLarge?.copyWith(color: s.onSurfaceVariant)),
        SizedBox(height: k.xs),
        // A number never wraps ("₹38,50 / 0"): at large text it scales down to fit the width.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: center ? Alignment.center : AlignmentDirectional.centerStart,
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: value, style: text.displayLarge),
              if (unit != null)
                TextSpan(text: ' $unit', style: text.titleLarge?.copyWith(color: s.onSurfaceVariant)),
            ]),
            maxLines: 1,
            softWrap: false,
            textAlign: center ? TextAlign.center : TextAlign.start,
          ),
        ),
        if (delta != null) ...[
          SizedBox(height: k.xs),
          Text(delta!, style: text.labelLarge?.copyWith(color: deltaColour)),
        ],
      ]),
    );
  }
}

/// Text input of the mobile standard: label above the field (never only a placeholder), 56 high,
/// helper or error text below. Errors also play a warning haptic when [errorText] appears.
class TvcTextField extends StatefulWidget {
  const TvcTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.prefix,
    this.suffix,
    this.obscure = false,
    this.autofocus = false,
    this.inputFormatters,
    this.maxLines = 1,
    this.focusNode,
  });

  final FocusNode? focusNode;
  final String label;
  final TextEditingController? controller;
  final String? hint, helper, errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged, onSubmitted;
  final Widget? prefix, suffix;
  final bool obscure, autofocus;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;

  @override
  State<TvcTextField> createState() => _TvcTextFieldState();
}

class _TvcTextFieldState extends State<TvcTextField> {
  @override
  void didUpdateWidget(TvcTextField old) {
    super.didUpdateWidget(old);
    if (old.errorText == null && widget.errorText != null) TvcHaptics.play(TvcHaptic.warning);
  }

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final error = widget.errorText != null;
    // MergeSemantics: the visible label above becomes the field's name for screen readers.
    return MergeSemantics(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: EdgeInsets.only(left: k.xs, bottom: k.sm),
          child: Text(widget.label, style: text.labelLarge?.copyWith(color: error ? s.error : s.onSurface)),
        ),
        TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          obscureText: widget.obscure,
          autofocus: widget.autofocus,
          inputFormatters: widget.inputFormatters,
          maxLines: widget.maxLines,
          style: text.bodyLarge,
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: widget.prefix,
            suffixIcon: widget.suffix,
            errorText: widget.errorText,
            helperText: widget.helper,
            helperMaxLines: 3,
            errorMaxLines: 3,
            helperStyle: text.bodyMedium?.copyWith(color: s.onSurfaceVariant),
            errorStyle: text.bodyMedium?.copyWith(color: s.error),
            constraints: const BoxConstraints(minHeight: TvcMobile.buttonHeight),
            contentPadding: EdgeInsets.symmetric(horizontal: k.lg, vertical: k.lg),
          ),
        ),
      ]),
    );
  }
}
