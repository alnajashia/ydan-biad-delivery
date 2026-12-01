import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/delivery_task.dart';
import '../widgets/delivery_chrome.dart';
import 'location_screen.dart';
import 'parcel_verification_screen.dart';
import 'parcel_weights_screen.dart';
import 'shipment_received_screen.dart';
import 'system_price_screen.dart';

/// «تفاصيل طلب التسليم» — the courier's home screen and the hub of the
/// ShipmentDelivery flow:
///
/// verify parcels ←→ this screen → start mission → pickup location →
/// weights → system price → received success → delivery location →
/// delivered (back here, marked done).
class DeliveryTaskDetailsScreen extends StatefulWidget {
  const DeliveryTaskDetailsScreen({super.key, this.task = DeliveryTask.sample});

  final DeliveryTask task;

  @override
  State<DeliveryTaskDetailsScreen> createState() =>
      _DeliveryTaskDetailsScreenState();
}

class _DeliveryTaskDetailsScreenState
    extends State<DeliveryTaskDetailsScreen> {
  Set<int> _verified = {};
  bool _delivered = false;

  bool get _allVerified => _verified.length == widget.task.parcels.length;

  Future<void> _openVerification() async {
    final result = await Navigator.of(context).push<Set<int>>(
      MaterialPageRoute(
        builder: (_) => ParcelVerificationScreen(
          task: widget.task,
          initiallyVerified: _verified,
        ),
      ),
    );
    if (result != null && mounted) setState(() => _verified = result);
  }

  Future<void> _startMission() async {
    final nav = Navigator.of(context);
    final toWeights = await nav.push<bool>(
      MaterialPageRoute(
        builder: (_) => LocationScreen(
          task: widget.task,
          kind: DeliveryLocationKind.pickup,
        ),
      ),
    );
    if (toWeights != true || !mounted) return;

    final totalWeight = await nav.push<double>(
      MaterialPageRoute(
        builder: (_) => ParcelWeightsScreen(task: widget.task),
      ),
    );
    if (totalWeight == null || !mounted) return;

    final confirmed = await nav.push<bool>(
      MaterialPageRoute(
        builder: (_) => SystemPriceScreen(
          task: widget.task,
          totalWeightKg: totalWeight,
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    final received = await nav.push<bool>(
      MaterialPageRoute(
        builder: (_) => ShipmentReceivedScreen(
          task: widget.task,
          totalWeightKg: totalWeight,
        ),
      ),
    );
    if (received != true || !mounted) return;

    final deliveredNow = await nav.push<bool>(
      MaterialPageRoute(
        builder: (_) => LocationScreen(
          task: widget.task,
          kind: DeliveryLocationKind.delivery,
        ),
      ),
    );
    if (deliveredNow == true && mounted) {
      setState(() => _delivered = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final task = widget.task;
    return DeliveryScaffold(
      title: 'تفاصيل طلب التسليم',
      showBack: false,
      header: Column(
        children: [
          Text(
            '#${task.id}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.secondaryLight,
              borderRadius: AppRadius.borderMd,
            ),
            child: Text(
              _delivered ? 'تم التسليم' : 'بانتظار التسليم',
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppColors.secondaryTextOnLight,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'يجب التحقق من تواجد جميع الطرود',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: _delivered ? 'تم تسليم الشحنة' : 'بدء مهمة التوصيل',
            height: 52,
            onPressed: (_allVerified && !_delivered) ? _startMission : null,
          ),
        ],
      ),
      children: [
        // Branch pickup confirmation code
        DeliveryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const PeachIconCircle(icon: Icons.key_outlined),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'رمز تأكيد الاستلام من الفرع',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          task.branchConfirmationCode,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.copy_outlined,
                      color: AppColors.primary,
                    ),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: task.branchConfirmationCode),
                      );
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
              const Divider(height: AppSpacing.xl),
              Text(
                'اعط هذا الرمز لموظف الفرع عند استلام الشحنة منه للتأكيد '
                'انك قمت باستلام الشحنة',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // Recipient
        DeliveryCard(
          child: Row(
            children: [
              const PeachIconCircle(icon: Icons.person_outline),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.recipientName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(task.recipientPhone, style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
              const Icon(Icons.phone_in_talk_outlined, color: AppColors.primary),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // Delivery address
        DeliveryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'عنوان التسليم',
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
              const SizedBox(height: AppSpacing.md),
              InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LocationScreen(
                      task: task,
                      kind: DeliveryLocationKind.delivery,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'عرض على الخريطة',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // Delivery time
        DeliveryCard(
          child: Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                color: AppColors.primary,
                size: 30,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'موعد التسليم',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(task.deliveryDateLabel),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(task.deliveryTimeLabel),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // Parcels — opens verification
        InkWell(
          onTap: _delivered ? null : _openVerification,
          borderRadius: AppRadius.borderLg,
          child: DeliveryCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تفاصيل الطرود',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        task.parcelsSummaryLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_allVerified)
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.secondary,
                    ),
                    child: const Icon(Icons.check, color: AppColors.white),
                  )
                else
                  const Icon(
                    Icons.arrow_back_ios_new,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
