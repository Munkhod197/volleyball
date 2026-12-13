import 'package:flutter/material.dart';

import 'athletic_theme.dart';

class ClubWelcome extends StatelessWidget {
  const ClubWelcome({
    required this.controller,
    required this.form,
    required this.links,
    required this.registering,
    required this.showIntro,
    required this.onStart,
    this.onThemeChange,
    super.key,
  });

  final ScrollController controller;
  final Widget form;
  final List<Widget> links;
  final bool registering;
  final bool showIntro;
  final VoidCallback onStart;
  final VoidCallback? onThemeChange;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 820;
      if (!wide && showIntro) {
        return _OpeningCourt(onStart: onStart, onThemeChange: onThemeChange);
      }

      final dark = AthleticTheme.build(Brightness.dark);
      return Theme(
        data: dark,
        child: ColoredBox(
          color: AthleticTheme.courtNavy,
          child: SafeArea(
            child: SingleChildScrollView(
              controller: controller,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(
                horizontal: wide ? ClubSpace.xxl : ClubSpace.lg,
                vertical: ClubSpace.md,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 1060 : 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (wide)
                        Row(
                          children: [
                            const ClubMark(),
                            const SizedBox(width: ClubSpace.sm),
                            Expanded(
                              child: Text(
                                'UB Volleyball Club',
                                style: dark.textTheme.titleMedium,
                              ),
                            ),
                            if (onThemeChange != null)
                              ClubThemeButton(
                                onPressed: onThemeChange!,
                                brightness: Theme.of(context).brightness,
                              ),
                          ],
                        )
                      else if (onThemeChange != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: ClubThemeButton(
                            onPressed: onThemeChange!,
                            brightness: Theme.of(context).brightness,
                          ),
                        ),
                      if (wide) const SizedBox(height: ClubSpace.md),
                      Material(
                        color: wide
                            ? const Color(0xff0b233a)
                            : AthleticTheme.courtNavy,
                        shape: RoundedRectangleBorder(
                          side: wide
                              ? const BorderSide(color: Color(0xff344861))
                              : BorderSide.none,
                          borderRadius: BorderRadius.circular(ClubRadius.lg),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: wide
                            ? Table(
                                columnWidths: const {
                                  0: FlexColumnWidth(),
                                  1: FlexColumnWidth(1.15),
                                },
                                children: [
                                  TableRow(
                                    children: [
                                      const TableCell(
                                        verticalAlignment:
                                            TableCellVerticalAlignment.fill,
                                        child: _CourtCover(),
                                      ),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 464,
                                        ),
                                        child: Center(
                                          child: Padding(
                                            padding: const EdgeInsets.all(
                                              ClubSpace.xl,
                                            ),
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                maxWidth: 412,
                                              ),
                                              child: form,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : Stack(
                                children: [
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    child: KeyedSubtree(
                                      key: ValueKey(registering),
                                      child: _AuthBackdrop(
                                        registering: registering,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      ClubSpace.sm,
                                      ClubSpace.md,
                                      ClubSpace.sm,
                                      ClubSpace.xl,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        if (registering)
                                          const SizedBox(height: 122)
                                        else ...[
                                          const Center(
                                            child: ClubMark(size: 70),
                                          ),
                                          const SizedBox(height: ClubSpace.md),
                                          Text(
                                            'UB Volleyball Club',
                                            textAlign: TextAlign.center,
                                            style: dark.textTheme.titleLarge,
                                          ),
                                          const SizedBox(height: ClubSpace.xl),
                                        ],
                                        form,
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: ClubSpace.md),
                      const Divider(height: 1),
                      Wrap(alignment: WrapAlignment.center, children: links),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _AuthBackdrop extends StatelessWidget {
  const _AuthBackdrop({required this.registering});

  final bool registering;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: SizedBox(
      height: registering ? 232 : 215,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              registering
                  ? AthleticTheme.courtAction
                  : AthleticTheme.onboardingCourt,
            ),
            fit: BoxFit.cover,
            alignment: registering
                ? const Alignment(.84, .15)
                : const Alignment(1, -.48),
            opacity: registering ? .85 : .32,
          ),
        ),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x1105192d), AthleticTheme.courtNavy],
              stops: [.18, 1],
            ),
          ),
        ),
      ),
    ),
  );
}

class _OpeningCourt extends StatelessWidget {
  const _OpeningCourt({required this.onStart, this.onThemeChange});

  final VoidCallback onStart;
  final VoidCallback? onThemeChange;

  @override
  Widget build(BuildContext context) => Theme(
    data: AthleticTheme.build(Brightness.dark),
    child: Material(
      color: AthleticTheme.courtNavy,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            AthleticTheme.onboardingCourt,
            fit: BoxFit.cover,
            alignment: const Alignment(0, -.25),
            excludeFromSemantics: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x6605192d),
                  Colors.transparent,
                  Color(0xff05192d),
                ],
                stops: [0, .44, .91],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, bounds) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: bounds.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (onThemeChange != null)
                            Align(
                              alignment: Alignment.centerRight,
                              child: ClubThemeButton(
                                onPressed: onThemeChange!,
                                brightness: Theme.of(context).brightness,
                              ),
                            ),
                          const Center(child: ClubMark(size: 64)),
                          const SizedBox(height: ClubSpace.sm),
                          const Text(
                            'UB Volleyball Club',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: 180),
                          const Text(
                            'Волейболын шинэ түвшинд тавтай морил.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 30,
                              height: 1.06,
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: ClubSpace.md),
                          const Text(
                            'Сургалт • Хөгжил • Багийн сэтгэлгээ',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AthleticTheme.heroText),
                          ),
                          const SizedBox(height: ClubSpace.xl),
                          StadiumButton(
                            onPressed: onStart,
                            pill: true,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Эхлэх'),
                                SizedBox(width: ClubSpace.sm),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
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
        ],
      ),
    ),
  );
}

class _CourtCover extends StatelessWidget {
  const _CourtCover();
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AthleticTheme.navy,
    child: Stack(
      alignment: Alignment.bottomLeft,
      children: [
        const Positioned.fill(child: CourtBackdrop(horizontal: false)),
        Padding(
          padding: const EdgeInsets.all(ClubSpace.xxl),
          child: ClubReveal(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: ClubSpace.xl,
                  height: 3,
                  color: AthleticTheme.gold,
                ),
                const SizedBox(height: ClubSpace.sm),
                Text(
                  'Талбай дээр\nөөрийгөө нээ.',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontSize: 42,
                    height: 1.08,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
