import 'package:flutter/material.dart';

import 'athletic_schedule.dart';
import 'athletic_theme.dart';

class PlayerOverview {
  const PlayerOverview({
    required this.activeMemberships,
    required this.outstandingInvoices,
    this.next,
    this.membership,
    this.nextPaymentDue,
    this.completedSessions,
    this.attendanceRate,
    this.monthly = const [],
    this.groups = const [],
  });

  factory PlayerOverview.fromJson(Map<String, dynamic> json) => PlayerOverview(
    activeMemberships: json['active_memberships'] as int,
    outstandingInvoices: json['outstanding_invoices'] as int,
    next: json['next_session'] as Map<String, dynamic>?,
    membership: json['current_membership'] as Map<String, dynamic>?,
    nextPaymentDue: json['next_payment_due'] as String?,
    completedSessions: json['completed_sessions'] as int?,
    attendanceRate: (json['attendance_rate'] as num?)?.toDouble(),
    monthly: (json['monthly_attendance'] as List? ?? [])
        .cast<Map<String, dynamic>>(),
    groups: (json['groups'] as List? ?? []).cast<Map<String, dynamic>>(),
  );

  final int activeMemberships;
  final int outstandingInvoices;
  final Map<String, dynamic>? next;
  final Map<String, dynamic>? membership;
  final String? nextPaymentDue;
  final int? completedSessions;
  final double? attendanceRate;
  final List<Map<String, dynamic>> monthly;
  final List<Map<String, dynamic>> groups;

  String? get nextStartsAt => next?['starts_at'] as String?;
}

class PlayerOverviewCard extends StatelessWidget {
  const PlayerOverviewCard({
    required this.overview,
    required this.onSchedule,
    required this.onMemberships,
    required this.onInvoices,
    required this.onRefresh,
    this.onBooking,
    super.key,
  });

  final PlayerOverview? overview;
  final VoidCallback? onSchedule;
  final VoidCallback? onMemberships;
  final VoidCallback? onInvoices;
  final VoidCallback? onRefresh;
  final VoidCallback? onBooking;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = overview?.next;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Дараагийн бэлтгэл',
                style: theme.textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Нүүр хуудас шинэчлэх',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (next != null)
          ClubReveal(
            child: TrainingTile(
              session: next,
              onTap: onSchedule,
              featured: true,
            ),
          )
        else
          ClubEmpty(
            icon: Icons.event_outlined,
            message: overview == null
                ? 'Мэдээлэл хүлээгдэж байна'
                : 'Удахгүй болох бэлтгэл алга',
          ),
        const SizedBox(height: ClubSpace.sm),
        if (next != null)
          FilledButton.icon(
            onPressed: onBooking,
            icon: const Icon(Icons.event_available_outlined),
            label: const Text('Бэлтгэлийн бүртгэл харах'),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onSchedule,
            icon: const Icon(Icons.calendar_month_outlined, size: 18),
            label: const Text('Хуваарь харах'),
          ),
        ),
        const SizedBox(height: ClubSpace.md),
        MembershipPanel(
          overview: overview,
          onOpen: onMemberships,
          onInvoices: onInvoices,
        ),
      ],
    );
  }
}

class MembershipPanel extends StatelessWidget {
  const MembershipPanel({
    required this.overview,
    this.onOpen,
    this.onInvoices,
    this.onHistory,
    super.key,
  });
  final PlayerOverview? overview;
  final VoidCallback? onOpen;
  final VoidCallback? onInvoices;
  final VoidCallback? onHistory;

  @override
  Widget build(BuildContext context) {
    final record = overview?.membership;
    final end = DateTime.tryParse(record?['ends_on'] as String? ?? '');
    final start = DateTime.tryParse(record?['starts_on'] as String? ?? '');
    final today = DateTime.now().toUtc().add(const Duration(hours: 8));
    final day = DateTime.utc(today.year, today.month, today.day);
    final remaining = end == null
        ? null
        : (DateTime.utc(end.year, end.month, end.day).difference(day).inDays +
                  1)
              .clamp(0, 99999);
    final total = start == null || end == null
        ? null
        : end.difference(start).inDays + 1;
    final progress = total == null || total < 1 || remaining == null
        ? null
        : (remaining / total).clamp(0.0, 1.0);
    final amount = record?['amount_minor'] as int?;
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(ClubSpace.lg),
              decoration: BoxDecoration(
                gradient: AthleticTheme.nightGradient,
                borderRadius: BorderRadius.circular(ClubRadius.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.card_membership_outlined,
                        size: 21,
                        color: AthleticTheme.gold,
                      ),
                      const SizedBox(width: ClubSpace.sm),
                      Expanded(
                        child: Text(
                          'Гишүүнчлэл',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: ClubSpace.sm),
                  ClubStatus(
                    overview == null
                        ? '—'
                        : overview!.activeMemberships > 0
                        ? 'Идэвхтэй'
                        : 'Идэвхгүй',
                    tone: (overview?.activeMemberships ?? 0) > 0
                        ? const Color(0xff87e8ac)
                        : AthleticTheme.heroText,
                  ),
                  if (record != null) ...[
                    const SizedBox(height: ClubSpace.sm),
                    Text(
                      record['plan_name'] as String,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ],
                  if (amount != null) ...[
                    const SizedBox(height: ClubSpace.sm),
                    Text(
                      clubMoney(amount),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontFeatures: AthleticTheme.numbers,
                      ),
                    ),
                  ],
                  if (progress != null) ...[
                    const SizedBox(height: ClubSpace.md),
                    Text(
                      '$remaining хоног үлдсэн',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: ClubSpace.xs),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: progress),
                      duration: clubMotion(context),
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value,
                        minHeight: 6,
                        color: AthleticTheme.gold,
                        backgroundColor: Colors.white24,
                        semanticsLabel: 'Гишүүнчлэлийн үлдсэн хугацаа',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Дуусах өдөр: ${record?['ends_on']}',
                      style: const TextStyle(color: AthleticTheme.heroText),
                    ),
                  ],
                  if (overview?.nextPaymentDue != null)
                    Text(
                      'Төлөх огноо: ${overview!.nextPaymentDue}',
                      style: const TextStyle(color: AthleticTheme.heroText),
                    ),
                ],
              ),
            ),
            const SizedBox(height: ClubSpace.sm),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children: [
                if (onOpen != null)
                  OutlinedButton(
                    onPressed: onOpen,
                    child: const Text('Дэлгэрэнгүй'),
                  ),
                if (onInvoices != null)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AthleticTheme.gold,
                      foregroundColor: AthleticTheme.navy,
                    ),
                    onPressed: onInvoices,
                    child: Text(
                      overview == null
                          ? 'Төлөх нэхэмжлэх'
                          : 'Төлөх нэхэмжлэх · ${overview!.outstandingInvoices}',
                    ),
                  ),
                if (onHistory != null)
                  TextButton(
                    onPressed: onHistory,
                    child: const Text('Төлбөрийн түүх'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AthleteProfileSummary extends StatelessWidget {
  const AthleteProfileSummary({required this.overview, super.key});
  final PlayerOverview? overview;

  @override
  Widget build(BuildContext context) {
    final data = overview;
    if (data == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = DateTime.now().toUtc().add(const Duration(hours: 8));
    final currentMonth =
        '${today.year}-${today.month.toString().padLeft(2, '0')}';
    var max = 1;
    for (final month in data.monthly) {
      final count = month['completed'] as int;
      if (count > max) max = count;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(ClubSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Тамирчны үзүүлэлт', style: theme.textTheme.titleLarge),
            for (final group in data.groups)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${group['name']} · ${group['coach_name']}'),
              ),
            if (data.completedSessions != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  if (data.attendanceRate != null) ...[
                    SizedBox.square(
                      dimension: 62,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: CircularProgressIndicator(
                              value: (data.attendanceRate! / 100).clamp(
                                0.0,
                                1.0,
                              ),
                              strokeWidth: 5,
                              backgroundColor: colors.surfaceContainerHighest,
                              semanticsLabel: 'Ирцийн хувь',
                            ),
                          ),
                          Text(
                            '${data.attendanceRate!.round()}%',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontFeatures: AthleticTheme.numbers,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      '${data.completedSessions} бэлтгэлд суусан',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ],
            if (data.monthly.isNotEmpty) ...[
              const SizedBox(height: ClubSpace.lg),
              Text('Сүүлийн 6 сарын ирц', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final month in data.monthly)
                    Expanded(
                      child: Semantics(
                        label: '${month['month']}: ${month['completed']} удаа',
                        child: Column(
                          children: [
                            Text(
                              '${month['completed']}',
                              style: theme.textTheme.labelSmall,
                            ),
                            AnimatedContainer(
                              duration: clubMotion(context),
                              height:
                                  ClubSpace.xs +
                                  68 * (month['completed'] as int) / max,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: month['month'] == currentMonth
                                    ? AthleticTheme.gold
                                    : colors.primary,
                                borderRadius: BorderRadius.circular(
                                  ClubRadius.sm,
                                ),
                              ),
                            ),
                            Text(
                              (month['month'] as String).split('-').last,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
