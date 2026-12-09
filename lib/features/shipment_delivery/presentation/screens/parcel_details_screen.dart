import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/delivery_chrome.dart';

/// One parcel's full details, opened by tapping its row in the task
/// details (برومبت الموصّل: «الضغط على طرد يعرض تفاصيله»).
class ParcelDetailsScreen extends StatelessWidget {
  const ParcelDetailsScreen({super.key, required this.parcel});

  final DeliveryParcel parcel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DeliveryScaffold(
      title: l10n.parcelDetailsTitle,
      header: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: AppRadius.borderMd,
            ),
            child: const Icon(
              parcelTileIcon,
              size: 40,
              color: Colors.white,
            ),
          ),
        ],
      ),
      children: [
        DeliveryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Row(label: l10n.parcelTypeLabel, value: parcel.typeLabel),
              if (parcel.description.isNotEmpty)
                _Row(
                  label: l10n.parcelDescription,
                  value: parcel.description,
                ),
              _Row(
                label: l10n.parcelItemCount,
                value: '${parcel.itemCount}',
              ),
              _Row(
                label: l10n.parcelWeight,
                value: l10n.kgValue(parcel.weightKg.toStringAsFixed(2)),
              ),
              _Row(
                label: l10n.parcelFragile,
                value: parcel.isFragile ? '✓' : '—',
              ),
              _Row(
                label: l10n.parcelChemicals,
                value: parcel.hasChemicals ? '✓' : '—',
              ),
            ],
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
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
