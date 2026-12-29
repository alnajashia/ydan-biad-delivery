import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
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
/// The courier has entered the actual weight, so the sender sees
/// the real price now: this screen asks the backend to price that
/// weight (price-preview — weight charge + home-pickup fee =
/// shipment price, plus the delivery price when one exists,
/// default per-kg rate when the route has no price row) without
/// recording anything yet. Confirming with the sender's code then
/// stores exactly this shipment price. A weighed shipment never
/// shows 0: if the preview cannot be calculated the screen says
/// «لم يحسب بعد» in plain Arabic with a retry, and the pickup can
/// still continue. The sender branch likewise stays
/// «لم تُسلَّم بعد» until branch receipt; weighing
/// never assigns it.
class SystemPriceScreen extends StatefulWidget {
  const SystemPriceScreen({
    super.key,
    required this.task,
    required this.totalWeightKg,
    this.parcelWeights,
    this.repository,
  });

  final DeliveryTask task;
  final double totalWeightKg;

  /// Per-parcel weights the courier just entered, sent with the
  /// preview so it prices exactly what verify-pickup records.
  final List<ParcelWeightEntry>? parcelWeights;

  /// Injectable for tests / the flow; used to price the weighed
  /// actual weight before the sender's code.
  final CourierRepository? repository;

  @override
  State<SystemPriceScreen> createState() => _SystemPriceScreenState();
}

class _SystemPriceScreenState extends State<SystemPriceScreen> {
  ShipmentPriceBreakdown? _preview;
  bool _fetching = false;
  bool _previewFailed = false;

  /// The backend already priced this exact recorded weight (e.g.
  /// re-entering the flow) — no preview call needed.
  bool get _alreadyPriced {
    final recorded = widget.task.totalWeightKg;
    return recorded != null &&
        (recorded - widget.totalWeightKg).abs() < 0.005 &&
        calculatePriceBreakdown(widget.task, widget.totalWeightKg).isPriced;
  }

  @override
  void initState() {
    super.initState();
    if (!_alreadyPriced) _loadPreview();
  }

  Future<void> _loadPreview() async {
    final repository = widget.repository;
    if (repository == null) return;
    setState(() {
      _fetching = true;
      _previewFailed = false;
    });
    final result = await repository.pricePreview(
      widget.task,
      widget.totalWeightKg,
      parcelWeights: widget.parcelWeights,
    );
    if (!mounted) return;
    result.fold(
      (_) => setState(() {
        _fetching = false;
        _previewFailed = true;
      }),
      (breakdown) => setState(() {
        _fetching = false;
        _preview = breakdown;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final task = widget.task;
    // A price calculated for a different recorded weight is not
    // the price of the weight just entered: until the preview
    // prices the entered weight it stays «لم يحسب بعد» here
    // (the success screen still shows the backend total as-is).
    final recorded = task.totalWeightKg;
    final staleForEnteredWeight =
        recorded != null && (recorded - widget.totalWeightKg).abs() >= 0.005;
    final breakdown =
        _preview ??
        (staleForEnteredWeight
            ? ShipmentPriceBreakdown(
                senderBranchName: task.senderBranchName,
                receiverBranchName: task.receiverBranchName,
                totalWeightKg: widget.totalWeightKg,
                parcelCount: task.parcelCount,
                shipmentPriceRial: null,
                deliveryPriceRial: (task.deliveryFeeRial ?? 0) > 0
                    ? task.deliveryFeeRial
                    : null,
                totalRial: null,
                homeDeliveryPrepaidBySender: task.homeDeliveryPrepaidBySender,
              )
            : calculatePriceBreakdown(task, widget.totalWeightKg));
    return DeliveryScaffold(
      title: 'سعر النظام',
      header: Text(
        task.displayShipmentNumber,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
      bottom: AppButton(
        label: 'تأكيد',
        height: 52,
        isLoading: _fetching,
        onPressed: _fetching ? null : () => Navigator.of(context).pop(true),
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
        if (_fetching || _previewFailed) ...[
          const SizedBox(height: AppSpacing.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.lg,
              horizontal: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: context.secondaryTint,
              borderRadius: AppRadius.borderLg,
              border: Border.all(color: AppColors.secondary),
            ),
            child: Column(
              children: [
                Text(
                  _fetching
                      ? 'جارٍ حساب السعر من الوزن الذي أدخلته…'
                      : 'لم يحسب السعر بعد — تعذر حسابه الآن من الوزن '
                            'الفعلي (${widget.totalWeightKg.toStringAsFixed(2)} كجم). '
                            'يمكنك إعادة المحاولة، أو المتابعة وسيحسبه '
                            'النظام عند تأكيد الاستلام برمز العميل، '
                            'وسيظهر لك بعدها سعر الشحنة وسعر التوصيل '
                            'والإجمالي كاملاً',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: context.onSecondaryTint,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (_previewFailed && !_fetching) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppButton.secondary(
                    label: 'إعادة حساب السعر',
                    height: 44,
                    onPressed: _loadPreview,
                  ),
                ],
              ],
            ),
          ),
        ],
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
            label: 'فرع الاستلام',
            value: breakdown.senderBranchName ?? 'لم تُسلَّم بعد',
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
          _PriceRow(
            label: 'عدد الطرود',
            value: breakdown.parcelCount > 0
                ? '${breakdown.parcelCount}'
                : 'غير متوفر بعد',
          ),
          const Divider(height: AppSpacing.lg),
          if (breakdown.pricePerKgRial != null &&
              breakdown.pricePerKgRial! > 0 &&
              !breakdown.isFlatIntraCity)
            _PriceRow(
              label: 'سعر الكيلو',
              value: '${formatRial(breakdown.pricePerKgRial!)} ريال',
            ),
          if (breakdown.isFlatIntraCity &&
              (breakdown.flatChargeRial ?? breakdown.weightChargeRial) !=
                  null &&
              (breakdown.flatChargeRial ?? breakdown.weightChargeRial)! > 0)
            _PriceRow(
              label: 'أجرة النقل داخل المدينة',
              value:
                  '${formatRial(breakdown.flatChargeRial ?? breakdown.weightChargeRial!)} ريال',
            )
          else if (breakdown.weightChargeRial != null &&
              breakdown.weightChargeRial! > 0)
            _PriceRow(
              label: 'أجرة الوزن',
              value: '${formatRial(breakdown.weightChargeRial!)} ريال',
            ),
          if (breakdown.pickupFeeRial != null && breakdown.pickupFeeRial! > 0)
            _PriceRow(
              label: 'رسوم الاستلام من المنزل',
              value: '${formatRial(breakdown.pickupFeeRial!)} ريال',
            ),
          _PriceRow(
            label: 'سعر الشحنة',
            value: rialOrPending(breakdown.shipmentPriceRial, 'لم يحسب بعد'),
          ),
          _PriceRow(
            label: 'رسوم التوصيل إلى المنزل',
            value: breakdown.homeDeliveryPrepaidBySender
                ? (breakdown.homeDeliveryPrepaidFeeRial ?? 0) > 0
                      ? '${formatRial(breakdown.homeDeliveryPrepaidFeeRial!)} ريال — مدفوعة من المرسل'
                      : (breakdown.deliveryPriceRial ?? 0) > 0
                      ? '${formatRial(breakdown.deliveryPriceRial!)} ريال — مدفوعة من المرسل'
                      : 'مدفوعة من المرسل'
                : (breakdown.deliveryPriceRial ?? 0) > 0
                ? '${formatRial(breakdown.deliveryPriceRial!)} ريال — يدفعها المستلم عند الاستلام'
                : 'لم يُطلب توصيل للمنزل بعد',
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
