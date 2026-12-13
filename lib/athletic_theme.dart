import 'package:flutter/material.dart';

abstract final class ClubSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const touch = 48.0;
}

abstract final class ClubRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
}

abstract final class ClubElevation {
  static const flat = 0.0;
  static const raised = 1.0;
  static const floating = 4.0;
}

Duration clubMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : const Duration(milliseconds: 190);

class ClubReveal extends StatelessWidget {
  const ClubReveal({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = clubMotion(context);
    if (duration == Duration.zero) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOut,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: .74 + .26 * value,
        child: Transform.translate(
          offset: Offset(0, 6 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class ClubSkeleton extends StatelessWidget {
  const ClubSkeleton({this.rows = 3, super.key});

  final int rows;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      label: 'Түр хүлээнэ үү',
      child: ClubReveal(
        child: Column(
          children: [
            for (var i = 0; i < rows; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: ClubSpace.sm),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(ClubSpace.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(
                          widthFactor: .42,
                          child: _bar(colors.surfaceContainerHighest),
                        ),
                        const SizedBox(height: ClubSpace.sm),
                        FractionallySizedBox(
                          widthFactor: .72,
                          child: _bar(colors.surfaceContainerLow),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bar(Color color) => Container(
    height: ClubSpace.md,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(ClubRadius.sm),
    ),
  );
}

abstract final class AthleticTheme {
  static const navy = Color(0xff101d32);
  static const blue = Color(0xff087fc8);
  static const action = Color(0xff086ca8);
  static const ice = Color(0xff38bdf8);
  static const gold = Color(0xffedbd60);
  static const brightGold = Color(0xffffc744);
  static const courtNavy = Color(0xff05192d);
  static const stadiumBlue = Color(0xff087fc8);
  static const stadiumGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xff0876bd), Color(0xff0065af)],
  );
  static const red = Color(0xffc93142);
  static const heroText = Color(0xffd7e6f5);
  static const nightGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xff163c61), navy, Color(0xff09182a)],
  );
  static const desktop = 1000.0;
  static const numbers = [FontFeature.tabularFigures()];
  static const photo = 'assets/club/volleyball.jpg';
  static const courtCover = 'assets/club/court-cover.jpg';
  static const courtAction = 'assets/club/court-action.jpg';
  static const onboardingCourt = 'assets/club/onboarding-court.png';

  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors = ColorScheme.fromSeed(
      seedColor: blue,
      brightness: brightness,
      primary: dark ? ice : action,
      onPrimary: dark ? navy : Colors.white,
      secondary: dark ? const Color(0xffa8c8e7) : const Color(0xff405d79),
      onSecondary: dark ? navy : Colors.white,
      tertiary: dark ? gold : const Color(0xff77500b),
      onTertiary: dark ? navy : Colors.white,
      primaryContainer: dark
          ? const Color(0xff263b57)
          : const Color(0xffdde8f2),
      onPrimaryContainer: dark
          ? const Color(0xffddf4ff)
          : const Color(0xff075687),
      surface: dark ? const Color(0xff1a2c44) : Colors.white,
      surfaceContainerLow: dark
          ? const Color(0xff15253b)
          : const Color(0xffedf3f8),
      surfaceContainerHighest: dark
          ? const Color(0xff263b57)
          : const Color(0xffdde8f2),
      onSurface: dark ? const Color(0xfff1f5f9) : navy,
      onSurfaceVariant: dark
          ? const Color(0xffabbdd2)
          : const Color(0xff526980),
      outline: dark ? const Color(0xff859ab1) : const Color(0xff6d849c),
      outlineVariant: dark ? const Color(0xff344861) : const Color(0xffd8e2ec),
      error: dark ? const Color(0xffffb2bb) : red,
      errorContainer: dark ? const Color(0xff452732) : const Color(0xffffecef),
      onErrorContainer: dark
          ? const Color(0xffffdce1)
          : const Color(0xff782235),
    );
    final base = ThemeData(
      colorScheme: colors,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: dark ? navy : const Color(0xfff0f4f8),
      visualDensity: VisualDensity.standard,
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(ClubRadius.md),
      borderSide: BorderSide(color: colors.outline),
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ClubRadius.md),
    );
    return base.copyWith(
      textTheme: base.textTheme
          .copyWith(
            headlineMedium: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -.55,
              height: 1.13,
            ),
            headlineSmall: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              letterSpacing: -.35,
              height: 1.16,
            ),
            titleLarge: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -.25,
            ),
            titleMedium: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            labelLarge: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            labelMedium: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
            labelSmall: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
            bodyLarge: const TextStyle(fontSize: 16, height: 1.4),
            bodyMedium: const TextStyle(fontSize: 14, height: 1.4),
            bodySmall: const TextStyle(fontSize: 12, height: 1.4),
          )
          .apply(
            fontFamily: 'Inter',
            bodyColor: colors.onSurface,
            displayColor: colors.onSurface,
          ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        titleSpacing: 16,
        backgroundColor: navy,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: dark ? ClubElevation.flat : ClubElevation.raised,
        shadowColor: const Color(0x24101d32),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ClubRadius.lg),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: buttonShape,
          minimumSize: const Size(48, 48),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: buttonShape,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: colors.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: buttonShape,
          minimumSize: const Size(48, 48),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size.square(ClubSpace.touch),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ClubRadius.md),
        ),
        side: BorderSide(color: colors.outline),
        backgroundColor: colors.surfaceContainerLow,
        selectedColor: colors.primaryContainer,
        labelStyle: TextStyle(
          color: colors.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        modalElevation: ClubElevation.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ClubRadius.xl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? colors.primaryContainer : navy,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: buttonShape,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        indicatorColor: colors.primaryContainer,
        elevation: ClubElevation.raised,
        surfaceTintColor: Colors.transparent,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(ClubRadius.sm),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLow,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        labelStyle: TextStyle(color: colors.onSurfaceVariant),
        prefixIconColor: colors.onSurfaceVariant,
        suffixIconColor: colors.onSurfaceVariant,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: ClubElevation.floating,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ClubRadius.xl),
        ),
      ),
    );
  }
}

class ClubMark extends StatelessWidget {
  const ClubMark({this.size = 32, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AthleticTheme.navy,
      shape: BoxShape.circle,
      border: Border.all(color: AthleticTheme.gold, width: 1.4),
    ),
    child: Icon(
      Icons.sports_volleyball_outlined,
      size: size * .65,
      color: Colors.white,
    ),
  );
}

class StadiumButton extends StatelessWidget {
  const StadiumButton({
    required this.onPressed,
    required this.child,
    this.pill = false,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(pill ? ClubRadius.xl : ClubRadius.md);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: onPressed == null ? null : AthleticTheme.stadiumGradient,
        borderRadius: radius,
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: radius),
          minimumSize: const Size(ClubSpace.touch, ClubSpace.touch),
        ),
        child: child,
      ),
    );
  }
}

class CourtBackdrop extends StatelessWidget {
  const CourtBackdrop({required this.horizontal, super.key});

  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final photo = Image.asset(
      horizontal ? AthleticTheme.courtAction : AthleticTheme.courtCover,
      fit: BoxFit.cover,
      alignment: horizontal ? const Alignment(.83, 0) : Alignment.topCenter,
      excludeFromSemantics: true,
    );
    final gradient = horizontal
        ? const LinearGradient(
            colors: [Color(0xfc0d213b), Color(0xdb0d213b), Color(0x090d213b)],
            stops: [0, .34, .80],
          )
        : const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xff101d32), Color(0xfa101d32), Color(0x00101d32)],
            stops: [0, .14, .68],
          );
    return Stack(
      fit: StackFit.expand,
      children: [
        photo,
        DecoratedBox(decoration: BoxDecoration(gradient: gradient)),
      ],
    );
  }
}

class ClubThemeButton extends StatelessWidget {
  const ClubThemeButton({required this.onPressed, this.brightness, super.key});

  final VoidCallback onPressed;
  final Brightness? brightness;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Өнгөний горим солих',
    onPressed: onPressed,
    icon: Icon(
      (brightness ?? Theme.of(context).brightness) == Brightness.dark
          ? Icons.light_mode_outlined
          : Icons.dark_mode_outlined,
      size: 21,
    ),
  );
}

class AthleticNav extends StatelessWidget {
  const AthleticNav({
    required this.index,
    required this.onSelect,
    this.unreadCount = 0,
    this.enabled = true,
    this.rail = false,
    super.key,
  });

  final int? index;
  final ValueChanged<int> onSelect;
  final int unreadCount;
  final bool enabled;
  final bool rail;

  static const _destinations = [
    ('Нүүр', Icons.home_outlined, Icons.home_rounded),
    ('Хуваарь', Icons.calendar_month_outlined, Icons.calendar_month_rounded),
    ('Клуб', Icons.sports_volleyball_outlined, Icons.sports_volleyball),
    (
      'Мэдэгдэл',
      Icons.notifications_none_outlined,
      Icons.notifications_rounded,
    ),
    ('Профайл', Icons.person_outline, Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const indices = [0, 1, 2, 3, 4];
    if (rail) {
      return Material(
        color: AthleticTheme.navy,
        child: Container(
          width: 190,
          padding: const EdgeInsets.fromLTRB(
            ClubSpace.md,
            ClubSpace.lg,
            ClubSpace.md,
            ClubSpace.lg,
          ),
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: Colors.white24)),
          ),
          child: ListView(
            children: [
              for (final i in indices)
                Padding(
                  padding: const EdgeInsets.only(bottom: ClubSpace.xs),
                  child: _button(context, i),
                ),
            ],
          ),
        ),
      );
    }
    return Material(
      color: colors.surface,
      elevation: ClubElevation.raised,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              for (final i in indices) Expanded(child: _button(context, i)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(BuildContext context, int i) {
    final (label, icon, selectedIcon) = _destinations[i];
    final colors = Theme.of(context).colorScheme;
    final active = i == index;
    final foreground = rail
        ? (active ? Colors.white : AthleticTheme.heroText)
        : (active ? colors.primary : colors.onSurfaceVariant);
    final destinationIcon = Icon(
      active ? selectedIcon : icon,
      color: foreground,
      size: 21,
    );
    final iconWithBadge = i == 3 && unreadCount > 0
        ? Badge.count(count: unreadCount, child: destinationIcon)
        : destinationIcon;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: rail ? 0 : 2),
      child: Semantics(
        selected: active,
        button: true,
        child: AnimatedContainer(
          duration: clubMotion(context),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: active && rail ? AthleticTheme.action : Colors.transparent,
            borderRadius: BorderRadius.circular(ClubRadius.md),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: enabled ? () => onSelect(i) : null,
              borderRadius: BorderRadius.circular(ClubRadius.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: ClubSpace.touch),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: rail ? 12 : 2,
                    vertical: 8,
                  ),
                  child: rail
                      ? Row(
                          children: [
                            iconWithBadge,
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                label,
                                style: TextStyle(
                                  color: foreground,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: clubMotion(context),
                              width: 40,
                              height: 30,
                              decoration: BoxDecoration(
                                color: active
                                    ? colors.primaryContainer
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(
                                  ClubRadius.md,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: iconWithBadge,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: foreground,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ClubActionIcon extends StatelessWidget {
  const ClubActionIcon({required this.icon, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(icon, size: 20, color: colors.onPrimaryContainer),
    );
  }
}

class ClubAction extends StatelessWidget {
  const ClubAction({
    required this.label,
    required this.icon,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: ClubSpace.md),
      minVerticalPadding: 8,
      horizontalTitleGap: 10,
      leading: ClubActionIcon(icon: icon),
      title: Text(label, style: Theme.of(context).textTheme.labelLarge),
      trailing: const Icon(Icons.chevron_right, size: 18),
      enabled: onTap != null,
      onTap: onTap,
    ),
  );
}

class ClubEmpty extends StatelessWidget {
  const ClubEmpty({required this.icon, required this.message, super.key});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(ClubSpace.lg),
        child: Row(
          children: [
            ClubActionIcon(icon: icon),
            const SizedBox(width: ClubSpace.md),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ClubStatus extends StatelessWidget {
  const ClubStatus(this.label, {this.tone, super.key});
  final String label;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final color = tone ?? Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: color.withValues(alpha: .09),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}
