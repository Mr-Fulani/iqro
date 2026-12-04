part of 'onboarding_screen.dart';

/// The dark the photo pages fade into, and their accent.
const _heroNight = Color(0xFF04120F);
const _heroGold = Color(0xFFE2B665);
const _glass = Color(0x66061C26);

const _photoWelcome = 'assets/onboarding/welcome.webp';
const _photoWelcomeNight = 'assets/player_backgrounds/desert-night.webp';
const _photoQuran = 'assets/onboarding/tour_quran.webp';
const _photoAudio = 'assets/onboarding/tour_audio.webp';
const _photoStudy = 'assets/onboarding/tour_study.webp';
const _photoDaily = 'assets/onboarding/tour_daily.webp';
const _photoMemorization = 'assets/onboarding/goal_memorization.webp';
const _photoDua = 'assets/onboarding/goal_dua.webp';
const _photoPrayer = 'assets/onboarding/prayer.webp';
const _photoReminders = 'assets/player_backgrounds/palm-oasis.webp';
const _photoAnalytics = 'assets/player_backgrounds/sea-dawn.webp';
const _photoDone = 'assets/onboarding/done.webp';

/// Over the photo: the steps as thin bars, then back or the brand, and skip.
class _Header extends StatelessWidget {
  const _Header({
    required this.index,
    required this.total,
    required this.onBack,
    required this.onSkipTour,
  });

  final int index;
  final int total;
  final VoidCallback? onBack;
  final VoidCallback? onSkipTour;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
      child: Column(
        children: <Widget>[
          Semantics(
            label: context.l10n.onboardingStepOf(index + 1, total),
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: List<Widget>.generate(total, (item) {
                    return Expanded(
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: item <= index
                              ? Colors.white
                              : Colors.white.withValues(alpha: .36),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: Row(
              children: <Widget>[
                if (onBack != null)
                  IconButton(
                    key: const Key('onboarding-back'),
                    tooltip: context.l10n.back,
                    onPressed: onBack,
                    style: IconButton.styleFrom(
                      backgroundColor: _glass,
                      foregroundColor: Colors.white,
                    ),
                    icon: const BackButtonIcon(),
                  )
                else ...<Widget>[
                  const SizedBox(width: 8),
                  const IqroAnimatedLogo(size: 34),
                  const SizedBox(width: 8),
                  ExcludeSemantics(
                    child: Text(
                      arabic ? 'إقرأ' : 'IQRO',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        letterSpacing: arabic ? 0 : 2,
                      ),
                    ),
                  ),
                ],
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: onSkipTour == null
                        ? null
                        : TextButton(
                            key: const Key('onboarding-skip-tour'),
                            onPressed: onSkipTour,
                            style: TextButton.styleFrom(
                              backgroundColor: _glass,
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                            ),
                            child: Text(
                              context.l10n.onboardingSkipTour,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: iqroLandscapeContentWidth - 40,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final (index, child) in children.indexed) ...<Widget>[
                if (index > 0) const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: child,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A photo that drifts closer once, slowly; still under "reduce motion".
class _SlowZoom extends StatefulWidget {
  const _SlowZoom({required this.child});

  final Widget child;

  @override
  State<_SlowZoom> createState() => _SlowZoomState();
}

class _SlowZoomState extends State<_SlowZoom>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );
  late final _scale = Tween<double>(
    begin: 1,
    end: 1.07,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

/// A photo over the upper part of the screen that fades into the dark the
/// text sits on. The text scrolls when it is taller than the screen.
class _HeroPage extends StatelessWidget {
  const _HeroPage({
    required this.asset,
    required this.child,
    this.alignment = Alignment.center,
  });

  final String asset;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const ColoredBox(color: _heroNight),
        Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            widthFactor: 1,
            heightFactor: .62,
            child: _SlowZoom(
              child: Image.asset(
                asset,
                fit: BoxFit.cover,
                alignment: alignment,
                width: double.infinity,
                height: double.infinity,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                Color(0x9904120F),
                Color(0x0004120F),
                Color(0x0004120F),
                Color(0xCC04120F),
                _heroNight,
              ],
              stops: <double>[0, .16, .26, .48, .62],
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final inset = top + 84;
            return SingleChildScrollView(
              padding: EdgeInsetsDirectional.fromSTEB(20, inset, 20, 12),
              child: SafeArea(
                top: false,
                bottom: false,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, constraints.maxHeight - inset - 12),
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: iqroLandscapeContentWidth - 40,
                      ),
                      child: DefaultTextStyle.merge(
                        style: const TextStyle(color: Colors.white),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

TextStyle? _heroTitle(ThemeData theme) =>
    theme.textTheme.displaySmall?.copyWith(
      color: Colors.white,
      shadows: const <Shadow>[
        Shadow(color: Color(0x73000000), blurRadius: 18, offset: Offset(0, 2)),
      ],
    );

/// A question step: its photo as a band on top, the step on a sheet over it.
class _StepFrame extends StatelessWidget {
  const _StepFrame({
    required this.photo,
    required this.title,
    required this.body,
    required this.child,
    this.photoAlignment = Alignment.center,
    this.top,
  });

  final String photo;
  final Alignment photoAlignment;
  final Widget? top;
  final String title;
  final String body;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inset = MediaQuery.paddingOf(context).top;
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 500);
    return LayoutBuilder(
      builder: (context, constraints) {
        final photoHeight =
            inset + (constraints.maxHeight * .22).clamp(104.0, 176.0);
        const overlap = 28.0;
        return SingleChildScrollView(
          child: Stack(
            children: <Widget>[
              SizedBox(
                height: photoHeight,
                width: double.infinity,
                child: ExcludeSemantics(
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      AnimatedSwitcher(
                        duration: motion,
                        layoutBuilder: (current, previous) => Stack(
                          fit: StackFit.expand,
                          children: <Widget>[...previous, ?current],
                        ),
                        child: Image.asset(
                          photo,
                          key: ValueKey<String>(photo),
                          fit: BoxFit.cover,
                          alignment: photoAlignment,
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Color(0x9904120F),
                              Color(0x1A04120F),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: photoHeight - overlap),
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0,
                      constraints.maxHeight - photoHeight + overlap,
                    ),
                  ),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(overlap),
                    ),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 24,
                        offset: Offset(0, -8),
                      ),
                    ],
                  ),
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 20, 20),
                  // On a tablet the step keeps the width of a page.
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: iqroLandscapeContentWidth - 40,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: theme.textTheme.headlineMedium,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              body,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (top != null) ...<Widget>[
                              top!,
                              const SizedBox(height: 16),
                            ],
                            child,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.selected,
    required this.onTap,
    required this.child,
    this.choiceKey,
    this.check = true,
    this.padding = const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
  });

  final bool selected;
  final VoidCallback? onTap;
  final Widget child;
  final Key? choiceKey;
  final bool check;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: IqroCard(
        key: choiceKey,
        onTap: onTap,
        color: selected ? scheme.primaryContainer : null,
        borderColor: selected ? scheme.primary : null,
        padding: padding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Row(
            children: <Widget>[
              Expanded(child: child),
              if (selected && check) ...<Widget>[
                const SizedBox(width: 8),
                Icon(Icons.check_circle, color: scheme.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A choice on a photo page: dark glass, ivory when selected.
class _GlassChoice extends StatelessWidget {
  const _GlassChoice({
    required this.choiceKey,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final Key choiceKey;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ink = selected ? const Color(0xFF0A2B24) : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        key: choiceKey,
        color: selected ? const Color(0xFFFFFDF8) : _glass,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected
                ? Colors.white
                : Colors.white.withValues(alpha: .38),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (selected) ...<Widget>[
                    Icon(Icons.check_rounded, size: 20, color: ink),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: ink),
                      child: child,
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

class _LanguageStep extends StatelessWidget {
  const _LanguageStep({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final night = theme.brightness == Brightness.dark;
    Widget choice((String, String, String) language) {
      final (code, name, _) = language;
      return _GlassChoice(
        choiceKey: Key('onboarding-language-$code'),
        selected: selected == code,
        onTap: () => onSelected(code),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              name,
              textAlign: TextAlign.center,
              textDirection: code == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              style: theme.textTheme.titleMedium?.copyWith(
                color: selected == code
                    ? const Color(0xFF0A2B24)
                    : Colors.white,
              ),
            ),
            if (code == 'ar')
              Text(
                l10n.onboardingRtl,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: selected == code
                      ? const Color(0xFF3E4A44)
                      : Colors.white.withValues(alpha: .8),
                ),
              ),
          ],
        ),
      );
    }

    return _HeroPage(
      asset: night ? _photoWelcomeNight : _photoWelcome,
      alignment: night ? Alignment.center : const Alignment(.4, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(l10n.onboardingWelcomeTitle, style: _heroTitle(theme)),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.onboardingWelcomeBody,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.white.withValues(alpha: .9),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.chooseLanguage,
            style: theme.textTheme.labelLarge?.copyWith(
              color: Colors.white.withValues(alpha: .82),
            ),
          ),
          const SizedBox(height: 10),
          for (var row = 0; row < _languages.length; row += 2) ...<Widget>[
            if (row > 0) const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: choice(_languages[row])),
                  const SizedBox(width: 10),
                  Expanded(child: choice(_languages[row + 1])),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            l10n.onboardingLanguageHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: .74),
            ),
          ),
        ],
      ),
    );
  }
}

class _TourStep extends StatelessWidget {
  const _TourStep({
    required this.controller,
    required this.slide,
    required this.onSlide,
  });

  final PageController controller;
  final int slide;
  final ValueChanged<int> onSlide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final slides = <_TourSlideData>[
      _TourSlideData(
        _photoQuran,
        const Alignment(-.3, 0),
        l10n.onboardingTourQuranTitle,
        <String>[
          l10n.onboardingTourQuran1,
          l10n.onboardingTourQuran2,
          l10n.onboardingTourQuran3,
        ],
      ),
      _TourSlideData(
        _photoAudio,
        Alignment.topCenter,
        l10n.onboardingTourAudioTitle,
        <String>[
          l10n.onboardingTourAudio1,
          l10n.onboardingTourAudio2,
          l10n.onboardingTourAudio3,
        ],
      ),
      _TourSlideData(
        _photoStudy,
        Alignment.topCenter,
        l10n.onboardingTourStudyTitle,
        <String>[
          l10n.onboardingTourStudy1,
          l10n.onboardingTourStudy2,
          l10n.onboardingTourStudy3,
        ],
      ),
      _TourSlideData(
        _photoDaily,
        const Alignment(.45, 0),
        l10n.onboardingTourDailyTitle,
        <String>[
          l10n.onboardingTourDaily1,
          l10n.onboardingTourDaily2,
          l10n.onboardingTourDaily3,
        ],
      ),
    ];
    return Column(
      children: <Widget>[
        Expanded(
          child: PageView(
            controller: controller,
            onPageChanged: onSlide,
            children: <Widget>[for (final item in slides) _TourSlide(item)],
          ),
        ),
        Semantics(
          label: l10n.onboardingSlideOf(slide + 1, _tourSlides),
          liveRegion: true,
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(_tourSlides, (index) {
                return AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  width: index == slide ? 24 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: index == slide
                        ? Colors.white
                        : Colors.white.withValues(alpha: .34),
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _TourSlideData {
  const _TourSlideData(this.photo, this.alignment, this.title, this.points);

  final String photo;
  final Alignment alignment;
  final String title;
  final List<String> points;
}

class _TourSlide extends StatelessWidget {
  const _TourSlide(this.data);

  final _TourSlideData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _HeroPage(
      asset: data.photo,
      alignment: data.alignment,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(data.title, style: _heroTitle(theme)),
          ),
          const SizedBox(height: 14),
          for (final point in data.points)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 8, end: 12),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: _heroGold,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      point,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: .94),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanStep extends StatelessWidget {
  const _PlanStep({
    required this.goal,
    required this.unit,
    required this.target,
    required this.onGoal,
    required this.onUnit,
    required this.onTarget,
  });

  final String goal;
  final DailyUnit unit;
  final int target;
  final ValueChanged<String> onGoal;
  final ValueChanged<DailyUnit> onUnit;
  final ValueChanged<int> onTarget;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final goals = <(String, String, String)>[
      ('reading', _photoQuran, l10n.goalReading),
      ('memorization', _photoMemorization, l10n.goalMemorization),
      ('prayer', _photoDaily, l10n.goalPrayer),
      ('dua', _photoDua, l10n.goalDua),
    ];
    final max = switch (unit) {
      DailyUnit.minutes => 60,
      DailyUnit.pages => 30,
      DailyUnit.ayahs => 50,
    };
    // Large text: one goal per row, two would break words.
    final single = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    Widget tile((String, String, String) item) {
      final (code, photo, label) = item;
      return _Choice(
        choiceKey: Key('onboarding-goal-$code'),
        selected: goal == code,
        onTap: () => onGoal(code),
        check: single,
        padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 10, 8),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Image.asset(
                photo,
                width: 46,
                height: 46,
                cacheWidth: 184,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final selected = goals.firstWhere(
      (item) => item.$1 == goal,
      orElse: () => goals.first,
    );
    final segments = SegmentedButton.styleFrom(
      selectedBackgroundColor: theme.colorScheme.primary,
      selectedForegroundColor: theme.colorScheme.onPrimary,
    );
    return _StepFrame(
      photo: selected.$2,
      title: l10n.onboardingGoalTitle,
      body: l10n.onboardingGoalBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (single)
            for (final item in goals) ...<Widget>[
              tile(item),
              const SizedBox(height: 10),
            ]
          else
            for (var row = 0; row < goals.length; row += 2) ...<Widget>[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: tile(goals[row])),
                    const SizedBox(width: 10),
                    Expanded(child: tile(goals[row + 1])),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 8),
          IqroEyebrow(l10n.onboardingDailyNorm),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<DailyUnit>(
              segments: <ButtonSegment<DailyUnit>>[
                ButtonSegment(
                  value: DailyUnit.minutes,
                  label: Text(l10n.minutes),
                ),
                ButtonSegment(value: DailyUnit.pages, label: Text(l10n.pages)),
                ButtonSegment(value: DailyUnit.ayahs, label: Text(l10n.ayahs)),
              ],
              selected: <DailyUnit>{unit},
              onSelectionChanged: (value) => onUnit(value.first),
              showSelectedIcon: false,
              style: segments,
            ),
          ),
          const SizedBox(height: 14),
          IqroCard(
            color: context.iqroColors.sand,
            borderColor: Colors.transparent,
            child: Column(
              children: <Widget>[
                Text(
                  _planAmount(l10n, unit, target),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                Slider(
                  value: target.clamp(1, max).toDouble(),
                  min: 1,
                  max: max.toDouble(),
                  divisions: max - 1,
                  label: '$target',
                  semanticFormatterCallback: (value) =>
                      _planAmount(l10n, unit, value.round()),
                  onChanged: (value) => onTarget(value.round()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Hint(l10n.guestNote),
        ],
      ),
    );
  }
}

class _PrayerStep extends StatelessWidget {
  const _PrayerStep({
    required this.setup,
    required this.methodCode,
    required this.asrMethod,
    required this.location,
    required this.locating,
    required this.error,
    required this.onUseLocation,
    required this.onChooseCity,
    required this.onMethod,
    required this.onAsr,
    required this.onOpenLocationSettings,
    required this.onOpenAppSettings,
  });

  final OnboardingPrayerSetup? setup;
  final String? methodCode;
  final String asrMethod;
  final PrayerLocation? location;
  final bool locating;
  final Object? error;
  final VoidCallback onUseLocation;
  final VoidCallback onChooseCity;
  final ValueChanged<String> onMethod;
  final ValueChanged<String> onAsr;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onOpenAppSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final setup = this.setup;
    final methods = setup?.methods ?? const <PrayerMethod>[];
    final ready = methods.isNotEmpty && !locating;
    final cityName = location?.cityId == null
        ? null
        : location!.placeName(locale);
    final fromDevice = location != null && cityName == null;
    return _StepFrame(
      photo: _photoPrayer,
      photoAlignment: const Alignment(.5, 0),
      title: l10n.onboardingPrayerTitle,
      body: l10n.onboardingPrayerBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (setup == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (methods.isEmpty) ...<Widget>[
            IqroStatusBanner(
              icon: Icons.cloud_off_outlined,
              title: l10n.offline,
              message: l10n.onboardingPrayerOffline,
              color: context.iqroColors.sand,
            ),
          ] else ...<Widget>[
            _LocationOption(
              optionKey: const Key('onboarding-use-location'),
              icon: Icons.my_location_outlined,
              title: l10n.onboardingUseLocation,
              subtitle: l10n.onboardingUseLocationHint,
              selected: fromDevice,
              busy: locating,
              onTap: ready ? onUseLocation : null,
            ),
            const SizedBox(height: 10),
            _LocationOption(
              optionKey: const Key('onboarding-choose-city'),
              icon: Icons.search,
              title: l10n.onboardingChooseCity,
              subtitle: cityName ?? l10n.onboardingChooseCityHint,
              selected: cityName != null,
              busy: false,
              onTap: ready ? onChooseCity : null,
            ),
            if (location != null) ...<Widget>[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.onboardingLocationSelected(
                    cityName ?? l10n.currentLocation,
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
            if (error != null) ...<Widget>[
              const SizedBox(height: 12),
              _LocationError(
                error: error!,
                onOpenLocationSettings: onOpenLocationSettings,
                onOpenAppSettings: onOpenAppSettings,
              ),
            ],
            const SizedBox(height: 22),
            IqroEyebrow(l10n.asrCalculation),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: <ButtonSegment<String>>[
                  ButtonSegment(
                    value: 'standard',
                    label: Text(l10n.asrStandard),
                  ),
                  ButtonSegment(value: 'hanafi', label: Text(l10n.asrHanafi)),
                ],
                selected: <String>{asrMethod},
                onSelectionChanged: (value) => onAsr(value.single),
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: theme.colorScheme.primary,
                  selectedForegroundColor: theme.colorScheme.onPrimary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            _Hint(
              asrMethod == 'hanafi' ? l10n.asrHanafiHint : l10n.asrStandardHint,
            ),
            const SizedBox(height: 20),
            // Rebuilt when a new place brings its usual method.
            KeyedSubtree(
              key: ValueKey<String?>(methodCode),
              child: DropdownButtonFormField<String>(
                key: const Key('onboarding-method'),
                initialValue: methodCode,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.calculationMethod),
                items: methods
                    .map(
                      (method) => DropdownMenuItem<String>(
                        value: method.code,
                        child: Text(
                          method.nameFor(locale),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) {
                  if (value != null) onMethod(value);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LocationOption extends StatelessWidget {
  const _LocationOption({
    required this.optionKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.busy,
    required this.onTap,
  });

  final Key optionKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Choice(
      choiceKey: optionKey,
      selected: selected,
      onTap: onTap,
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 20,
            backgroundColor: theme.colorScheme.primaryContainer,
            foregroundColor: theme.colorScheme.primary,
            child: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(icon, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                _Hint(subtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationError extends StatelessWidget {
  const _LocationError({
    required this.error,
    required this.onOpenLocationSettings,
    required this.onOpenAppSettings,
  });

  final Object error;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onOpenAppSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final code = error is ApiException ? (error as ApiException).code : null;
    final color = context.iqroColors.sand;
    return switch (code) {
      'location_disabled' => IqroStatusBanner(
        icon: Icons.location_off_outlined,
        title: l10n.locationServicesDisabled,
        message: l10n.locationServicesDisabledBody,
        actionLabel: l10n.settings,
        onAction: onOpenLocationSettings,
        color: color,
      ),
      'location_denied' => IqroStatusBanner(
        icon: Icons.location_disabled_outlined,
        title: l10n.locationPermissionRequired,
        message: l10n.locationPermissionRequiredBody,
        color: color,
      ),
      'location_denied_forever' => IqroStatusBanner(
        icon: Icons.location_disabled_outlined,
        title: l10n.locationPermissionRequired,
        message: l10n.locationDenied,
        actionLabel: l10n.settings,
        onAction: onOpenAppSettings,
        color: color,
      ),
      _ => IqroStatusBanner(
        icon: Icons.location_searching_outlined,
        title: l10n.locationUnavailable,
        message: l10n.prayerCalculationFailed,
        color: color,
      ),
    };
  }
}

class _RemindersStep extends StatelessWidget {
  const _RemindersStep({
    required this.remindPrayers,
    required this.permission,
    required this.blocked,
    required this.onRemindPrayers,
    this.onOpenSettings,
  });

  final bool remindPrayers;
  final ReminderPermission? permission;
  final bool blocked;
  final ValueChanged<bool> onRemindPrayers;

  /// Opens the system settings where notifications were refused (iOS).
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final names = <String>[
      l10n.fajr,
      l10n.dhuhr,
      l10n.asr,
      l10n.maghrib,
      l10n.isha,
    ].join(', ');
    return _StepFrame(
      photo: _photoReminders,
      top: ExcludeSemantics(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/brand/iqro-logo.png',
                    width: 36,
                    height: 36,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l10n.dhuhr, style: theme.textTheme.titleSmall),
                      Text(
                        l10n.onboardingPreviewBody,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.notifications_active_outlined,
                  color: scheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
      title: l10n.onboardingRemindersTitle,
      body: l10n.onboardingRemindersBody,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          IqroCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: SwitchListTile.adaptive(
              key: const Key('onboarding-five-prayers'),
              value: remindPrayers,
              onChanged: onRemindPrayers,
              title: Text(l10n.onboardingFivePrayers),
              subtitle: Text(names),
            ),
          ),
          if (permission == ReminderPermission.granted) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Icon(Icons.check_circle_outline, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.onboardingNotificationsOn)),
              ],
            ),
          ] else if (blocked) ...<Widget>[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: IqroStatusBanner(
                icon: Icons.notifications_off_outlined,
                title: l10n.notificationAccess,
                message: l10n.onboardingNotificationsBlocked,
                color: context.iqroColors.sand,
                actionLabel: onOpenSettings == null
                    ? null
                    : l10n.onboardingOpenSettings,
                onAction: onOpenSettings,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReminderSoundStep extends StatelessWidget {
  const _ReminderSoundStep({required this.on, required this.onToggle});

  final bool on;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _StepFrame(
      photo: _photoReminders,
      title: l10n.onboardingSoundTitle,
      body: on ? l10n.onboardingSoundOn : l10n.onboardingSoundBody,
      child: IqroCard(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: SwitchListTile.adaptive(
          key: const Key('onboarding-reminder-sound'),
          value: on,
          onChanged: (_) => onToggle(),
          title: Text(l10n.onboardingSoundSwitch),
        ),
      ),
    );
  }
}

class _ExactRemindersStep extends StatelessWidget {
  const _ExactRemindersStep();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final steps = <String>[
      l10n.onboardingExactStep1,
      l10n.onboardingExactStep2,
      l10n.onboardingExactStep3,
    ];
    return _StepFrame(
      photo: _photoReminders,
      title: l10n.onboardingExactTitle,
      body: l10n.onboardingExactBody,
      child: IqroCard(
        child: Column(
          children: <Widget>[
            for (final (index, text) in steps.indexed)
              Padding(
                padding: EdgeInsets.only(top: index == 0 ? 0 : 12),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: context.iqroColors.sand,
                      foregroundColor: theme.colorScheme.onSurface,
                      child: Text(
                        '${index + 1}',
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(text, style: theme.textTheme.bodyLarge),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsStep extends StatelessWidget {
  const _AnalyticsStep({required this.consent, required this.onPolicy});

  final AnalyticsConsent? consent;
  final VoidCallback onPolicy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    Widget row(IconData icon, Color color, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
    return _StepFrame(
      photo: _photoAnalytics,
      title: l10n.analyticsTitle,
      body: l10n.analyticsCardText,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          IqroCard(
            child: Column(
              children: <Widget>[
                row(
                  Icons.check,
                  theme.colorScheme.primary,
                  l10n.onboardingAnalyticsCounts,
                ),
                row(
                  Icons.close,
                  theme.colorScheme.secondary,
                  l10n.onboardingAnalyticsNever,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onPolicy,
            icon: const Icon(Icons.open_in_new, size: 18),
            label: Text(l10n.analyticsPolicy),
          ),
          if (consent != null) ...<Widget>[
            const SizedBox(height: 4),
            _Hint(
              consent == AnalyticsConsent.granted
                  ? l10n.analyticsStateGranted
                  : l10n.analyticsStateDenied,
            ),
          ],
        ],
      ),
    );
  }
}

class _DoneStep extends StatelessWidget {
  const _DoneStep({required this.rows});

  final List<(String, String, bool)> rows;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return _HeroPage(
      asset: _photoDone,
      alignment: const Alignment(.3, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(l10n.onboardingDoneTitle, style: _heroTitle(theme)),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.onboardingDoneBody,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.white.withValues(alpha: .9),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: _glass,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withValues(alpha: .24)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: <Widget>[
                for (final (index, (label, value, ok)) in rows.indexed) ...[
                  if (index > 0)
                    Divider(
                      height: 1,
                      color: Colors.white.withValues(alpha: .16),
                    ),
                  MergeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              label,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: .78),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              value,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: ok ? Colors.white : _heroGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          // First launch: an account already on the phone signs in with one
          // tap. Hidden until Google sign-in is configured on the server.
          const GoogleSignInButton(
            trySilentSignIn: true,
            showSignedInAs: true,
            padding: EdgeInsets.only(bottom: 14),
          ),
          Text(
            l10n.onboardingDoneHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: .74),
            ),
          ),
        ],
      ),
    );
  }
}
