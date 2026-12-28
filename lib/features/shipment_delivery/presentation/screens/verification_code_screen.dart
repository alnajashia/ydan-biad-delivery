import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../../../core/widgets/courier_shell_scope.dart';
import '../../../../core/widgets/otp_code_field.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/delivery_chrome.dart';

/// «إدخال رمز التحقق» — one screen for both code confirmations:
/// the sender's pickup code (verify-pickup) and the recipient's
/// delivery code (verify-delivery).
///
/// [onSubmit] returns `null` on success or the server's error message
/// to show inline; on success the screen replaces itself with
/// [successBuilder]'s screen and forwards its `true` result.
class VerificationCodeScreen extends StatefulWidget {
  const VerificationCodeScreen({
    super.key,
    required this.task,
    required this.isPickup,
    required this.onSubmit,
    required this.successBuilder,
  });

  final DeliveryTask task;
  final bool isPickup;
  final Future<String?> Function(String code) onSubmit;
  final WidgetBuilder successBuilder;

  @override
  State<VerificationCodeScreen> createState() => _VerificationCodeScreenState();
}

class _VerificationCodeScreenState extends State<VerificationCodeScreen> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Pickup and delivery codes are both generated as 6 digits.
  static const int codeLength = 6;

  bool get _complete => _controller.text.length == codeLength;

  Future<void> _submit() async {
    final code = _controller.text.trim();
    if (code.length != codeLength || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onSubmit(code);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _submitting = false;
        _error = error;
      });
      return;
    }
    final done = await Navigator.of(context).pushReplacement<bool, bool>(
      MaterialPageRoute(builder: widget.successBuilder),
    );
    if (done == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return DeliveryScaffold(
      title: widget.isPickup ? l10n.pickupCodeTitle : l10n.deliveryCodeTitle,
      header: Text(
        widget.task.displayShipmentNumber,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      bottom: AppButton(
        label: l10n.confirmButton,
        height: 56,
        isLoading: _submitting,
        // Grey until all six boxes are filled, then orange;
        // AppButton locks itself while the submit runs, so a
        // double tap can never confirm twice.
        onPressed: _submitting || !_complete ? null : _submit,
      ),
      children: [
        const Center(
          child: AppLottie(asset: AppLottieAssets.phoneVerification, size: 160),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          widget.isPickup ? l10n.pickupCodeHint : l10n.deliveryCodeHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.codeHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        OtpCodeField(
          controller: _controller,
          length: codeLength,
          autofocus: true,
          enabled: !_submitting,
          errorText: _error,
          onChanged: (_) {
            // Rebuild so the confirm button turns orange exactly
            // when the last box fills, and clear the old error.
            setState(() => _error = null);
          },
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}

/// «تم التسليم» — delivery success, mirroring the pickup success
/// screen's shape.
class ShipmentDeliveredScreen extends StatelessWidget {
  const ShipmentDeliveredScreen({super.key, required this.task});

  final DeliveryTask task;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return PopScope(
      // Last step of the delivery flow: system back must not
      // return inside the flow — finish goes home.
      canPop: false,
      child: DeliveryScaffold(
        title: l10n.deliveredTitle,
        showBack: false,
        header: Text(
          task.displayShipmentNumber,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: AppButton(
          label: l10n.finishButton,
          height: 52,
          onPressed: () {
            CourierShellScope.goHome();
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
        ),
        children: [
          const Center(
            child: AppLottie(
              asset: AppLottieAssets.successConfirmation,
              size: 180,
              repeat: false,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.deliveredSuccess,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.deliveredParcelsToRecipient(task.parcelCount),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.orderStatus,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            decoration: BoxDecoration(
              color: context.secondaryTint,
              borderRadius: AppRadius.borderLg,
              border: Border.all(color: AppColors.secondary),
            ),
            child: Text(
              l10n.statusDelivered,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: context.onSecondaryTint,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
