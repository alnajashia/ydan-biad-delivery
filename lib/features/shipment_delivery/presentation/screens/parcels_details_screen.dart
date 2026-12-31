import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/delivery_chrome.dart';
import 'parcel_details_screen.dart';

/// «تفاصيل الطرود» — a READ-ONLY view of every parcel in the task:
/// type, contents, item count, weight when known, fragile /
/// chemicals, and whether it was verified. This is what the
/// «تفاصيل الطرود» option in the pickup-request details opens
/// (item 34); ticking parcels off lives in its own action,
/// «التحقق من الطرود», and in the pickup flow.
class ParcelsDetailsScreen extends StatelessWidget {
  const ParcelsDetailsScreen({super.key, required this.task});

  final DeliveryTask task;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return DeliveryScaffold(
      title: l10n.parcelsDetails,
      header: Column(
        children: [
          Text(
            task.displayShipmentNumber,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${l10n.parcelsCountLabel}: ${task.parcelCountLabelFor(l10n)}'
            ' — ${l10n.totalWeight}: ${task.totalWeightLabelFor(l10n)}'
            ' — ${l10n.totalLabel}: ${task.totalPriceLabelFor(l10n)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
      children: [
        if (task.parcels.isEmpty)
          DeliveryCard(
            child: Text(
              'لا توجد طرود مسجلة على هذه الشحنة بعد',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          )
        else
          for (var i = 0; i < task.parcels.length; i++) ...[
            _ParcelDetailsCard(index: i + 1, parcel: task.parcels[i]),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

class _ParcelDetailsCard extends StatelessWidget {
  const _ParcelDetailsCard({required this.index, required this.parcel});

  final int index;
  final DeliveryParcel parcel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Stack(
      children: [
        InkWell(
          borderRadius: AppRadius.borderLg,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ParcelDetailsScreen(parcel: parcel),
            ),
          ),
          child: DeliveryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: AppRadius.borderMd,
                      ),
                      child: const Icon(
                        parcelTileIcon,
                        size: 30,
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            parcel.typeLabel,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (parcel.description.isNotEmpty)
                            Text(
                              parcel.description,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (parcel.isVerified)
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.secondary,
                      ),
                  ],
                ),
                const Divider(height: AppSpacing.lg),
                _Row(label: l10n.parcelItemCount, value: '${parcel.itemCount}'),
                _Row(
                  label: l10n.parcelWeight,
                  value: parcel.weightLabelFor(l10n),
                ),
                _Row(
                  label: l10n.parcelFragile,
                  value: parcel.isFragile ? 'نعم' : 'لا',
                ),
                _Row(
                  label: l10n.parcelChemicals,
                  value: parcel.hasChemicals ? 'نعم' : 'لا',
                ),
              ],
            ),
          ),
        ),
        Positioned(top: 0, left: 0, child: ParcelIndexChip(index: index)),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.start,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
