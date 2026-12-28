import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/delivery_chrome.dart';

/// «اوزان الطرود» — weigh every parcel and type its real weight.
/// Parcels that have not been weighed yet start EMPTY («لم يوزن
/// بعد») — no fabricated 0/1 kg is prefilled. Returns every
/// parcel's weight ([ParcelWeightsResult]); the pickup flow sends
/// them to the backend as `parcel_weights` (plus their total as
/// `actual_weight`) with price-preview and verify-pickup, so each
/// parcel's recorded weight is the one the courier weighed.
class ParcelWeightsScreen extends StatefulWidget {
  const ParcelWeightsScreen({super.key, required this.task});

  final DeliveryTask task;

  @override
  State<ParcelWeightsScreen> createState() => _ParcelWeightsScreenState();
}

class _ParcelWeightsScreenState extends State<ParcelWeightsScreen> {
  late final List<TextEditingController> _controllers = [
    for (final p in widget.task.parcels)
      TextEditingController(
        text: p.initialWeightKg == null ? '' : _trim(p.initialWeightKg!),
      ),
  ];

  bool _submitted = false;

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(1) : v.toString();

  /// Parses a typed weight, accepting Arabic-Indic digits and a
  /// comma decimal separator as well as plain ASCII.
  static double? _parse(String raw) {
    var text = raw.trim().replaceAll(',', '.').replaceAll('٫', '.');
    text = text.replaceAllMapped(
      RegExp(r'[٠-٩]'),
      (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m.group(0)!)}',
    );
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  /// Each entered weight rounded to the stored 2 decimals, so
  /// the total shown/sent is exactly the sum the backend records.
  List<double?> get _weights => [
    for (final c in _controllers)
      _parse(c.text) == null ? null : (_parse(c.text)! * 100).round() / 100,
  ];

  double get _total => _weights.fold(0, (sum, w) => sum + (w ?? 0));

  bool get _allFilled =>
      _controllers.isNotEmpty &&
      _weights.every((w) => w != null && w > 0 && w <= 5000);

  /// Backend accepts a total actual weight of 0.01–50000 kg.
  bool get _totalInRange => _total >= 0.01 && _total <= 50000;

  bool get _canSubmit => _allFilled && _totalInRange && !_submitted;

  String? get _error {
    if (_controllers.any(
      (c) => c.text.trim().isNotEmpty && (_parse(c.text) ?? 0) <= 0,
    )) {
      return 'أدخل وزنًا صحيحًا أكبر من صفر لكل طرد، مثال: 2.5';
    }
    if (_weights.any((w) => w != null && w > 5000)) {
      return 'وزن أحد الطرود كبير جدًا، راجع الوزن المدخل ثم حاول مرة أخرى';
    }
    if (_allFilled && !_totalInRange) {
      return 'الوزن الإجمالي كبير جدًا، راجع الأوزان المدخلة ثم حاول مرة أخرى';
    }
    return null;
  }

  void _submit() {
    if (!_canSubmit) return;
    _submitted = true;
    Navigator.of(context).pop(
      ParcelWeightsResult(
        entries: [
          for (var i = 0; i < widget.task.parcels.length; i++)
            ParcelWeightEntry(
              parcelId: widget.task.parcels[i].id,
              weightKg: _weights[i]!,
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DeliveryScaffold(
      title: 'اوزان الطرود',
      header: Column(
        children: [
          Text(
            widget.task.displayShipmentNumber,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const Divider(height: AppSpacing.xxl),
          Text(
            'قم بوزن كل طرد وادخال الوزن الفعلي',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
      // Grey/disabled until every parcel has a real weight.
      bottom: AppButton(
        label: 'تم ادخال الاوزان',
        height: 52,
        onPressed: _canSubmit ? _submit : null,
      ),
      children: [
        if (widget.task.parcels.isEmpty)
          DeliveryCard(
            child: Text(
              'لا توجد طرود مسجلة على هذه الشحنة بعد، لذلك لا يمكن '
              'إدخال أوزان الطرود. حدّث الصفحة، وإن استمرت المشكلة '
              'تواصل مع إدارة الفرع قبل تأكيد الاستلام.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        for (var i = 0; i < widget.task.parcels.length; i++) ...[
          Stack(
            children: [
              DeliveryCard(
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: TextField(
                        controller: _controllers[i],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9٠-٩.,٫]'),
                          ),
                        ],
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'لم يوزن بعد',
                          suffixText: 'كجم',
                          border: OutlineInputBorder(
                            borderRadius: AppRadius.borderMd,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                            horizontal: AppSpacing.sm,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.task.parcels[i].typeLabel,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            widget.task.parcels[i].description,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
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
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(top: 0, left: 0, child: ParcelIndexChip(index: i + 1)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        DeliveryCard(
          child: Column(
            children: [
              _SummaryRow(
                label: 'اجمالي الطرود',
                value: '${widget.task.parcels.length}',
              ),
              // Every parcel's entered weight in the summary, so
              // what is sent per parcel is exactly what is shown.
              for (var i = 0; i < widget.task.parcels.length; i++) ...[
                const SizedBox(height: AppSpacing.sm),
                _SummaryRow(
                  label: 'الطرد ${i + 1} (${widget.task.parcels[i].typeLabel})',
                  value: _weights[i] == null || _weights[i]! <= 0
                      ? 'لم يوزن بعد'
                      : '${_weights[i]!.toStringAsFixed(2)} كجم',
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              _SummaryRow(
                label: 'الوزن الاجمالي',
                value: _allFilled
                    ? '${_total.toStringAsFixed(2)} كجم'
                    : 'لم يوزن بعد',
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'سيُحسب سعر الشحنة من هذا الوزن الفعلي بعد تأكيد '
                'الاستلام، وسيظهر لك سعر الشحنة وسعر التوصيل '
                'والإجمالي كاملاً',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            _error!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(value, style: theme.textTheme.titleSmall),
      ],
    );
  }
}
