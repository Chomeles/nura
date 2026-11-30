import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/core/utils/notification_service.dart';
import 'package:opennutritracker/features/add_activity/presentation/add_activity_screen.dart';
import 'package:opennutritracker/features/fasting/presentation/bloc/fasting_bloc.dart';
import 'package:opennutritracker/features/fasting/presentation/widgets/fasting_warning_dialog.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Two compact Apple-Health status pills right beneath the calorie ring:
/// Intervallfasten & Sport/Aktivität. Each pill opens a focused detail
/// bottom sheet so the main "Heute" screen stays uncluttered.
class NuraStatusPills extends StatefulWidget {
  final double totalKcalBurned;
  final List<UserActivityEntity> userActivities;
  final bool showActivityTracking;
  final void Function(BuildContext, UserActivityEntity) onActivityTapped;
  final void Function(BuildContext, UserActivityEntity) onActivityDeleted;

  const NuraStatusPills({
    super.key,
    required this.totalKcalBurned,
    required this.userActivities,
    required this.showActivityTracking,
    required this.onActivityTapped,
    required this.onActivityDeleted,
  });

  @override
  State<NuraStatusPills> createState() => _NuraStatusPillsState();
}

class _NuraStatusPillsState extends State<NuraStatusPills> {
  FastingBloc? _fastingBloc;

  @override
  void initState() {
    super.initState();
    if (locator.isRegistered<FastingBloc>()) {
      _fastingBloc = locator<FastingBloc>()..add(const FastingLoadRequested());
    }
  }

  @override
  void dispose() {
    _fastingBloc?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final accent = Theme.of(context).colorScheme.primary;
    final s = S.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing16,
        0,
        Dimens.spacing16,
        Dimens.spacing16,
      ),
      child: Row(
        children: [
          if (_fastingBloc != null)
            Expanded(
              child: BlocBuilder<FastingBloc, FastingState>(
                bloc: _fastingBloc,
                builder: (context, state) {
                  final isActive = state is FastingActive;
                  final label = isActive
                      ? '${s.fastingTitle} · ${_fmtDuration(state.elapsed)}'
                      : s.fastingTitle;
                  return _StatusPill(
                    id: 'home-fasting-chip',
                    icon: isActive ? Icons.timer_rounded : Icons.timer_outlined,
                    iconColor: isActive ? accent : palette.textMuted,
                    highlightBorder: isActive,
                    highlightColor: accent,
                    label: label,
                    palette: palette,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _openFastingSheet(context);
                    },
                  );
                },
              ),
            ),
          if (_fastingBloc != null && widget.showActivityTracking)
            const SizedBox(width: Dimens.spacing12),
          if (widget.showActivityTracking)
            Expanded(
              child: _StatusPill(
                id: 'home-activity-pill',
                icon: Icons.local_fire_department_rounded,
                iconColor: widget.totalKcalBurned > 0
                    ? palette.carbsColor
                    : palette.textMuted,
                highlightBorder: widget.totalKcalBurned > 0,
                highlightColor: palette.carbsColor,
                label: widget.totalKcalBurned > 0
                    ? '${EnergyDisplay.formatWithUnit(context, widget.totalKcalBurned)} ${s.burnedLabel}'
                    : s.activityLabel,
                palette: palette,
                onTap: () {
                  HapticFeedback.selectionClick();
                  _openActivitySheet(context);
                },
              ),
            ),
        ],
      ),
    );
  }

  String _fmtDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _openFastingSheet(BuildContext context) async {
    final bloc = _fastingBloc;
    if (bloc == null) return;
    final openFull = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => _FastingQuickSheet(bloc: bloc),
    );
    if (openFull == true && context.mounted) {
      await Navigator.of(context).pushNamed(NavigationOptions.fastingRoute);
    }
    if (mounted) {
      bloc.add(const FastingLoadRequested());
    }
  }

  Future<void> _openActivitySheet(BuildContext context) async {
    final logicalDay = locator.isRegistered<HomeBloc>()
        ? locator<HomeBloc>().currentDay
        : DateTime.now();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => _ActivityQuickSheet(
        totalKcalBurned: widget.totalKcalBurned,
        activities: widget.userActivities,
        onEdit: (activity) {
          Navigator.of(sheetCtx).pop();
          widget.onActivityTapped(context, activity);
        },
        onDelete: (activity) {
          Navigator.of(sheetCtx).pop();
          widget.onActivityDeleted(context, activity);
        },
        onAddNew: () {
          Navigator.of(sheetCtx).pop();
          Navigator.of(context).pushNamed(
            NavigationOptions.addActivityRoute,
            arguments: AddActivityScreenArguments(day: logicalDay),
          );
        },
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String id;
  final IconData icon;
  final Color iconColor;
  final bool highlightBorder;
  final Color highlightColor;
  final String label;
  final AppPalette palette;
  final VoidCallback onTap;

  const _StatusPill({
    required this.id,
    required this.icon,
    required this.iconColor,
    required this.highlightBorder,
    required this.highlightColor,
    required this.label,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: id,
      button: true,
      child: Material(
        color: highlightBorder
            ? highlightColor.withValues(alpha: 0.10)
            : palette.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: highlightBorder
                    ? highlightColor.withValues(alpha: 0.35)
                    : palette.border,
                width: Dimens.hairline,
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: palette.textStrong,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: palette.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FastingQuickSheet extends StatefulWidget {
  final FastingBloc bloc;

  const _FastingQuickSheet({required this.bloc});

  @override
  State<_FastingQuickSheet> createState() => _FastingQuickSheetState();
}

class _FastingQuickSheetState extends State<_FastingQuickSheet> {
  static const _presets = [14, 16, 18, 20];
  int _selectedHours = 16;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final accent = Theme.of(context).colorScheme.primary;
    final s = S.of(context);
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: BlocConsumer<FastingBloc, FastingState>(
          bloc: widget.bloc,
          listenWhen: (prev, curr) {
            if (curr is FastingWarningRequired) return true;
            if (curr is FastingActive && prev is! FastingActive) return true;
            if (curr is FastingIdle && prev is! FastingIdle) return true;
            return false;
          },
          listener: (context, state) async {
            if (state is FastingWarningRequired) {
              final accepted = await showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const FastingWarningDialog(),
              );
              if (!context.mounted) return;
              if (accepted == true) {
                widget.bloc.add(const FastingWarningAcknowledged());
              } else {
                Navigator.of(context).pop();
              }
            } else if (state is FastingActive) {
              await _scheduleCompleteNotification(context, state);
            } else if (state is FastingIdle) {
              await _cancelCompleteNotification();
            }
          },
          builder: (context, state) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.timer_rounded, color: accent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(s.fastingTitle, style: textTheme.titleLarge),
                    ),
                    IconButton(
                      tooltip: s.fastingTitle,
                      icon: Icon(
                        Icons.open_in_new_rounded,
                        size: 20,
                        color: palette.textMuted,
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (state is FastingActive) ...[
                  Center(
                    child: Column(
                      children: [
                        Text(
                          _formatClock(state.elapsed),
                          style: textTheme.displayMedium?.copyWith(
                            color: palette.textStrong,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.fastingRemainingValue(_formatClock(state.remaining)),
                          style: textTheme.bodyMedium?.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: state.target.inSeconds <= 0
                                ? 0
                                : (state.elapsed.inSeconds /
                                        state.target.inSeconds)
                                    .clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: palette.surfaceMuted,
                            valueColor: AlwaysStoppedAnimation(accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      shape: const StadiumBorder(),
                      side: BorderSide(color: palette.border),
                    ),
                    onPressed: () {
                      widget.bloc.add(const FastingCancelRequested());
                    },
                    child: Text(s.fastingCancel),
                  ),
                ] else ...[
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final hours in _presets)
                        ChoiceChip(
                          label: Text('$hours:${24 - hours}'),
                          selected: _selectedHours == hours,
                          selectedColor: accent.withValues(alpha: 0.16),
                          labelStyle: textTheme.labelLarge?.copyWith(
                            color: _selectedHours == hours
                                ? accent
                                : palette.textStrong,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedHours = hours),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      widget.bloc
                          .add(FastingStartRequested(_selectedHours * 60));
                    },
                    child: Text('${s.fastingStart} ($_selectedHours h)'),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  String _formatClock(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Future<void> _scheduleCompleteNotification(
    BuildContext context,
    FastingActive state,
  ) async {
    if (!locator.isRegistered<NotificationService>()) return;
    final notificationService = locator<NotificationService>();
    final permitted = await notificationService.requestPermission();
    if (!permitted) return;
    final when = state.session.startedAt.add(state.session.targetDuration);
    if (!when.isAfter(DateTime.now()) || !context.mounted) return;
    final l10n = S.of(context);
    await notificationService.scheduleFastingComplete(
      when: when,
      title: l10n.fastingNotificationCompleteTitle,
      body: l10n.fastingNotificationCompleteBody,
      channelName: l10n.fastingNotificationChannelName,
      channelDescription: l10n.fastingNotificationChannelDescription,
    );
  }

  Future<void> _cancelCompleteNotification() async {
    if (!locator.isRegistered<NotificationService>()) return;
    await locator<NotificationService>().cancelFastingComplete();
  }
}

class _ActivityQuickSheet extends StatelessWidget {
  final double totalKcalBurned;
  final List<UserActivityEntity> activities;
  final void Function(UserActivityEntity) onEdit;
  final void Function(UserActivityEntity) onDelete;
  final VoidCallback onAddNew;

  const _ActivityQuickSheet({
    required this.totalKcalBurned,
    required this.activities,
    required this.onEdit,
    required this.onDelete,
    required this.onAddNew,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppPalette.dark : AppPalette.light;
    final s = S.of(context);
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  color: palette.carbsColor,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(s.activityLabel, style: textTheme.titleLarge),
                ),
                if (totalKcalBurned > 0)
                  Text(
                    EnergyDisplay.formatWithUnit(context, totalKcalBurned),
                    style: textTheme.titleSmall?.copyWith(
                      color: palette.carbsColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (activities.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  s.activityExample,
                  style: textTheme.bodyMedium?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: activities.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: palette.border),
                  itemBuilder: (context, index) {
                    final a = activities[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        a.physicalActivityEntity.getName(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        '${a.duration.round()} min · ${EnergyDisplay.formatWithUnit(context, a.burnedKcal)}',
                        style: textTheme.bodySmall,
                      ),
                      trailing: IconButton(
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: palette.textMuted,
                          size: 20,
                        ),
                        onPressed: () => onDelete(a),
                      ),
                      onTap: () => onEdit(a),
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAddNew,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text('${s.activityLabel} ${s.addLabel.toLowerCase()}'),
            ),
          ],
        ),
      ),
    );
  }
}
