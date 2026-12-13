import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'athletic_schedule.dart';
import 'athletic_theme.dart';

Future<void> showTournamentDetails(
  BuildContext context,
  Map<String, dynamic> tournament,
) {
  final teams = {
    for (final team
        in (tournament['teams'] as List).cast<Map<String, dynamic>>())
      team['id']: team['name'] as String,
  };
  final matches = (tournament['matches'] as List).cast<Map<String, dynamic>>();
  final standings = (tournament['standings'] as List)
      .cast<Map<String, dynamic>>();

  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(tournament['title'] as String),
      content: SizedBox(
        width: 480,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tournament['location'] as String),
            Text(
              '${_dateLabel(tournament['starts_at'])} – '
              '${_dateLabel(tournament['ends_at'])}',
            ),
            if (tournament['description'] case final String description) ...[
              const SizedBox(height: ClubSpace.md),
              Text(description),
            ],
            const SizedBox(height: ClubSpace.lg),
            Text(
              'Тоглолтын хуваарь',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (matches.isEmpty) const Text('Тоглолтын тов гараагүй байна.'),
            for (final match in matches)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${teams[match['home_team_id']]} – '
                  '${teams[match['away_team_id']]}',
                ),
                subtitle: Text(_dateLabel(match['starts_at'])),
                trailing: match['home_sets'] == null
                    ? null
                    : Text('${match['home_sets']} : ${match['away_sets']}'),
              ),
            const SizedBox(height: ClubSpace.lg),
            Text(
              'Багийн үзүүлэлт',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (standings.isEmpty) const Text('Бүртгэлтэй баг алга.'),
            for (final team in standings)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(team['name'] as String),
                subtitle: Text(
                  '${team['wins']} хожил · ${team['played']} тоглолт',
                ),
                trailing: Text('Сет ${team['set_difference']}'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Хаах'),
        ),
      ],
    ),
  );
}

String _dateLabel(Object? value) {
  final date = clubDate(value);
  return date == null ? '—' : '${clubDay(date)} · ${clubTime(date)}';
}

class PlayerAssessmentCard extends StatelessWidget {
  const PlayerAssessmentCard({required this.item, super.key});

  final Map<String, dynamic> item;
  static const skills = {
    'serve': 'Сервис',
    'attack': 'Довтолгоо',
    'reception': 'Хүлээн авалт',
    'block': 'Хаалт',
    'setting': 'Дамжуулалт',
    'teamwork': 'Багийн ажиллагаа',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(ClubSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              item['assessed_on'] as String,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: ClubSpace.md),
            for (final skill in skills.entries) ...[
              Text('${skill.value} · ${item[skill.key]} / 5'),
              const SizedBox(height: ClubSpace.xs),
              LinearProgressIndicator(
                value: (item[skill.key] as num) / 5,
                semanticsLabel: skill.value,
              ),
              const SizedBox(height: ClubSpace.sm),
            ],
            if (item['notes'] case final String notes) Text(notes),
            if (item['goal'] case final String goal) Text('Зорилго · $goal'),
          ],
        ),
      ),
    );
  }
}

class GroupEnrollmentCard extends StatelessWidget {
  const GroupEnrollmentCard({required this.group, this.onApply, super.key});

  final Map<String, dynamic> group;
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = switch (group['status']) {
      'pending' => 'Хүсэлт илгээсэн',
      'approved' => 'Хүсэлтийг баталсан',
      'member' => 'Бүлгийн гишүүн',
      'declined' => 'Хүсэлтийг татгалзсан',
      _ => null,
    };
    final open =
        group['accepts_join_requests'] == true ||
        group['accepts_join_requests'] == 1;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(ClubSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(group['name'] as String, style: theme.textTheme.titleMedium),
            const SizedBox(height: ClubSpace.sm),
            if (status != null)
              Semantics(liveRegion: true, child: Text(status))
            else if (open)
              OutlinedButton.icon(
                onPressed: onApply,
                icon: const Icon(Icons.person_add_alt_outlined),
                label: const Text('Элсэх хүсэлт илгээх'),
              ),
          ],
        ),
      ),
    );
  }
}

class PlayerProgressChart extends StatefulWidget {
  const PlayerProgressChart({required this.months, super.key});

  final List<Map<String, dynamic>> months;

  @override
  State<PlayerProgressChart> createState() => _PlayerProgressChartState();
}

class _PlayerProgressChartState extends State<PlayerProgressChart> {
  String _skill = 'serve';

  double? _score(Object? value) => double.tryParse(value.toString());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final latest = widget.months.last;
    final pattern = RegExp(r'^(\d{4})-(\d{2})$');
    final months = <int, double>{};
    for (final month in widget.months) {
      final parts = pattern.firstMatch(month['month'].toString());
      final score = _score(month[_skill]);
      if (parts == null || score == null) continue;
      months[int.parse(parts[1]!) * 12 + int.parse(parts[2]!)] = score;
    }
    final values = months.isEmpty
        ? <double?>[]
        : [
            for (
              var month = months.keys.first;
              month <= months.keys.last;
              month++
            )
              months[month],
          ];
    final skills = PlayerAssessmentCard.skills;
    final radar = [for (final key in skills.keys) _score(latest[key])];
    final scoreLabel = radar.indexed
        .map(
          (entry) =>
              '${skills.values.elementAt(entry.$1)} ${entry.$2?.toStringAsFixed(1) ?? '—'}',
        )
        .join(', ');
    final firstMonth = widget.months.first['month'];
    final latestMonth = latest['month'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(ClubSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Сарын ахиц', style: theme.textTheme.titleLarge),
            const SizedBox(height: ClubSpace.md),
            DropdownButtonFormField<String>(
              initialValue: _skill,
              decoration: const InputDecoration(labelText: 'Ур чадвар'),
              items: [
                for (final skill in skills.entries)
                  DropdownMenuItem(value: skill.key, child: Text(skill.value)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _skill = value);
              },
            ),
            const SizedBox(height: ClubSpace.md),
            if (months.length < 2)
              const Text('Өөрчлөлт харахад хоёр өөр сарын үнэлгээ хэрэгтэй.')
            else ...[
              Semantics(
                image: true,
                label:
                    '${skills[_skill]} · $firstMonth–$latestMonth · '
                    '${months.values.map((value) => value.toStringAsFixed(1)).join(', ')}',
                child: CustomPaint(
                  size: const Size.fromHeight(116),
                  painter: _SkillChart(
                    values,
                    colors.primary,
                    colors.outlineVariant,
                  ),
                ),
              ),
              Text('$firstMonth – $latestMonth · 1–5'),
            ],
            const SizedBox(height: ClubSpace.lg),
            Text(
              'Сүүлийн үнэлсэн сар · $latestMonth',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: ClubSpace.sm),
            if (radar.every((value) => value != null))
              Semantics(
                image: true,
                label: scoreLabel,
                child: CustomPaint(
                  size: const Size.fromHeight(140),
                  painter: _SkillChart(
                    radar,
                    colors.primary,
                    colors.outlineVariant,
                    radar: true,
                  ),
                ),
              ),
            Wrap(
              spacing: ClubSpace.md,
              runSpacing: ClubSpace.xs,
              children: [
                for (final entry in radar.indexed)
                  Text(
                    '${skills.values.elementAt(entry.$1)} · '
                    '${entry.$2?.toStringAsFixed(1) ?? '—'}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SkillChart extends CustomPainter {
  const _SkillChart(this.values, this.accent, this.grid, {this.radar = false});

  final List<double?> values;
  final Color accent;
  final Color grid;
  final bool radar;

  @override
  void paint(Canvas canvas, Size size) {
    final guide = Paint()
      ..color = grid
      ..style = PaintingStyle.stroke;
    final trace = Paint()
      ..color = accent
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    if (radar) {
      final origin = size.center(Offset.zero);
      final radius = math.min(size.width, size.height) / 2 - ClubSpace.sm;
      Path polygon(List<double> scores) {
        final vertices = [
          for (final entry in scores.indexed)
            origin +
                Offset.fromDirection(
                  entry.$1 * 2 * math.pi / scores.length - math.pi / 2,
                  radius * entry.$2 / 5,
                ),
        ];
        return Path()..addPolygon(vertices, true);
      }

      for (final level in [1.0, 3.0, 5.0]) {
        canvas.drawPath(polygon(List.filled(values.length, level)), guide);
      }
      final shape = polygon(values.cast<double>());
      canvas.drawPath(shape, Paint()..color = accent.withValues(alpha: .16));
      canvas.drawPath(shape, trace);
      return;
    }

    const inset = ClubSpace.sm;
    final height = size.height - inset * 2;
    final width = size.width - inset * 2;
    for (var score = 1; score <= 5; score++) {
      final y = inset + height * (5 - score) / 4;
      canvas.drawLine(Offset(inset, y), Offset(inset + width, y), guide);
    }
    Offset? previous;
    for (final (index, value) in values.indexed) {
      if (value == null) {
        previous = null;
        continue;
      }
      final point = Offset(
        inset + index * width / (values.length - 1),
        inset + height * (5 - value) / 4,
      );
      if (previous != null) canvas.drawLine(previous, point, trace);
      canvas.drawCircle(point, 3, Paint()..color = accent);
      previous = point;
    }
  }

  @override
  bool shouldRepaint(_SkillChart oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.accent != accent ||
      oldDelegate.grid != grid ||
      oldDelegate.radar != radar;
}

class ClubHelpDialog extends StatelessWidget {
  const ClubHelpDialog({super.key});

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Тусламж'),
    scrollable: true,
    content: SizedBox(
      width: 460,
      child: Column(
        children: [
          for (final (question, answer) in const [
            (
              'Бүлэгт яаж элсэх вэ?',
              'Нүүрээс «Бүлэгт элсэх» цэсийг нээгээд элсэлт авч буй бүлэгт хүсэлт илгээнэ. Бүлгийн дасгалжуулагч эсвэл админ шийдвэрлэнэ.',
            ),
            (
              'Бэлтгэлийн суудлаа яаж захиалах вэ?',
              'Хуваариас бэлтгэлээ нээгээд «Бэлтгэлд бүртгүүлэх» товчийг дарна. Бэлтгэл эхлэхээс өмнө бүртгэлээ цуцалж болно.',
            ),
            (
              'QR код уншихгүй бол яах вэ?',
              'Нүүрийн «QR бүртгэл» хэсгээс «Код оруулах»-ыг сонгож, дасгалжуулагчийн өгсөн кодыг оруулна.',
            ),
            (
              'Төлбөрөө хаана шалгах вэ?',
              'Нүүрийн «Төлбөр» хэсэгт гишүүнчлэл, нэхэмжлэл, өмнөх төлбөрийн түүхээ харна.',
            ),
          ])
            ExpansionTile(
              title: Text(question),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    ClubSpace.md,
                    0,
                    ClubSpace.md,
                    ClubSpace.md,
                  ),
                  child: Text(answer),
                ),
              ],
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Хаах'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: const Text('Клубын мэдээлэл'),
      ),
    ],
  );
}
