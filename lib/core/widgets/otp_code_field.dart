import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Square one-digit boxes for a verification code, in the ydan
/// brand: the active box is outlined orange, a filled box sits on
/// the turquoise tint, and both adapt to light/dark through the
/// theme tints. No third-party logo or text is reproduced — only
/// the familiar box-per-digit pattern.
///
/// One real [TextField] sits invisibly over the boxes and owns the
/// text, so typing advances the active box, backspace deletes the
/// previous digit, a pasted/autofilled code (with spaces, dashes or
/// Arabic-Indic digits) fills every box at once, and the platform
/// one-time-code autofill keeps working. Tapping a box moves the
/// cursor to that digit. The code always reads left-to-right, even
/// on RTL screens.
class OtpCodeField extends StatefulWidget {
  const OtpCodeField({
    super.key,
    required this.controller,
    this.length = 6,
    this.label,
    this.errorText,
    this.enabled = true,
    this.autofocus = false,
    this.onChanged,
    this.onCompleted,
    this.onSubmitted,
  });

  final TextEditingController controller;

  /// Number of boxes — the real length of the code being entered.
  final int length;

  /// Optional bold label above the boxes (same shape as the
  /// app text field's label).
  final String? label;
  final String? errorText;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  /// Fired once each time the code becomes complete.
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onSubmitted;

  @override
  State<OtpCodeField> createState() => _OtpCodeFieldState();
}

class _OtpCodeFieldState extends State<OtpCodeField> {
  final _focusNode = FocusNode();
  bool _wasComplete = false;

  @override
  void initState() {
    super.initState();
    _wasComplete = widget.controller.text.length >= widget.length;
    widget.controller.addListener(_onControllerChanged);
    _focusNode.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(OtpCodeField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _wasComplete = widget.controller.text.length >= widget.length;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _focusNode.removeListener(_rebuild);
    _focusNode.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _onControllerChanged() {
    final text = widget.controller.text;
    final complete = text.length >= widget.length;
    if (complete && !_wasComplete) widget.onCompleted?.call(text);
    _wasComplete = complete;
    _rebuild();
  }

  void _tapBox(int index) {
    if (!widget.enabled) return;
    _focusNode.requestFocus();
    final offset = math.min(index, widget.controller.text.length);
    widget.controller.selection = TextSelection.collapsed(offset: offset);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = widget.controller.text;
    final hasError = widget.errorText != null;
    // The active box follows the cursor while focused, otherwise it
    // is the next empty box (the last one once the code is full).
    final selection = widget.controller.selection;
    final cursor = selection.isValid ? selection.baseOffset : text.length;
    final activeIndex = (_focusNode.hasFocus ? cursor : text.length).clamp(
      0,
      widget.length - 1,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(widget.label!, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
        ],
        Directionality(
          textDirection: TextDirection.ltr,
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = AppSpacing.sm;
              final available =
                  (constraints.maxWidth - gap * (widget.length - 1)) /
                  widget.length;
              // Square boxes: as large as the row allows, capped so
              // a short code does not turn into giant tiles.
              final size = available.clamp(40.0, 64.0);
              return SizedBox(
                height: size,
                child: Stack(
                  children: [
                    // The invisible field that owns the text, under
                    // the boxes: long-press paste and autofill reach
                    // it, while box taps (translucent) place the
                    // cursor on the tapped digit.
                    Positioned.fill(
                      child: TextField(
                        controller: widget.controller,
                        focusNode: _focusNode,
                        enabled: widget.enabled,
                        autofocus: widget.autofocus,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        maxLength: widget.length,
                        showCursor: false,
                        inputFormatters: [_OtpInputFormatter(widget.length)],
                        style: const TextStyle(
                          color: AppColors.transparent,
                          fontSize: 1,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          filled: false,
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: widget.onChanged,
                        onSubmitted: widget.onSubmitted,
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < widget.length; i++) ...[
                          if (i > 0) const SizedBox(width: gap),
                          _DigitBox(
                            key: ValueKey('otp-box-$i'),
                            size: size,
                            digit: i < text.length ? text[i] : '',
                            filled: i < text.length,
                            active: widget.enabled && i == activeIndex,
                            hasError: hasError,
                            enabled: widget.enabled,
                            onTap: () => _tapBox(i),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.errorText!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

class _DigitBox extends StatelessWidget {
  const _DigitBox({
    super.key,
    required this.size,
    required this.digit,
    required this.filled,
    required this.active,
    required this.hasError,
    required this.enabled,
    required this.onTap,
  });

  final double size;
  final String digit;
  final bool filled;
  final bool active;
  final bool hasError;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = hasError
        ? AppColors.error
        : active
        ? AppColors.primary
        : filled
        ? AppColors.secondary
        : context.colors.outline;
    final background = filled
        ? context.secondaryTint
        : active
        ? context.primaryTint
        : context.colors.surface;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? background : context.colors.surfaceContainerLow,
          borderRadius: AppRadius.borderMd,
          border: Border.all(color: borderColor, width: active ? 2 : 1.4),
        ),
        child: Text(
          digit,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: enabled
                ? context.colors.onSurface
                : context.colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Keeps digits only, normalizes Arabic-Indic (٠-٩) and Extended
/// Arabic-Indic (۰-۹) digits to ASCII, and truncates to the code
/// length — so pasting «١٢٣ ٤٥٦» or a code copied with spaces/dashes
/// fills the boxes correctly.
class _OtpInputFormatter extends TextInputFormatter {
  const _OtpInputFormatter(this.length);

  final int length;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final buffer = StringBuffer();
    for (final rune in newValue.text.runes) {
      final digit = switch (rune) {
        >= 0x30 && <= 0x39 => rune - 0x30,
        >= 0x0660 && <= 0x0669 => rune - 0x0660,
        >= 0x06F0 && <= 0x06F9 => rune - 0x06F0,
        _ => null,
      };
      if (digit != null) buffer.write(digit);
      if (buffer.length >= length) break;
    }
    final text = buffer.toString();
    // Keep the cursor where the edit left it, clamped to the
    // normalized text (a paste lands at the end, ready to confirm).
    final selection = newValue.selection;
    final offset = selection.isValid
        ? selection.baseOffset.clamp(0, text.length)
        : text.length;
    // When characters were stripped before the cursor the raw offset
    // overshoots; a full code always rests at the end.
    final resting = text.length >= length ? text.length : offset;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: resting),
    );
  }
}
