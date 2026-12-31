import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/copyable_code_row.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/info_icon_button.dart';
import '../../data/datasources/courier_task_store.dart';
import '../../domain/entities/branch_transfer_trip_task.dart';
import '../../domain/repositories/courier_repository.dart';
import '../widgets/delivery_chrome.dart';
import '../widgets/hold_reason_dialog.dart';

/// Read-only summary of a branch-to-branch transfer trip, reopened
/// any time: route, shipment list, and — after the source keeper's
/// handover — the trip code the courier gives the destination
/// warehouse keeper. No stages restart, no self-completion: the
/// trip stays «قيد الإنجاز» until that keeper confirms.
class TransferTripDetailsScreen extends StatefulWidget {
  const TransferTripDetailsScreen({
    super.key,
    required this.trip,
    this.repository,
    this.store,
  });

  final BranchTransferTripTask trip;

  /// Injectable for tests; defaults to the DI-registered
  /// repository when one is registered.
  final CourierRepository? repository;
  final CourierTaskStore? store;

  @override
  State<TransferTripDetailsScreen> createState() =>
      _TransferTripDetailsScreenState();
}

class _TransferTripDetailsScreenState extends State<TransferTripDetailsScreen> {
  late BranchTransferTripTask trip = widget.trip;
  bool _holdBusy = false;

  CourierRepository? get _repository =>
      widget.repository ??
      (sl.isRegistered<CourierRepository>() ? sl<CourierRepository>() : null);

  /// «تعليق»: «لم تُنجز» / «قيد الإنجاز» → «معلقة», optional
  /// reason. Single-press: guarded here and by the button.
  Future<void> _holdTrip() async {
    final repository = _repository;
    if (repository == null || _holdBusy || !trip.canHold) return;
    final reason = await showHoldReasonDialog(context);
    if (reason == null || !mounted) return;
    setState(() => _holdBusy = true);
    final result = await repository.holdTransferTrip(trip.id, reason: reason);
    if (!mounted) return;
    setState(() => _holdBusy = false);
    final failure = result.failureOrNull;
    if (failure != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
      return;
    }
    final updated = result.valueOrNull;
    if (updated != null) {
      setState(() => trip = updated);
      await widget.store?.cacheTransferTrip(updated);
    }
  }

  /// «استئناف»: «معلقة» → its previous status.
  Future<void> _resumeTrip() async {
    final repository = _repository;
    if (repository == null || _holdBusy || !trip.canResume) return;
    setState(() => _holdBusy = true);
    final result = await repository.resumeTransferTrip(trip.id);
    if (!mounted) return;
    setState(() => _holdBusy = false);
    final failure = result.failureOrNull;
    if (failure != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
      return;
    }
    final updated = result.valueOrNull;
    if (updated != null) {
      setState(() => trip = updated);
      await widget.store?.cacheTransferTrip(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    final code = trip.transferCode;
    return Scaffold(
      appBar: const AppScreenHeader(title: 'رحلة نقل بين فرعين'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          DeliveryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        trip.displayTripNumber,
                        style: theme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    InfoIconButton(
                      title: 'حالة الرحلة',
                      body: trip.isDone
                          ? 'منجزة: تم تسليمها لأمين مخزن فرع التسليم.'
                          : trip.isCancelled
                          ? 'ملغاة: أُلغيت هذه الرحلة.'
                          : trip.isOnHold
                          ? 'معلقة: توقفت الرحلة مؤقتاً حتى استئنافها.'
                          : trip.isInProgress
                          ? 'قيد الإنجاز: في طريقها إلى فرع التسليم، '
                                'وتبقى قيد الإنجاز حتى يؤكد أمين مخزن '
                                'فرع التسليم الاستلام.'
                          : 'لم تُنجز: بانتظار تسليم أمين مخزن فرع الإرسال.',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  trip.statusLabel,
                  style: theme.bodyMedium?.copyWith(
                    color: trip.isInProgress || trip.isOnHold
                        ? AppColors.primary
                        : context.colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Divider(height: AppSpacing.lg),
                _Row(label: 'فرع الإرسال', value: trip.sourceBranchName),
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
                if (trip.isOnHold) ...[
                  if (trip.previousStatus != null)
                    _Row(
                      label: 'الحالة قبل التعليق',
                      value: switch (trip.previousStatus) {
                        'in_progress' => 'قيد الإنجاز',
                        'scheduled' => 'لم تُنجز',
                        _ => trip.previousStatus!,
                      },
                    ),
                  if (trip.heldAt != null)
                    _Row(
                      label: 'وقت التعليق',
                      value: _formatDateTime(trip.heldAt!),
                    ),
                  if (trip.holdReason != null)
                    _Row(label: 'سبب التعليق', value: trip.holdReason!),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (trip.isInProgress || (trip.isOnHold && code != null))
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
                  if (code != null) CopyCodeIcon(code: code),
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
                                if (shipment.parcels.isNotEmpty)
                                  Theme(
                                    data: Theme.of(context).copyWith(
                                      dividerColor: Colors.transparent,
                                    ),
                                    child: ExpansionTile(
                                      tilePadding: EdgeInsets.zero,
                                      dense: true,
                                      title: Text(
                                        'الطرود: ${shipment.parcelsLabel}',
                                        style: theme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      children: [
                                        for (var i = 0;
                                            i < shipment.parcels.length;
                                            i++)
                                          Align(
                                            alignment:
                                                AlignmentDirectional.centerStart,
                                            child: Text(
                                              'الطرد ${i + 1}: '
                                              '${shipment.parcels[i].typeLabel} • '
                                              'عدد العناصر: '
                                              '${shipment.parcels[i].itemCount} • '
                                              'الوزن: '
                                              '${shipment.parcels[i].weightKg == null ? 'لم يوزن بعد' : '${shipment.parcels[i].weightKg!.toStringAsFixed(2)} كجم'}',
                                              style: theme.bodySmall,
                                            ),
                                          ),
                                      ],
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
          if (_repository != null && trip.canResume) ...[
            const SizedBox(height: AppSpacing.lg),
            AppButton.turquoise(
              label: 'استئناف',
              height: 52,
              isLoading: _holdBusy,
              onPressed: _holdBusy ? null : _resumeTrip,
            ),
          ] else if (_repository != null && trip.canHold) ...[
            const SizedBox(height: AppSpacing.lg),
            AppButton.secondary(
              label: 'تعليق',
              height: 52,
              isLoading: _holdBusy,
              showBusySpinner: false,
              onPressed: _holdBusy ? null : _holdTrip,
            ),
          ],
        ],
      ),
    );
  }
}

String _formatDateTime(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(time.day)}/${two(time.month)}/${time.year} '
      '${two(time.hour)}:${two(time.minute)}';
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
