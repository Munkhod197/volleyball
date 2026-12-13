import 'package:flutter/material.dart';

import 'athletic_theme.dart';

class ClubHomeBanner extends StatelessWidget {
  const ClubHomeBanner({required this.onOpen, this.wide = false, super.key});

  final VoidCallback? onOpen;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(ClubRadius.xl),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          const Positioned.fill(child: CourtBackdrop(horizontal: true)),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: wide ? 270 : 220),
            child: Padding(
              padding: EdgeInsets.all(wide ? ClubSpace.xl : ClubSpace.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Талбай дээр\nөөрийгөө нээ.',
                    style: text.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontSize: wide ? 42 : 31,
                      height: 1.03,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: wide ? 300 : 160),
                    child: Text(
                      'Өдөр бүр илүү хүчтэй, илүү чадварлаг.',
                      style: text.bodySmall?.copyWith(
                        color: AthleticTheme.heroText,
                      ),
                    ),
                  ),
                  const SizedBox(height: ClubSpace.md),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AthleticTheme.brightGold,
                      foregroundColor: AthleticTheme.navy,
                      minimumSize: const Size(0, ClubSpace.touch),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    iconAlignment: IconAlignment.end,
                    onPressed: onOpen,
                    label: const Text('Клубын тухай'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomeShortcut extends StatelessWidget {
  const HomeShortcut({
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: primary ? AthleticTheme.stadiumBlue : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ClubRadius.lg),
        side: BorderSide(
          color: primary ? AthleticTheme.action : colors.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: primary ? AthleticTheme.stadiumGradient : null,
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 86),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ClubSpace.xs,
                vertical: ClubSpace.md,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: 35,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: primary
                            ? Colors.white.withValues(alpha: .14)
                            : colors.primaryContainer,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        icon,
                        size: 20,
                        color: primary ? Colors.white : colors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: primary ? Colors.white : colors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ClubProfileHeader extends StatelessWidget {
  const ClubProfileHeader({
    required this.name,
    required this.initials,
    required this.subtitle,
    required this.attendance,
    required this.sessions,
    required this.groups,
    required this.onEdit,
    this.avatar,
    this.bio,
    super.key,
  });

  final String name;
  final String initials;
  final String subtitle;
  final double? attendance;
  final int? sessions;
  final int? groups;
  final VoidCallback? onEdit;
  final ImageProvider<Object>? avatar;
  final String? bio;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stats = [
      if (attendance != null) ('Ирц', '${attendance!.round()}%'),
      if (sessions != null) ('Бэлтгэл', '$sessions'),
      if (groups != null) ('Бүлэг', '$groups'),
    ];
    return ClubReveal(
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AthleticTheme.courtNavy,
              Color(0xff123a60),
              AthleticTheme.courtNavy,
            ],
            stops: [0, .55, .56],
          ),
          borderRadius: BorderRadius.circular(ClubRadius.xl),
        ),
        padding: const EdgeInsets.fromLTRB(
          ClubSpace.lg,
          ClubSpace.xs,
          ClubSpace.lg,
          ClubSpace.xl,
        ),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Профайл засах',
                color: Colors.white,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
            ),
            CircleAvatar(
              radius: 41,
              backgroundColor: Colors.white,
              child: CircleAvatar(
                radius: 39,
                backgroundColor: const Color(0xff244766),
                foregroundColor: Colors.white,
                foregroundImage: avatar,
                child: Text(
                  initials,
                  style: text.headlineMedium?.copyWith(color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              name,
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: ClubSpace.xs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: AthleticTheme.heroText),
            ),
            if (bio case final description? when description.isNotEmpty) ...[
              const SizedBox(height: ClubSpace.sm),
              Text(
                description,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: AthleticTheme.heroText),
              ),
            ],
            if (stats.isNotEmpty) ...[
              const SizedBox(height: ClubSpace.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (label, value) in stats)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white24),
                          color: Colors.white.withValues(alpha: .05),
                          borderRadius: BorderRadius.circular(ClubRadius.md),
                        ),
                        child: Column(
                          children: [
                            Text(
                              label,
                              textAlign: TextAlign.center,
                              style: text.labelSmall?.copyWith(
                                color: AthleticTheme.heroText,
                              ),
                            ),
                            Text(
                              value,
                              textAlign: TextAlign.center,
                              style: text.titleLarge?.copyWith(
                                color: Colors.white,
                                fontFeatures: AthleticTheme.numbers,
                              ),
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
