import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/entities/shipment_price_breakdown.dart';
import '../widgets/delivery_chrome.dart';

/// «سعر النظام» — shown after weighing, before the sender's code.
///
/// Pre-receipt model: the backend calculates the price ONLY from
/// the actual weight sent with verify-pickup, so before that
/// confirmation there is usually no price yet — this screen then
/// says «لم يحسب بعد» plainly and invents no total. If the backend
/// already calculated a price from a recorded weight, the real
/// breakdown is shown (shipping charge = total − delivery fee).
/// The sender branch likewise stays «لم تصل إلى فرع الإرسال بعد»
/// until branch receipt; weighing never assigns it.
class SystemPriceScreen extends StatelessWidget {
  const SystemPriceScreen({
    super.key,
    required this.task,
    required this.totalWeightKg,
  });

  final DeliveryTask task;
  final double totalWeightKg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final breakdown = calculatePriceBreakdown(task, totalWeightKg);
    return DeliveryScaffold(
      title: 'سعر النظام',
      header: Text(
        '#${task.id}',
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      bottom: AppButton(
        label: 'تأكيد',
        height: 52,
        onPressed: () => Navigator.of(context).pop(true),
      ),
      children: [
        Text(
          'تفاصيل التسعير',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DeliveryCard(
          child: Column(
            children: [
              _PriceRow(
                label: 'فرع الإرسال',
                value:
                    breakdown.senderBranchName ?? 'لم تصل إلى فرع الإرسال بعد',
              ),
              if (breakdown.receiverBranchName != null)
                _PriceRow(
                  label: 'فرع التسليم',
                  value: breakdown.receiverBranchName!,
                ),
              _PriceRow(
                label: 'الوزن الإجمالي',
                value: '${breakdown.totalWeightKg.toStringAsFixed(2)} كجم',
              ),
              _PriceRow(label: 'عدد الطرود', value: '${breakdown.parcelCount}'),
              _PriceRow(
                label: 'سعر الشحن (المسار + الوزن)',
                value: breakdown.shippingChargeRial == null
                    ? 'لم يحسب بعد'
                    : '${formatRial(breakdown.shippingChargeRial!)} ريال',
              ),
              // The backend exposes one system total (plus the
              // home-delivery fee when one was charged) — no invented
              // shipping/pickup fee split.
              if (breakdown.hasDeliveryFee)
                _PriceRow(
                  label: 'رسوم التوصيل للمنزل',
                  value: '${formatRial(breakdown.deliveryFeeRial)} ريال',
                ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'الإجمالي',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    breakdown.totalRial == null
                        ? 'لم يحسب بعد'
                        : '${formatRial(breakdown.totalRial!)} ريال',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.secondaryLight,
            borderRadius: AppRadius.borderLg,
            border: Border.all(color: AppColors.secondary),
          ),
          child: Text(
            breakdown.isPriceCalculated
                ? 'سيظهر هذا السعر للعميل على التطبيق'
                : 'سيُحسب السعر من الوزن الفعلي بعد تأكيد الاستلام '
                      'برمز المرسل، ثم يظهر للعميل على التطبيق',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              color: AppColors.secondaryTextOnLight,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyLarge),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}
