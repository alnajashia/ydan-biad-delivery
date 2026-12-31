import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/error_messages.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/copyable_code_row.dart';
import '../../domain/entities/app_notification.dart';
import '../cubit/notifications_cubit.dart';

/// «الإشعارات» — the customer app's notifications design and
/// behaviour (Ahmed, 2026-12-31): entering marks everything
/// read automatically (no mark-all button, no unread filter,
/// no per-row check), one controls row (search with the filter
/// icon inside it + a circular refresh button), cards with a
/// circled icon, and only a copy icon beside each code in the
/// body — no extra card and no arrow on the notification card.
enum _NotifFilter { all, lastDay, lastWeek, lastMonth }

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.cubit, this.active = true});

  /// Injectable for tests; defaults to the DI-registered cubit.
  final NotificationsCubit? cubit;

  /// In the shell's IndexedStack the screen exists before its
  /// tab is opened; it loads (and auto-marks read) only when
  /// the tab actually becomes active, like entering the
  /// customer app's pushed notifications screen.
  final bool active;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsCubit _cubit =
      widget.cubit ?? sl<NotificationsCubit>();
  String _query = '';
  _NotifFilter _filter = _NotifFilter.all;

  @override
  void initState() {
    super.initState();
    if (widget.active) _cubit.load();
  }

  @override
  void didUpdateWidget(NotificationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _cubit.refresh();
  }

  @override
  void dispose() {
    if (widget.cubit == null) _cubit.close();
    super.dispose();
  }

  List<AppNotification> _visible(List<AppNotification> items) {
    final q = _query.trim();
    final now = DateTime.now();
    bool inPeriod(AppNotification n) => switch (_filter) {
      _NotifFilter.all => true,
      _NotifFilter.lastDay =>
        n.createdAt != null &&
            n.createdAt!.isAfter(now.subtract(const Duration(days: 1))),
      _NotifFilter.lastWeek =>
        n.createdAt != null &&
            n.createdAt!.isAfter(now.subtract(const Duration(days: 7))),
      _NotifFilter.lastMonth =>
        n.createdAt != null &&
            n.createdAt!.isAfter(now.subtract(const Duration(days: 30))),
    };
    return items
        .where(
          (n) =>
              inPeriod(n) &&
              (q.isEmpty || n.title.contains(q) || n.body.contains(q)),
        )
        .toList();
  }

  Future<void> _pickFilter() async {
    final l10n = context.l10n;
    final options = <(_NotifFilter, String)>[
      (_NotifFilter.all, l10n.filterAll),
      (_NotifFilter.lastDay, l10n.filterLastDay),
      (_NotifFilter.lastWeek, l10n.filterLastWeek),
      (_NotifFilter.lastMonth, l10n.filterLastMonth),
    ];
    final picked = await showModalBottomSheet<_NotifFilter>(
      context: context,
      elevation: 0,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.notifFilter,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final (value, label) in options)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(label),
                    trailing: _filter == value
                        ? const Icon(Icons.check, color: AppColors.primary)
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(value),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _filter = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return BlocProvider<NotificationsCubit>.value(
      value: _cubit,
      child: Scaffold(
        // One-row header: centred title only, no far-left icon
        // (Ahmed, 2026-12-31); refresh lives in the controls
        // row below, like the customer app.
        appBar: AppScreenHeader(
          title: l10n.notificationsTitle,
          showBack: false,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.lg,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: TextField(
                          style: theme.textTheme.bodyMedium,
                          onChanged: (v) => setState(() => _query = v),
                          decoration: InputDecoration(
                            hintText: l10n.notifSearch,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                Icons.filter_list,
                                size: 21,
                                color: _filter == _NotifFilter.all
                                    ? theme.colorScheme.onSurfaceVariant
                                    : AppColors.primary,
                              ),
                              tooltip: l10n.notifFilter,
                              onPressed: _pickFilter,
                            ),
                            prefixIcon: Padding(
                              padding: const EdgeInsets.all(7),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: AppRadius.borderSm,
                                ),
                                child: const Icon(
                                  Icons.search,
                                  color: AppColors.white,
                                  size: 17,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.refresh, size: 21),
                        tooltip: l10n.refreshAction,
                        padding: EdgeInsets.zero,
                        onPressed: () => _cubit.refresh(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Expanded(
                  child: BlocBuilder<NotificationsCubit, NotificationsState>(
                    builder: (context, state) {
                      return switch (state) {
                        NotificationsLoading() => const AppLoading(),
                        NotificationsError(:final message) => AppErrorView(
                          message: message,
                          onRetry: () => _cubit.load(),
                        ),
                        NotificationsLoaded(:final items) =>
                          _visible(items).isEmpty
                              ? RefreshIndicator(
                                  onRefresh: () => _cubit.refresh(),
                                  child: ListView(
                                    children: [
                                      const SizedBox(height: 120),
                                      AppEmptyView(
                                        icon: Icons.notifications_none_outlined,
                                        message: l10n.emptyNotifications,
                                      ),
                                    ],
                                  ),
                                )
                              : RefreshIndicator(
                                  onRefresh: () => _cubit.refresh(),
                                  child: ListView.separated(
                                    itemCount: _visible(items).length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: AppSpacing.md),
                                    itemBuilder: (context, index) =>
                                        _NotificationCard(
                                          notification: _visible(items)[index],
                                        ),
                                  ),
                                ),
                      };
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.topCenter,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint(theme.brightness),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.move_to_inbox_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ErrorMessages.plainWording(notification.title),
                      style: theme.textTheme.titleMedium,
                    ),
                    if (notification.body.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      _BodyWithCopyIcons(notification: notification),
                    ],
                    if (notification.createdAt != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _formatDate(notification.createdAt!),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDate(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} '
        '${two(value.hour)}:${two(value.minute)}';
  }
}

/// Notification body with only a copy icon beside each code
/// (customer app, Ahmed 2026-12-30) — no extra card or row.
class _BodyWithCopyIcons extends StatelessWidget {
  const _BodyWithCopyIcons({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    final body = ErrorMessages.plainWording(notification.body);
    final codes = notification.codes;
    if (codes.isEmpty) return Text(body, style: style);
    final spans = <InlineSpan>[];
    var rest = body;
    for (final code in codes) {
      final idx = rest.indexOf(code);
      if (idx < 0) continue;
      spans.add(TextSpan(text: rest.substring(0, idx + code.length)));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: CopyCodeIcon(code: code),
        ),
      );
      rest = rest.substring(idx + code.length);
    }
    spans.add(TextSpan(text: rest));
    return Text.rich(TextSpan(style: style, children: spans));
  }
}
