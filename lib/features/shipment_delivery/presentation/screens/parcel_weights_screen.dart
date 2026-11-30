import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/delivery_chrome.dart';

/// «اوزان الطرود» — weigh every parcel and type its real weight.
/// Returns the total weight (kg) when «تم ادخال الاوزان» is pressed.
class ParcelWeightsScreen extends StatefulWidget {
  const ParcelWeightsScreen({super.key, required this.task});

  final DeliveryTask task;

  @override
  State<ParcelWeightsScreen> createState() => _ParcelWeightsScreenState();
}

class _ParcelWeightsScreenState extends State<ParcelWeightsScreen> {
  late final List<TextEditingController> _controllers = [
    for (final p in widget.task.parcels)
      TextEditingController(text: _trim(p.initialWeightKg)),
  ];

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(1) : v.toString();

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  double get _total => _controllers.fold(
        0,
        (sum, c) => sum + (double.tryParse(c.text.trim()) ?? 0),
      );

  bool get _allFilled =>
      _controllers.every((c) => (double.tryParse(c.text.trim()) ?? 0) > 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DeliveryScaffold(
      title: 'اوزان الطرود',
      header: Column(
        children: [
          Text(
            '#${widget.task.id}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const Divider(height: AppSpacing.xxl),
          Text(
            'قم بوزن كل طرد وادخال الوزن الفعلي',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      bottom: AppButton(
        label: 'تم ادخال الاوزان',
        height: 52,
        onPressed: _allFilled ? () => Navigator.of(context).pop(_total) : null,
      ),
      children: [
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
                            RegExp(r'[0-9.]'),
                          ),
                        ],
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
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
                              color: AppColors.textSecondary,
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
              Positioned(
                top: 0,
                left: 0,
                child: ParcelIndexChip(index: widget.task.parcels[i].id),
              ),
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
              const SizedBox(height: AppSpacing.sm),
              _SummaryRow(
                label: 'الوزن الاجمالي',
                value: '${_total.toStringAsFixed(2)} كجم',
              ),
            ],
          ),
        ),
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
