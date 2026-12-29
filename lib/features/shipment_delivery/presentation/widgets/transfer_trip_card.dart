import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/info_icon_button.dart';
import '../../domain/entities/branch_transfer_trip_task.dart';
import 'delivery_chrome.dart';

/// One branch-to-branch transfer trip row: «رحلة نقل بين فرعين»,
/// route فرع الإرسال ← فرع التسليم, shipment count, and custody
/// state — «قيد الإنجاز» from the source keeper's handover until
/// the destination keeper confirms, never «منجزة» by the courier.
class TransferTripCard extends StatelessWidget {
  const TransferTripCard({super.key, required this.trip, required this.onTap});

  final BranchTransferTripTask trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    return InkWell(
      borderRadius: AppRadius.borderLg,
      onTap: onTap,
      child: DeliveryCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'رحلة نقل بين فرعين ${trip.displayTripNumber}',
                    style: theme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: trip.isInProgress || trip.isOnHold
                        ? context.primaryTint
                        : context.colors.surfaceContainerLow,
                    borderRadius: AppRadius.borderPill,
                  ),
                  child: Text(
                    trip.statusLabel,
                    style: theme.labelMedium?.copyWith(
                      color: trip.isInProgress || trip.isOnHold
                          ? AppColors.primary
                          : context.colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const InfoIconButton(
                  title: 'حالة الرحلة',
                  body:
                      'لم تُنجز: بانتظار تسليم أمين مخزن فرع الإرسال. '
                      'قيد الإنجاز: في طريقها إلى فرع التسليم. '
                      'منجزة: تم تسليمها لأمين مخزن فرع التسليم.',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'فرع الإرسال: ${trip.sourceBranchName} ← '
              'فرع التسليم: ${trip.destinationBranchName}',
              style: theme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const Divider(height: AppSpacing.lg),
            Row(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: context.colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(Formatters.shipments(trip.shipmentCount)),
                const SizedBox(width: AppSpacing.md),
                Icon(
                  Icons.scale_outlined,
                  size: 18,
                  color: context.colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(child: Text(trip.totalWeightLabel)),
                if (trip.isOnHold && trip.holdReason != null) ...[
                  const Spacer(),
                  Flexible(
                    child: Text(
                      trip.holdReason!,
                      style: theme.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: context.colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text('إجمالي الطرود: ${trip.totalParcelsLabel}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
