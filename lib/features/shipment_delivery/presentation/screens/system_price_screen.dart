import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/entities/shipment_price_breakdown.dart';
import '../../domain/repositories/courier_repository.dart';
import '../widgets/delivery_chrome.dart';

/// «سعر النظام» — سعر الشحنة + سعر التوصيل + الإجمالي, exactly as
/// the backend calculated them from the ACTUAL weight.
///
/// Pre-receipt model: the backend calculates the shipment price
/// when pickup is confirmed with the sender's code (the entered
/// weight is sent as `actual_weight`), so before that confirmation
/// this screen re-fetches the task and, while the price is still
/// pending, says «لم يحسب بعد» in plain Arabic instead of showing
/// an invented 0. After confirmation the same breakdown, with the
/// real numbers, is on the «استلام الشحنة» screen. The sender
/// branch likewise stays «لم تصل إلى فرع الإرسال بعد» until branch
/// receipt; weighing never assigns it.
class SystemPriceScreen extends StatefulWidget {
  const SystemPriceScreen({
    super.key,
    required this.task,
    required this.totalWeightKg,
    this.repository,
  });

  final DeliveryTask task;
  final double totalWeightKg;

  /// Injectable for tests / the flow; when present the task is
  /// re-fetched so a price the backend already calculated (e.g. a
  /// corrected weight) is shown fresh.
  final CourierRepository? repository;

  @override
  State<SystemPriceScreen> createState() => _SystemPriceScreenState();
}

class _SystemPriceScreenState extends State<SystemPriceScreen> {
  late DeliveryTask _task = widget.task;
  bool _fetching = false;

  @override
  void initState() {
    super.initState();
    _fetchFresh();
  }

  Future<void> _fetchFresh() async {
    final repository = widget.repository;
    if (repository == null) return;
    setState(() => _fetching = true);
    final result = await repository.task(widget.task.id);
    if (!mounted) return;
    setState(() {
      _fetching = false;
      final fresh = result.valueOrNull;
      if (fresh != null) _task = fresh;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final breakdown = calculatePriceBreakdown(_task, widget.totalWeightKg);
    return DeliveryScaffold(
      title: 'سعر النظام',
      header: Text(
        _task.displayShipmentNumber,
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
        if (_fetching)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.md),
            child: LinearProgressIndicator(),
          ),
        PriceBreakdownCard(breakdown: breakdown),
        const SizedBox(height: AppSpacing.lg),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.lg,
            horizontal: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.secondaryLight,
            borderRadius: AppRadius.borderLg,
            border: Border.all(color: AppColors.secondary),
          ),
          child: Text(
            breakdown.isPriced
                ? 'سيظهر هذا السعر للعميل على التطبيق'
                : 'لم يحسب السعر بعد — سيحسبه النظام من الوزن الفعلي '
                      '(${widget.totalWeightKg.toStringAsFixed(2)} كجم) '
                      'عند تأكيد الاستلام برمز العميل، وسيظهر لك بعدها '
                      'سعر الشحنة وسعر التوصيل والإجمالي كاملاً',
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

/// Branch rows + سعر الشحنة / سعر التوصيل / الإجمالي, shared by
/// the system price screen and the pickup-success screen. Pending
/// values are plain Arabic, never 0.
class PriceBreakdownCard extends StatelessWidget {
  const PriceBreakdownCard({super.key, required this.breakdown});

  final ShipmentPriceBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String rialOrPending(int? value, String pending) =>
        value == null ? pending : '${formatRial(value)} ريال';
    return DeliveryCard(
      child: Column(
        children: [
          _PriceRow(
            label: 'فرع الإرسال',
            value: breakdown.senderBranchName ?? 'لم تصل إلى فرع الإرسال بعد',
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
          const Divider(height: AppSpacing.lg),
          _PriceRow(
            label: 'سعر الشحنة',
            value: rialOrPending(breakdown.shipmentPriceRial, 'لم يحسب بعد'),
          ),
          _PriceRow(
            label: 'سعر التوصيل',
            value: rialOrPending(
              breakdown.deliveryPriceRial,
              'لم يُطلب توصيل للمنزل بعد',
            ),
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
                rialOrPending(breakdown.totalRial, 'لم يحسب بعد'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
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
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
