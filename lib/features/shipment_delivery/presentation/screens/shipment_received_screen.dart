import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/delivery_chrome.dart';

/// «استلام الشحنة» — pickup success: totals, the branch confirmation
/// code to hand to the branch employee, and the order status box.
///
/// Phase 8: the code shown here is the SAME pickup code the sender
/// gave the courier — verify-pickup returns it in
/// `branch_confirmation_code` and no new branch code is generated.
class ShipmentReceivedScreen extends StatelessWidget {
  const ShipmentReceivedScreen({
    super.key,
    required this.task,
    required this.totalWeightKg,
    required this.branchConfirmationCode,
  });

  final DeliveryTask task;
  final double totalWeightKg;

  /// The branch handover code returned by verify-pickup — it exists
  /// only in that response, never on the shipment itself.
  final String branchConfirmationCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return DeliveryScaffold(
      title: 'استلام الشحنة',
      header: Text(
        '#${task.id}',
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      bottom: AppButton(
        label: 'انهاء',
        height: 52,
        onPressed: () => Navigator.of(context).pop(true),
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
          'تم استلام الشحنة بنجاح',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'تم استلام ${task.parcels.length} طرود من العميل',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.xl),
        DeliveryCard(
          child: Column(
            children: [
              _Row(
                label: 'الوزن الإجمالي',
                value:
                    '${(task.totalWeightKg ?? totalWeightKg).toStringAsFixed(2)} كجم',
              ),
              const SizedBox(height: AppSpacing.sm),
              _Row(
                label: 'السعر النهائي',
                value: task.totalFeeRial == null
                    ? 'لم يحسب بعد'
                    : '${formatRial(task.totalFeeRial!)} ريال',
              ),
              const SizedBox(height: AppSpacing.sm),
              _Row(
                label: 'فرع الإرسال',
                value: task.senderBranchName ?? 'لم تصل إلى فرع الإرسال بعد',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        DeliveryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: const BoxDecoration(
                      color: AppColors.secondaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.key_outlined,
                      color: AppColors.secondaryTextOnLight,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'رمز تأكيد التسليم للفرع',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          branchConfirmationCode,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.copy_outlined,
                      color: AppColors.secondary,
                    ),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: branchConfirmationCode),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(content: Text('تم نسخ الرمز')),
                          );
                      }
                    },
                  ),
                ],
              ),
              const Divider(height: AppSpacing.xl),
              Text(
                l10n.sameCodeNote,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'اعط هذا الرمز لموظف الفرع عند تسليم الشحنة للفرع للتأكيد '
                'انك قمت بتسليم الشحنة',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'حالة الطلب',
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
            'تم الاستلام من العميل',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.secondaryTextOnLight,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(value, style: theme.textTheme.titleSmall),
      ],
    );
  }
}
