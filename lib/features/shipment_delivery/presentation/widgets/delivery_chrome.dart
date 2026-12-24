import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// The parcel glyph used by every parcel tile in the flow.
const IconData parcelTileIcon = Icons.inventory_2_outlined;

/// Scaffold shared by every ShipmentDelivery screen: themed surface
/// (white in light mode, dark surface at night), centred title, RTL
/// back arrow at the top — exactly as the designs, in both modes.
class DeliveryScaffold extends StatelessWidget {
  const DeliveryScaffold({
    super.key,
    required this.title,
    required this.children,
    this.header,
    this.bottom,
    this.showBack = true,
  });

  final String title;
  final List<Widget> children;
  final Widget? header;
  final Widget? bottom;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    // Night mode applies here like everywhere else (item 32): the
    // scaffold, app bar and cards follow the active theme instead of
    // forcing light surfaces under near-white dark-theme text.
    final surface = context.colors.surface;
    return Scaffold(
      backgroundColor: surface,
      appBar: AppBar(
        backgroundColor: surface,
        foregroundColor: context.colors.onSurface,
        elevation: 0,
        centerTitle: true,
        title: Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        leading: showBack
            ? IconButton(
                icon: Icon(
                  Icons.arrow_forward,
                  color: context.colors.onSurface,
                ),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                children: [
                  if (header != null) ...[
                    header!,
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  ...children,
                ],
              ),
            ),
            if (bottom != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: bottom!,
              ),
          ],
        ),
      ),
    );
  }
}

/// The bordered themed card used across all the delivery designs.
class DeliveryCard extends StatelessWidget {
  const DeliveryCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: context.colors.outline),
      ),
      child: child,
    );
  }
}

/// Small peach circle holding an orange icon (code / contact cards).
class PeachIconCircle extends StatelessWidget {
  const PeachIconCircle({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.primaryTint,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: AppColors.primary, size: 26),
    );
  }
}

/// Read-only OpenStreetMap preview with the orange pin, as in «الموقع».
/// Tapping «عرض الموقع على الخريطة» opens the same map full-screen.
class DeliveryMapPreview extends StatelessWidget {
  const DeliveryMapPreview({super.key, required this.point, this.height = 210});

  final LatLng point;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.borderLg,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: point,
                    initialZoom: 14,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.alnajashia.ydan_biad_delivery',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: point,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.location_on,
                            color: AppColors.primary,
                            size: 44,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: AppSpacing.md,
              child: Center(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: context.colors.surface,
                    foregroundColor: context.isDark
                        ? AppColors.secondary
                        : context.onSecondaryTint,
                    side: const BorderSide(color: AppColors.secondary),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.borderMd,
                    ),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _FullMapScreen(point: point),
                    ),
                  ),
                  child: const Text('عرض الموقع على الخريطة'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullMapScreen extends StatelessWidget {
  const _FullMapScreen({required this.point});

  final LatLng point;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الموقع على الخريطة'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.ltr,
        child: FlutterMap(
          options: MapOptions(initialCenter: point, initialZoom: 15),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.alnajashia.ydan_biad_delivery',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 48,
                  height: 48,
                  child: const Icon(
                    Icons.location_on,
                    color: AppColors.primary,
                    size: 48,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// «01»-style index chip pinned to a parcel card's top corner.
class ParcelIndexChip extends StatelessWidget {
  const ParcelIndexChip({super.key, required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: context.colors.outline),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(AppRadius.lg),
          bottomLeft: Radius.circular(AppRadius.md),
        ),
      ),
      child: Text(
        index.toString().padLeft(2, '0'),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: context.colors.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String formatRial(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
