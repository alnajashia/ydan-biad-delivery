import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/reference/reference_data.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/courier_shell_scope.dart';
import '../../../../core/widgets/info_icon_button.dart';
import '../../data/datasources/courier_task_store.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/repositories/courier_repository.dart';
import '../widgets/contact_actions.dart';
import '../widgets/delivery_chrome.dart';
import '../widgets/hold_reason_dialog.dart';
import 'location_screen.dart';
import 'parcel_details_screen.dart';
import 'parcels_details_screen.dart';
import 'parcel_verification_screen.dart';
import 'parcel_weights_screen.dart';
import 'shipment_received_screen.dart';
import 'system_price_screen.dart';
import 'verification_code_screen.dart';

/// Task detail — loaded fresh from GET /courier/tasks/{id} so the
/// parcels, schedule and branches are the server's, not the list's.
///
/// Pickup: «بدء مهمة الاستلام» marks the task «قيد الإنجاز» then
/// runs location → parcel verification → weights → system price →
/// sender code → success (the branch code is the SAME pickup code).
/// Delivery: «بدء مهمة التوصيل» runs location → start-delivery →
/// recipient code → success.
class DeliveryTaskDetailsScreen extends StatefulWidget {
  const DeliveryTaskDetailsScreen({
    super.key,
    required this.task,
    this.repository,
    this.store,
  });

  /// The task as shown in the list (seed while the detail loads).
  final DeliveryTask task;

  /// Injectable for tests; defaults to the DI-registered repository.
  final CourierRepository? repository;

  /// Injectable for tests; defaults to the DI-registered store.
  /// When null, task-state changes are not recorded locally.
  final CourierTaskStore? store;

  @override
  State<DeliveryTaskDetailsScreen> createState() =>
      _DeliveryTaskDetailsScreenState();
}

class _DeliveryTaskDetailsScreenState extends State<DeliveryTaskDetailsScreen> {
  late final CourierRepository _repository =
      widget.repository ?? sl<CourierRepository>();
  late final CourierTaskStore? _store =
      widget.store ??
      (sl.isRegistered<CourierTaskStore>() ? sl<CourierTaskStore>() : null);
  late DeliveryTask _task = widget.task;
  bool _loading = true;
  String? _error;
  bool _busy = false;
  bool _holdBusy = false;
  bool _opening = false;
  Set<int> _verifiedIds = {};

  @override
  void initState() {
    super.initState();
    _seedVerified(widget.task);
    _loadDetail();
  }

  void _seedVerified(DeliveryTask task) {
    _verifiedIds = {
      for (final parcel in task.parcels)
        if (parcel.isVerified) parcel.id,
    };
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await _repository.task(widget.task.id);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        // Offline: the task as last seen (list/cache seed) stays
        // readable; only a real refusal replaces it with an error.
        _error = failure is NetworkFailure ? null : failure.message;
      }),
      (task) {
        // A detail response that predates weighing (started
        // before verify-pickup, landed after) must not overwrite
        // the weighed copy already on screen/cache: whichever
        // copy is newer wins, filled from the other.
        final merged = _task.isNewerThan(task)
            ? _task.withFallbackFrom(task)
            : task.withFallbackFrom(_task);
        // Keep the on-device copy in step, so home/list show the
        // same weight/price as these details.
        _store?.cacheTasks([merged]);
        setState(() {
          _task = merged;
          _seedVerified(merged);
          _loading = false;
        });
      },
    );
  }

  bool get _allVerified =>
      _task.parcels.isNotEmpty && _verifiedIds.length >= _task.parcels.length;

  /// «تفاصيل الطرود» opens the parcels' details themselves —
  /// read-only (item 34), never the verification checklist.
  Future<void> _openParcelsDetails() async {
    if (_opening) return;
    _opening = true;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ParcelsDetailsScreen(task: _task)),
    );
    _opening = false;
  }

  Future<void> _openVerification() async {
    if (_opening) return;
    _opening = true;
    final verified = await Navigator.of(context).push<Set<int>>(
      MaterialPageRoute(
        builder: (_) => ParcelVerificationScreen(
          task: _task,
          initiallyVerified: _verifiedIds,
        ),
      ),
    );
    _opening = false;
    if (verified != null && mounted) {
      setState(() => _verifiedIds = verified);
    }
  }

  Future<void> _startPickupFlow() async {
    final task = _task;
    // «بدء مهمة الاستلام»: لم تُنجز → قيد الإنجاز (local record;
    // the backend has no task-state field).
    await _store?.markInProgress(task.id);
    if (!mounted) return;
    setState(() {});

    final located = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LocationScreen(task: task, kind: DeliveryLocationKind.pickup),
      ),
    );
    if (located != true || !mounted) return;

    final verified = await Navigator.of(context).push<Set<int>>(
      MaterialPageRoute(
        builder: (_) => ParcelVerificationScreen(
          task: task,
          initiallyVerified: _verifiedIds,
        ),
      ),
    );
    if (verified == null || !mounted) return;
    setState(() => _verifiedIds = verified);

    final weights = await Navigator.of(context).push<ParcelWeightsResult>(
      MaterialPageRoute(builder: (_) => ParcelWeightsScreen(task: task)),
    );
    if (weights == null || !mounted) return;
    final totalWeight = weights.totalWeightKg;

    final priced = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SystemPriceScreen(
          task: task,
          totalWeightKg: totalWeight,
          parcelWeights: weights.entries,
          repository: _repository,
        ),
      ),
    );
    if (priced != true || !mounted) return;

    String? branchCode;
    DeliveryTask? updatedTask;
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VerificationCodeScreen(
          task: task,
          isPickup: true,
          onSubmit: (code) async {
            // Send the total weight the courier actually weighed;
            // the backend records it and calculates the price from
            // it. It does NOT assign a sender branch.
            final result = await _repository.verifyPickup(
              task.id,
              code,
              actualWeightKg: totalWeight,
              parcelWeights: weights.entries,
            );
            final failure = result.failureOrNull;
            if (failure != null) return failure.message;
            // Phase 8: the branch code IS the pickup code the sender
            // gave the courier — no BR- prefix, no new code.
            branchCode = result.valueOrNull?.branchConfirmationCode;
            // The response shipment lacks sender/branches/address;
            // fill them from the task the courier already had so
            // the weighed copy cached for home/list keeps the
            // sender and route next to the new weight/price.
            updatedTask = result.valueOrNull?.task.withFallbackFrom(task);
            // Keep the branch code on the cached task so
            // reopening the shipment shows it in the summary.
            if (updatedTask != null && (branchCode?.isNotEmpty ?? false)) {
              updatedTask = DeliveryTask.fromJson({
                ...updatedTask!.toJson(),
                'branch_confirmation_code': branchCode,
              });
            }
            if (updatedTask != null && mounted) {
              setState(() => _task = updatedTask!);
            }
            // Custody, not done: «قيد الإنجاز» until the branch
            // employee confirms receipt with this code.
            await _store?.markInProgress(task.id);
            if (updatedTask != null) {
              await _store?.cacheTasks([updatedTask!]);
            }
            return null;
          },
          successBuilder: (_) => ShipmentReceivedScreen(
            // The server's updated shipment (real weight/price,
            // sender branch still pending), not the stale task.
            task: updatedTask ?? task,
            totalWeightKg: totalWeight,
            branchConfirmationCode: branchCode ?? '',
          ),
        ),
      ),
    );
    if (done == true && mounted) {
      await _store?.markInProgress(task.id);
      if (updatedTask != null) {
        await _store?.cacheTasks([updatedTask!]);
      }
      if (mounted) _finishToHome();
    }
  }

  /// «تعليق»: «لم تُنجز» / «قيد الإنجاز» → «معلقة», optional
  /// reason. Single-press: guarded here and by the button.
  Future<void> _holdTask() async {
    if (_holdBusy || !_task.canHold) return;
    final reason = await showHoldReasonDialog(context);
    if (reason == null || !mounted) return;
    setState(() => _holdBusy = true);
    final result = await _repository.holdTask(_task.id, reason: reason);
    if (!mounted) return;
    setState(() => _holdBusy = false);
    final failure = result.failureOrNull;
    if (failure != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
      return;
    }
    final updated = result.valueOrNull?.withFallbackFrom(_task);
    if (updated != null) {
      setState(() => _task = updated);
      await _store?.cacheTasks([updated]);
    }
  }

  /// «استئناف»: «معلقة» → its previous status.
  Future<void> _resumeTask() async {
    if (_holdBusy || !_task.canResume) return;
    setState(() => _holdBusy = true);
    final result = await _repository.resumeTask(_task.id);
    if (!mounted) return;
    setState(() => _holdBusy = false);
    final failure = result.failureOrNull;
    if (failure != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
      return;
    }
    final updated = result.valueOrNull?.withFallbackFrom(_task);
    if (updated != null) {
      setState(() => _task = updated);
      await _store?.cacheTasks([updated]);
    }
  }

  /// Last step done: leave the whole flow and land on the home
  /// tab (refreshed), wherever the task was opened from — never
  /// back inside the flow or on the tasks list.
  void _finishToHome() {
    CourierShellScope.goHome();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _startDeliveryFlow() async {
    var task = _task;
    await _store?.markInProgress(task.id);
    if (!mounted) return;
    final located = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LocationScreen(task: task, kind: DeliveryLocationKind.delivery),
      ),
    );
    if (located != true || !mounted) return;

    if (task.status != ShipmentStatus.outForDelivery) {
      setState(() => _busy = true);
      final result = await _repository.startDelivery(task.id);
      if (!mounted) return;
      setState(() => _busy = false);
      final failure = result.failureOrNull;
      if (failure != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
        return;
      }
      task = result.valueOrNull?.withFallbackFrom(task) ?? task;
      setState(() => _task = task);
    }
    if (!mounted) return;

    DeliveryTask? deliveredTask;
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VerificationCodeScreen(
          task: task,
          isPickup: false,
          onSubmit: (code) async {
            final result = await _repository.verifyDelivery(task.id, code);
            deliveredTask = result.valueOrNull?.withFallbackFrom(task);
            if (deliveredTask != null) {
              await _store?.markCompleted(task.id);
              await _store?.cacheTasks([deliveredTask!]);
            }
            return result.failureOrNull?.message;
          },
          successBuilder: (_) => ShipmentDeliveredScreen(task: task),
        ),
      ),
    );
    if (done == true && mounted) {
      await _store?.markCompleted(task.id);
      if (deliveredTask != null) {
        await _store?.cacheTasks([deliveredTask!]);
      }
      if (mounted) _finishToHome();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final task = _task;
    final store = _store;
    return Scaffold(
      appBar: AppScreenHeader(
        title: task.isPickup
            ? l10n.detailsPickupTitle
            : l10n.detailsDeliveryTitle,
        decorativeIcon: Icons.inventory_2_outlined,
        actions: [
          if (store != null)
            IconButton(
              icon: Icon(
                store.isFavorite(task.id) ? Icons.star : Icons.star_border,
                color: store.isFavorite(task.id) ? AppColors.primary : null,
              ),
              tooltip: l10n.favoritesTitle,
              onPressed: () async {
                await store.toggleFavorite(task.id);
                if (mounted) setState(() {});
              },
            ),
        ],
      ),
      body: _loading
          ? const AppLoading()
          : _error != null
          ? AppErrorView(message: _error!, onRetry: _loadDetail)
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              children: [
                _SummaryCard(task: task),
                if (task.isCollectedPickup) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _BranchCodeCard(task: task),
                ],
                const SizedBox(height: AppSpacing.lg),
                _PartyCard(task: task),
                const SizedBox(height: AppSpacing.lg),
                _AddressCard(task: task),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.parcelsSection,
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: InkWell(
                    borderRadius: AppRadius.borderLg,
                    onTap: _openParcelsDetails,
                    child: DeliveryCard(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.inventory_2_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              l10n.parcelsDetails,
                              style: context.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: context.colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (task.isPickup &&
                    task.status == ShipmentStatus.awaitingPickup)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InkWell(
                      borderRadius: AppRadius.borderLg,
                      onTap: _openVerification,
                      child: DeliveryCard(
                        child: Row(
                          children: [
                            const Icon(
                              Icons.fact_check_outlined,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                'التحقق من الطرود',
                                style: context.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (_allVerified)
                              const Icon(
                                Icons.check_circle,
                                color: AppColors.secondary,
                              )
                            else
                              Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                                color: context.colors.onSurfaceVariant,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (task.parcels.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: DeliveryCard(
                      child: Text(
                        'لا توجد طرود مسجلة على هذه الشحنة بعد',
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ...task.parcels.map(
                  (parcel) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: InkWell(
                      borderRadius: AppRadius.borderLg,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ParcelDetailsScreen(parcel: parcel),
                        ),
                      ),
                      child: DeliveryCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            const Icon(
                              parcelTileIcon,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    parcel.typeLabel,
                                    style: context.textTheme.titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  if (parcel.description.isNotEmpty)
                                    Text(
                                      parcel.description,
                                      style: context.textTheme.bodySmall
                                          ?.copyWith(
                                            color:
                                                context.colors.onSurfaceVariant,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            Text(parcel.weightLabelFor(l10n)),
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 14,
                              color: context.colors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (task.notes != null && task.notes!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.notesLabel,
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DeliveryCard(child: Text(task.notes!)),
                ],
                const SizedBox(height: AppSpacing.xl),
                if (task.isPickup &&
                    task.status == ShipmentStatus.awaitingPickup)
                  AppButton(
                    label: l10n.startPickupMission,
                    height: 52,
                    icon: Icons.play_arrow_rounded,
                    onPressed: _startPickupFlow,
                  )
                else if (task.status == ShipmentStatus.atDestinationBranch ||
                    task.status == ShipmentStatus.outForDelivery) ...[
                  AppButton(
                    label: task.status == ShipmentStatus.outForDelivery
                        ? l10n.confirmDeliveryAction
                        : l10n.startDeliveryMission,
                    height: 52,
                    icon: Icons.local_shipping_outlined,
                    isLoading: _busy,
                    onPressed: _busy ? null : _startDeliveryFlow,
                  ),
                ],
                if (task.canResume) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppButton.turquoise(
                    label: 'استئناف',
                    height: 52,
                    isLoading: _holdBusy,
                    onPressed: _holdBusy ? null : _resumeTask,
                  ),
                ] else if (task.canHold) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppButton.secondary(
                    label: 'تعليق',
                    height: 52,
                    isLoading: _holdBusy,
                    showBusySpinner: false,
                    onPressed: _holdBusy ? null : _holdTask,
                  ),
                ],
              ],
            ),
    );
  }
}

/// Summary-mode code card (Ahmed 2026-12-27): after pickup is
/// confirmed, reopening the shipment shows this — the same
/// customer code the courier gives the branch employee — big
/// and copyable, instead of restarting the pickup stages.
class _BranchCodeCard extends StatelessWidget {
  const _BranchCodeCard({required this.task});

  final DeliveryTask task;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    final code = task.branchConfirmationCode;
    return DeliveryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: context.secondaryTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.key_outlined, color: context.onSecondaryTint),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الرمز الذي تعطيه لموظف الفرع',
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
              const InfoIconButton(
                title: 'رمز الفرع',
                body:
                    'هذا هو نفس رمز العميل الذي استلمت به الشحنة. '
                    'أعطه لموظف الفرع عند تسليم الشحنة للفرع.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.task});

  final DeliveryTask task;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.textTheme;
    return DeliveryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.shipmentNumber}: ${task.displayShipmentNumber}',
                  style: theme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: context.secondaryTint,
                  borderRadius: AppRadius.borderMd,
                ),
                child: Text(
                  task.statusLabel(l10n),
                  style: theme.labelMedium?.copyWith(
                    color: context.onSecondaryTint,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (task.parcels.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              task.parcelsSummaryLabel(l10n),
              style: theme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ],
          const Divider(height: AppSpacing.lg),
          if (task.deliveryDateLabel.isNotEmpty)
            _InfoRow(
              label: task.isPickup
                  ? l10n.pickupAppointment
                  : l10n.deliveryAppointment,
              value:
                  '${task.deliveryDateLabel}'
                  '${task.timeSlotLabel(l10n).isEmpty ? '' : ' - ${task.timeSlotLabel(l10n)}'}',
            ),
          _InfoRow(
            label: l10n.parcelsCountLabel,
            value: task.parcelCountLabelFor(l10n),
          ),
          _InfoRow(
            label: l10n.senderBranchLabel,
            value: task.senderBranchLabelFor(l10n),
          ),
          _InfoRow(
            label: l10n.receiverBranchLabel,
            value: task.receiverBranchName ?? l10n.receiverBranchUnknown,
          ),
          _InfoRow(
            label: l10n.totalWeight,
            value: task.totalWeightLabelFor(l10n),
          ),
          _InfoRow(
            label: l10n.totalLabel,
            value: task.totalPriceLabelFor(l10n),
          ),
          // «رسوم التوصيل إلى المنزل» + payer: prepaid by the
          // sender («مدفوعة من المرسل») or paid by the recipient
          // on delivery. Hidden until a fee/prepayment exists.
          if (task.homeDeliveryFeePayerLabel != null)
            _InfoRow(
              label: 'رسوم التوصيل إلى المنزل',
              value: task.homeDeliveryFeePayerLabel!,
            ),
          if (task.isOnHold) ...[
            if (task.previousStatus != null)
              _InfoRow(
                label: 'الحالة قبل التعليق',
                value:
                    ReferenceLabels.shipment(task.previousStatus!.value) ??
                    task.previousStatus!.label,
              ),
            if (task.heldAt != null)
              _InfoRow(
                label: 'وقت التعليق',
                value: _formatDateTime(task.heldAt!),
              ),
            if (task.holdReason != null)
              _InfoRow(label: 'سبب التعليق', value: task.holdReason!),
          ],
        ],
      ),
    );
  }
}

/// The party for this leg — the SENDER on a pickup task, the
/// RECIPIENT on a delivery task ([DeliveryTask.contactName] /
/// [DeliveryTask.contactPhone]). Call and WhatsApp always use
/// that party's number; when it is missing the buttons explain
/// so instead of contacting the other party. Each button is
/// single-press: disabled with a spinner while opening.
class _PartyCard extends StatefulWidget {
  const _PartyCard({required this.task});

  final DeliveryTask task;

  @override
  State<_PartyCard> createState() => _PartyCardState();
}

class _PartyCardState extends State<_PartyCard> {
  bool _calling = false;
  bool _openingWhatsApp = false;

  Future<void> _call(String missingMessage) async {
    if (_calling) return;
    setState(() => _calling = true);
    try {
      await callPhone(
        context,
        widget.task.contactPhone,
        missingMessage: missingMessage,
      );
    } finally {
      if (mounted) setState(() => _calling = false);
    }
  }

  Future<void> _whatsApp(String missingMessage) async {
    if (_openingWhatsApp) return;
    setState(() => _openingWhatsApp = true);
    try {
      await openWhatsApp(
        context,
        widget.task.contactPhone,
        missingMessage: missingMessage,
      );
    } finally {
      if (mounted) setState(() => _openingWhatsApp = false);
    }
  }

  Widget _spinner() => const SizedBox(
    width: 18,
    height: 18,
    child: CircularProgressIndicator(strokeWidth: 2),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.textTheme;
    final task = widget.task;
    final missingMessage = task.isPickup
        ? l10n.senderPhoneMissing
        : l10n.recipientPhoneMissing;
    return DeliveryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            task.isPickup ? l10n.customerSection : l10n.recipientSection,
            style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(label: l10n.nameLabel, value: task.contactName),
          _InfoRow(
            label: l10n.phoneLabel,
            value: task.contactPhone.isEmpty
                ? l10n.phoneNotAvailable
                : task.contactPhone,
          ),
          if (!task.isPickup &&
              (task.recipientAltPhone?.trim().isNotEmpty ?? false))
            _InfoRow(label: l10n.phoneLabel, value: task.recipientAltPhone!),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _calling ? null : () => _call(missingMessage),
                  icon: _calling
                      ? _spinner()
                      : const Icon(Icons.call_outlined, size: 20),
                  label: Text(l10n.callButton),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openingWhatsApp
                      ? null
                      : () => _whatsApp(missingMessage),
                  icon: _openingWhatsApp
                      ? _spinner()
                      : const Icon(Icons.chat_outlined, size: 20),
                  label: Text(l10n.whatsappButton),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddressCard extends StatefulWidget {
  const _AddressCard({required this.task});

  final DeliveryTask task;

  @override
  State<_AddressCard> createState() => _AddressCardState();
}

class _AddressCardState extends State<_AddressCard> {
  bool _openingMap = false;

  Future<void> _openMap() async {
    if (_openingMap) return;
    setState(() => _openingMap = true);
    try {
      final task = widget.task;
      await openOnGoogleMaps(
        context,
        latitude: task.latitude,
        longitude: task.longitude,
        addressQuery: '${task.addressCity} ${task.addressDetails}'.trim(),
        label: task.contactName,
      );
    } finally {
      if (mounted) setState(() => _openingMap = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.textTheme;
    final task = widget.task;
    return DeliveryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            task.isPickup ? l10n.pickupAddressTitle : l10n.deliveryAddressTitle,
            style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (task.addressCity.isNotEmpty)
            Text(
              task.addressCity,
              style: theme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          if (task.addressDetails.isNotEmpty)
            Text(
              task.addressDetails,
              style: theme.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openingMap ? null : _openMap,
              icon: _openingMap
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.map_outlined, size: 20),
              label: Text(l10n.showOnMapButton),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = context.textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.bodyMedium?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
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
