import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/delivery_chrome.dart';

enum DeliveryLocationKind { pickup, delivery }

/// «الموقع» — used twice in the flow: pickup («عنوان الاستلام» /
/// «التالي») and delivery («عنوان التسليم» / «تسليم الشحنة»).
class LocationScreen extends StatelessWidget {
  const LocationScreen({super.key, required this.task, required this.kind});

  final DeliveryTask task;
  final DeliveryLocationKind kind;

  bool get _isPickup => kind == DeliveryLocationKind.pickup;

  /// The task's real coordinates from the backend (pickup lat/lng or
  /// the delivery-address snapshot) — null when the address carries
  /// none, in which case only the written address is shown.
  LatLng? get _point => task.hasCoordinates
      ? LatLng(task.latitude!, task.longitude!)
      : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DeliveryScaffold(
      title: 'الموقع',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: _isPickup ? 'التالي' : 'تسليم الشحنة',
            height: 52,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'يرجى التأكد من انك في الموقع الصحيح للمتابعة',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      children: [
        if (_point != null)
          DeliveryMapPreview(point: _point!)
        else
          DeliveryCard(
            child: Row(
              children: [
                const Icon(
                  Icons.location_off_outlined,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'لا تتوفر إحداثيات لهذا العنوان — اعتمد على العنوان '
                    'المكتوب أدناه',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        DeliveryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isPickup ? 'عنوان الاستلام' : 'عنوان التسليم',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                task.addressCity,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                task.addressDetails,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
