import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/contact_actions.dart';
import '../widgets/delivery_chrome.dart';

enum DeliveryLocationKind { pickup, delivery }

/// «الموقع» — used twice in the flow: pickup («عنوان الاستلام» /
/// «التالي») and delivery («عنوان التسليم» / «تسليم الشحنة»).
///
/// With real coordinates the sender's/recipient's point is pinned
/// on the map here, exactly as the previous page promised. Without
/// coordinates the written address is shown AND can be opened on
/// the map by its text — the same place the previous page's
/// «عرض على الخريطة» reaches — instead of a dead-end «لا تتوفر
/// إحداثيات» card (item 33). Coordinates are never fabricated.
class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key, required this.task, required this.kind});

  final DeliveryTask task;
  final DeliveryLocationKind kind;

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  bool _openingMap = false;

  bool get _isPickup => widget.kind == DeliveryLocationKind.pickup;

  /// The task's real coordinates from the backend (pickup lat/lng —
  /// including the sender's saved-address point when the shipment
  /// itself carries none — or the delivery-address snapshot).
  LatLng? get _point => widget.task.hasCoordinates
      ? LatLng(widget.task.latitude!, widget.task.longitude!)
      : null;

  String get _addressQuery =>
      '${widget.task.addressCity} ${widget.task.addressDetails}'.trim();

  Future<void> _openAddressOnMap() async {
    if (_openingMap) return;
    setState(() => _openingMap = true);
    try {
      await openOnGoogleMaps(
        context,
        latitude: widget.task.latitude,
        longitude: widget.task.longitude,
        addressQuery: _addressQuery,
        label: widget.task.contactName,
      );
    } finally {
      if (mounted) setState(() => _openingMap = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final task = widget.task;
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
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
      children: [
        if (_point != null)
          DeliveryMapPreview(point: _point!)
        else
          DeliveryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.location_off_outlined,
                      color: context.colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        _addressQuery.isEmpty
                            ? 'لا يوجد موقع محدد لهذا العنوان بعد — '
                                  'اتصل بالعميل لمعرفة مكانه'
                            : 'لم يحدد العميل نقطة على الخريطة — '
                                  'يمكنك عرض عنوانه المكتوب على الخريطة',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_addressQuery.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openingMap ? null : _openAddressOnMap,
                      icon: _openingMap
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.map_outlined, size: 20),
                      label: const Text('عرض العنوان على الخريطة'),
                    ),
                  ),
                ],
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
              if (task.addressCity.isNotEmpty)
                Text(
                  task.addressCity,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (task.addressDetails.isNotEmpty)
                Text(
                  task.addressDetails,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              if (task.addressCity.isEmpty && task.addressDetails.isEmpty)
                Text(
                  'العنوان غير مكتوب — اتصل بالعميل لمعرفة مكانه',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
