import 'package:flutter/material.dart';

import 'athletic_theme.dart';

DateTime? clubDate(Object? timestamp) {
  if (timestamp is! String || timestamp.isEmpty) return null;
  final utc =
      RegExp(
        r'^\d{4}-\d{2}-\d{2}[ T]\d{2}:\d{2}:\d{2}(?:\.\d+)?$',
      ).hasMatch(timestamp)
      ? '${timestamp}Z'
      : timestamp;
  return DateTime.tryParse(utc)?.toUtc().add(const Duration(hours: 8));
}

String clubTime(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

String clubDay(DateTime date) => '${date.month} сарын ${date.day}';

class ScheduleControls extends StatefulWidget {
  const ScheduleControls({
    required this.day,
    required this.onDay,
    required this.group,
    required this.coach,
    required this.groups,
    required this.coaches,
    required this.onGroup,
    required this.onCoach,
    this.eventDays = const {},
    super.key,
  });

  final DateTime? day;
  final String? group;
  final String? coach;
  final List<String> groups;
  final List<String> coaches;
  final ValueChanged<DateTime?> onDay;
  final ValueChanged<String?> onGroup;
  final ValueChanged<String?> onCoach;
  final Set<DateTime> eventDays;

  @override
  State<ScheduleControls> createState() => _ScheduleControlsState();
}

class _ScheduleControlsState extends State<ScheduleControls> {
  late final DateTime today;
  late DateTime _anchor;
  bool _month = false;

  @override
  void initState() {
    super.initState();
    final date = DateTime.now().toUtc().add(const Duration(hours: 8));
    today = DateTime(date.year, date.month, date.day);
    _anchor = widget.day ?? today;
  }

  bool _equal(DateTime? a, DateTime b) =>
      a != null && a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final week = _anchor.subtract(Duration(days: _anchor.weekday - 1));
    final first = DateTime(_anchor.year, _anchor.month);
    final monthLength = DateTime(_anchor.year, _anchor.month + 1, 0).day;
    const weekdays = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
    final period = SegmentedButton<bool>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: false, label: Text('7 хоног')),
        ButtonSegment(value: true, label: Text('Сар')),
      ],
      selected: {_month},
      onSelectionChanged: (value) => setState(() => _month = value.first),
      style: SegmentedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        backgroundColor: theme.colorScheme.surfaceContainerLow,
        selectedBackgroundColor: theme.colorScheme.surface,
        selectedForegroundColor: theme.colorScheme.primary,
        minimumSize: const Size(76, ClubSpace.touch),
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(ClubSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            period,
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton(
                  tooltip: 'Өмнөх хугацаа',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(
                    () => _anchor = _month
                        ? DateTime(_anchor.year, _anchor.month - 1)
                        : _anchor.subtract(const Duration(days: 7)),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${_anchor.year} оны ${_anchor.month}-р сар',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Дараах хугацаа',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(
                    () => _anchor = _month
                        ? DateTime(_anchor.year, _anchor.month + 1)
                        : _anchor.add(const Duration(days: 7)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, bounds) {
                final width = bounds.maxWidth.clamp(
                  ClubSpace.touch * 7,
                  double.infinity,
                );
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: width.toDouble(),
                    child: ClubReveal(
                      key: ValueKey((_month, _anchor)),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              for (final label in weekdays)
                                Expanded(
                                  child: Text(
                                    label,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: ClubSpace.xs),
                          if (_month)
                            GridView(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 7,
                                    mainAxisExtent: ClubSpace.touch,
                                  ),
                              children: [
                                for (var i = 1; i < first.weekday; i++)
                                  const SizedBox(),
                                for (var i = 1; i <= monthLength; i++)
                                  _day(DateTime(first.year, first.month, i)),
                              ],
                            )
                          else
                            Row(
                              children: [
                                for (var i = 0; i < 7; i++)
                                  Expanded(
                                    child: _day(week.add(Duration(days: i))),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: ClubSpace.sm),
            Divider(height: 1, color: theme.colorScheme.outlineVariant),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: () {
                    setState(() => _anchor = today);
                    widget.onDay(today);
                  },
                  child: const Text('Өнөөдөр'),
                ),
                if (widget.day != null)
                  TextButton(
                    onPressed: () => widget.onDay(null),
                    child: const Text('Бүх огноо'),
                  ),
                if (widget.groups.isNotEmpty)
                  _filter('Бүлэг', widget.group, widget.groups, widget.onGroup),
                if (widget.coaches.isNotEmpty)
                  _filter('Багш', widget.coach, widget.coaches, widget.onCoach),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _day(DateTime date) {
    final colors = Theme.of(context).colorScheme;
    final selected = _equal(widget.day, date);
    final current = _equal(today, date);
    final hasEvent = widget.eventDays.contains(DateUtils.dateOnly(date));
    return Semantics(
      selected: selected,
      label: hasEvent ? '${clubDay(date)}, бэлтгэлтэй' : clubDay(date),
      child: TextButton(
        onPressed: () => widget.onDay(selected ? null : date),
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(ClubSpace.touch),
          backgroundColor: selected
              ? colors.primary
              : current
              ? colors.primaryContainer
              : null,
          foregroundColor: selected ? colors.onPrimary : colors.onSurface,
        ),
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${date.day}',
                style: const TextStyle(fontFeatures: AthleticTheme.numbers),
              ),
              const SizedBox(height: ClubSpace.xs),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: !hasEvent
                      ? Colors.transparent
                      : selected
                      ? colors.onPrimary
                      : colors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filter(
    String label,
    String? value,
    List<String> values,
    ValueChanged<String?> onSelect,
  ) => MenuAnchor(
    builder: (context, controller, child) => OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        backgroundColor: value == null
            ? null
            : Theme.of(context).colorScheme.primaryContainer,
      ),
      onPressed: () =>
          controller.isOpen ? controller.close() : controller.open(),
      icon: const Icon(Icons.expand_more, size: 18),
      label: Text(value ?? 'Бүх $label', overflow: TextOverflow.ellipsis),
    ),
    menuChildren: [
      MenuItemButton(
        style: MenuItemButton.styleFrom(
          minimumSize: const Size(0, ClubSpace.touch),
        ),
        onPressed: () => onSelect(null),
        child: Text('Бүх $label'),
      ),
      for (final item in values)
        MenuItemButton(
          style: MenuItemButton.styleFrom(
            minimumSize: const Size(0, ClubSpace.touch),
          ),
          onPressed: () => onSelect(item),
          child: Text(item),
        ),
    ],
  );
}

class TrainingTile extends StatelessWidget {
  const TrainingTile({
    required this.session,
    this.onTap,
    this.onQr,
    this.featured = false,
    super.key,
  });
  final Map<String, dynamic> session;
  final VoidCallback? onTap;
  final VoidCallback? onQr;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().toUtc().add(const Duration(hours: 8));
    final begins = clubDate(session['starts_at']);
    final ends = clubDate(session['ends_at']);
    final cancelled = session['cancelled_at'] != null;
    final finished = ends != null && !ends.isAfter(now);
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final status = cancelled
        ? 'Цуцалсан'
        : finished
        ? 'Дууссан'
        : begins?.isAfter(now) == true
        ? 'Төлөвлөсөн'
        : 'Явагдаж байна';
    final metadata = [
      session['group_name'],
      session['coach_name'],
    ].whereType<String>().join(' · ');
    final until = begins?.difference(now);
    final countdown = until != null && !until.isNegative
        ? until.inDays > 0
              ? '${until.inDays} хоног ${until.inHours % 24} цагийн дараа'
              : until.inHours > 0
              ? '${until.inHours} цаг ${until.inMinutes % 60} минутын дараа'
              : until.inMinutes > 0
              ? '${until.inMinutes} минутын дараа'
              : 'Тун удахгүй'
        : null;
    final accent = cancelled
        ? colors.error
        : finished
        ? colors.outline
        : begins?.isAfter(now) == true
        ? AthleticTheme.gold
        : colors.primary;
    final foreground = featured ? Colors.white : colors.onSurface;
    final muted = featured ? AthleticTheme.heroText : colors.onSurfaceVariant;
    final tone = cancelled
        ? (featured ? const Color(0xffffb2bb) : colors.error)
        : finished
        ? muted
        : featured
        ? AthleticTheme.gold
        : begins?.isAfter(now) == true
        ? (theme.brightness == Brightness.dark
              ? const Color(0xff87e8ac)
              : const Color(0xff126c4b))
        : colors.primary;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: finished && !cancelled
          ? colors.surfaceContainerLow
          : colors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: featured ? AthleticTheme.nightGradient : null,
          color: cancelled && !featured
              ? colors.errorContainer.withValues(alpha: .45)
              : null,
          border: Border(left: BorderSide(color: accent, width: 3)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(ClubRadius.lg),
          child: Padding(
            padding: EdgeInsets.all(featured ? ClubSpace.lg : ClubSpace.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (begins != null) ...[
                  SizedBox(
                    width: featured ? 90 : 68,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          clubTime(begins),
                          style:
                              (featured
                                      ? theme.textTheme.headlineMedium
                                      : theme.textTheme.titleLarge)
                                  ?.copyWith(
                                    fontFeatures: AthleticTheme.numbers,
                                    color: foreground,
                                  ),
                        ),
                        Text(
                          clubDay(begins),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: muted,
                          ),
                        ),
                        if (ends != null)
                          Text(
                            '– ${clubTime(ends)}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: muted,
                              fontFeatures: AthleticTheme.numbers,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: ClubSpace.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session['location'] as String? ?? 'Бэлтгэл',
                        style:
                            (featured
                                    ? theme.textTheme.titleLarge
                                    : theme.textTheme.titleMedium)
                                ?.copyWith(color: foreground),
                      ),
                      if (metadata.isNotEmpty)
                        Text(metadata, style: TextStyle(color: muted)),
                      const SizedBox(height: ClubSpace.sm),
                      Wrap(
                        spacing: ClubSpace.xs,
                        runSpacing: ClubSpace.xs,
                        children: [
                          ClubStatus(status, tone: tone),
                          if (!cancelled && countdown != null)
                            ClubStatus(countdown, tone: muted),
                        ],
                      ),
                    ],
                  ),
                ),
                if (onQr != null)
                  IconButton(
                    tooltip: 'Ирцийн QR үүсгэх',
                    onPressed: onQr,
                    icon: const Icon(Icons.qr_code),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String clubMoney(int minorAmount) {
  final digits = (minorAmount ~/ 100).toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]}\u00a0',
  );
  final cents = minorAmount % 100;
  return cents == 0
      ? '$grouped ₮'
      : '$grouped.${cents.toString().padLeft(2, '0')} ₮';
}
