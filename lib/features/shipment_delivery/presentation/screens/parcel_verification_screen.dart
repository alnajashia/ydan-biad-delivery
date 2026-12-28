import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/delivery_chrome.dart';

/// «التحقق من الطرود» — the courier ticks every declared parcel.
/// Returns the set of verified parcel ids when «تم التحقق» is pressed.
class ParcelVerificationScreen extends StatefulWidget {
  const ParcelVerificationScreen({
    super.key,
    required this.task,
    required this.initiallyVerified,
  });

  final DeliveryTask task;
  final Set<int> initiallyVerified;

  @override
  State<ParcelVerificationScreen> createState() =>
      _ParcelVerificationScreenState();
}

class _ParcelVerificationScreenState extends State<ParcelVerificationScreen> {
  late final Set<int> _verified = {...widget.initiallyVerified};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = widget.task.parcels.length;
    final done = _verified.length;
    return DeliveryScaffold(
      title: 'التحقق من الطرود',
      header: Column(
        children: [
          Text(
            widget.task.displayShipmentNumber,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'تم التحقق من $done من $total',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadius.borderPill,
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 10,
              backgroundColor: context.colors.surfaceContainerLow,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'يرجى التحقق من جميع الطرود المعلنة',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
      bottom: AppButton(
        label: 'تم التحقق',
        height: 52,
        // No parcels = nothing to verify; never a silent pass.
        onPressed: total > 0 && done == total
            ? () => Navigator.of(context).pop(_verified)
            : null,
      ),
      children: [
        if (total == 0)
          DeliveryCard(
            child: Text(
              'لا توجد طرود مسجلة على هذه الشحنة بعد، لذلك لا يمكن '
              'التحقق من الطرود. حدّث الصفحة، وإن استمرت المشكلة '
              'تواصل مع إدارة الفرع قبل تأكيد الاستلام.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        for (var i = 0; i < widget.task.parcels.length; i++) ...[
          _ParcelVerifyCard(
            index: i + 1,
            parcel: widget.task.parcels[i],
            verified: _verified.contains(widget.task.parcels[i].id),
            onToggle: () => setState(() {
              final id = widget.task.parcels[i].id;
              if (!_verified.add(id)) _verified.remove(id);
            }),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _ParcelVerifyCard extends StatelessWidget {
  const _ParcelVerifyCard({
    required this.index,
    required this.parcel,
    required this.verified,
    required this.onToggle,
  });

  final int index;
  final DeliveryParcel parcel;
  final bool verified;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        DeliveryCard(
          child: Row(
            children: [
              GestureDetector(
                onTap: onToggle,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: verified
                        ? AppColors.secondary
                        : context.colors.onSurface,
                  ),
                  child: Icon(
                    Icons.check,
                    color: verified ? AppColors.white : context.colors.surface,
                  ),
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
                    Text(
                      parcel.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                    // The parcel's real weight, or «لم يوزن بعد»
                    // while it has not been weighed — never silent.
                    Text(
                      'الوزن: ${parcel.weightKg == null ? 'لم يوزن بعد' : '${parcel.weightKg!.toStringAsFixed(2)} كجم'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: verified
                      ? AppColors.secondary
                      : context.colors.surfaceContainerLow,
                  borderRadius: AppRadius.borderMd,
                ),
                child: Icon(
                  parcelTileIcon,
                  size: 40,
                  color: verified ? AppColors.white : context.colors.onSurface,
                ),
              ),
            ],
          ),
        ),
        Positioned(top: 0, left: 0, child: ParcelIndexChip(index: index)),
      ],
    );
  }
}
