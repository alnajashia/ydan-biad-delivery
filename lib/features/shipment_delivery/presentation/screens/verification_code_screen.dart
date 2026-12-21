import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../../../core/widgets/courier_shell_scope.dart';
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

  Future<void> _submit() async {
    final code = _controller.text.trim();
    if (code.length < 4 || _submitting) return;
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
        height: 52,
        isLoading: _submitting,
        onPressed: _submitting ? null : _submit,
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
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        TextField(
          controller: _controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 32,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 4,
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            hintText: l10n.codeLabel,
            counterText: '',
            errorText: _error,
            border: OutlineInputBorder(borderRadius: AppRadius.borderMd),
          ),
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
              color: AppColors.secondaryLight,
              borderRadius: AppRadius.borderLg,
              border: Border.all(color: AppColors.secondary),
            ),
            child: Text(
              l10n.statusDelivered,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.secondaryTextOnLight,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
