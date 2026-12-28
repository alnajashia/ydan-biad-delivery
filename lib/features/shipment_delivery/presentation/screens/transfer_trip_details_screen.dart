import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/branch_transfer_trip_task.dart';
import '../widgets/delivery_chrome.dart';

/// Read-only summary of a branch-to-branch transfer trip, reopened
/// any time: route, shipment list, and — after the source keeper's
/// handover — the trip code the courier gives the destination
/// warehouse keeper. No stages restart, no self-completion: the
/// trip stays «قيد الإنجاز» until that keeper confirms.
class TransferTripDetailsScreen extends StatelessWidget {
  const TransferTripDetailsScreen({super.key, required this.trip});

  final BranchTransferTripTask trip;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    final code = trip.transferCode;
    return Scaffold(
      appBar: AppBar(
        title: const Text('رحلة نقل بين فرعين'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          DeliveryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.displayTripNumber,
                  style: theme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  trip.isDone
                      ? 'منجزة — تم تسليمها لأمين مخزن فرع التسليم'
                      : trip.isCancelled
                      ? 'ملغاة — أُلغيت هذه الرحلة'
                      : trip.isInProgress
                      ? 'قيد الإنجاز — في طريقها إلى فرع التسليم'
                      : 'غير منجزة — بانتظار تسليم أمين مخزن فرع الاستلام',
                  style: theme.bodyMedium?.copyWith(
                    color: trip.isInProgress
                        ? AppColors.primary
                        : context.colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Divider(height: AppSpacing.lg),
                _Row(label: 'فرع الاستلام', value: trip.sourceBranchName),
                if (trip.sourceBranchAddress != null)
                  _Row(label: 'عنوانه', value: trip.sourceBranchAddress!),
                _Row(label: 'فرع التسليم', value: trip.destinationBranchName),
                if (trip.destinationBranchAddress != null)
                  _Row(label: 'عنوانه', value: trip.destinationBranchAddress!),
                _Row(label: 'عدد الشحنات', value: '${trip.shipmentCount}'),
                _Row(
                  label: 'إجمالي الطرود والوزن',
                  value: '${trip.totalParcelsLabel} · ${trip.totalWeightLabel}',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (trip.isInProgress)
            DeliveryCard(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: context.secondaryTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.key_outlined,
                      color: context.onSecondaryTint,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'رمز الرحلة الذي تعطيه لأمين مخزن فرع التسليم',
                          style: theme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (code != null)
                          Text(
                            code,
                            style: theme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                            ),
                          )
                        else
                          Text(
                            'الرمز غير متوفر الآن — حدّث الصفحة أو تحقق من الاتصال',
                            style: theme.bodyMedium?.copyWith(
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (code != null)
                    IconButton(
                      icon: const Icon(
                        Icons.copy_outlined,
                        color: AppColors.secondary,
                      ),
                      tooltip: 'نسخ الرمز',
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: code));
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
            ),
          if (trip.destinationBranchPhone != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              icon: const Icon(Icons.call_outlined),
              label: const Text('الاتصال بفرع التسليم'),
              onPressed: () => launchUrl(
                Uri(scheme: 'tel', path: trip.destinationBranchPhone),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          DeliveryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'شحنات الرحلة',
                  style: theme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Divider(height: AppSpacing.lg),
                if (trip.shipments.isEmpty)
                  Text(
                    'لا توجد شحنات مسجلة في هذه الرحلة بعد',
                    style: theme.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  )
                else
                  for (final shipment in trip.shipments)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  shipment.trackingNumber,
                                  style: theme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (shipment.recipientName != null)
                                  Text(
                                    'المستلم: ${shipment.recipientName}',
                                    style: theme.bodySmall?.copyWith(
                                      color: context.colors.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          // Weight (2 decimals) and parcel count are
                          // always shown — «لم يوزن بعد» instead of
                          // a silent omission.
                          Text(
                            '${shipment.parcelsLabel} · '
                            '${shipment.weightLabel}',
                            style: theme.bodySmall?.copyWith(
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
