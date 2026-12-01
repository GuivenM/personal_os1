import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/text.dart';
import '../../core/models/app_module.dart';
import '../../core/models/month_recap_model.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/modules_provider.dart';
import 'providers/recap_providers.dart';

const _palettes = <List<Color>>[
  [Color(0xFF6C5CE7), Color(0xFF3B2F9E)],
  [Color(0xFF00B894), Color(0xFF0A6E5A)],
  [Color(0xFFF59E0B), Color(0xFFC2410C)],
  [Color(0xFFEC4899), Color(0xFF7C2D8E)],
  [Color(0xFF0EA5E9), Color(0xFF1E3A8A)],
];

/// Your month as full-screen cards you tap through, like a story: one big
/// number per card, a closing note, then done. Not a module: always there.
class RecapStoryScreen extends ConsumerWidget {
  const RecapStoryScreen({super.key, required this.month});

  /// `YYYY-MM`.
  final String month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recap = ref.watch(monthRecapProvider(month));

    return Scaffold(
      backgroundColor: const Color(0xFF14121F),
      body: recap.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 20),
              Text('Preparing your recap…', style: TextStyle(color: Colors.white70)),
            ],
          ),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Could not load this recap.', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => ref.invalidate(monthRecapProvider(month)),
                child: const Text('Retry'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white70),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
        data: (r) => _Story(recap: r, modules: ref.watch(enabledModulesProvider)),
      ),
    );
  }
}

class _SlideSpec {
  const _SlideSpec(this.colors, this.build);

  final List<Color> colors;

  /// `active` is true while this card is the one on screen (drives the animations).
  final Widget Function(bool active) build;
}

class _Story extends ConsumerStatefulWidget {
  const _Story({required this.recap, required this.modules});

  final MonthRecap recap;
  final Set<AppModule> modules;

  @override
  ConsumerState<_Story> createState() => _StoryState();
}

class _StoryState extends ConsumerState<_Story> with SingleTickerProviderStateMixin {
  final _pages = PageController();
  final _confetti = ConfettiController(duration: const Duration(seconds: 3));
  late final AnimationController _timer = AnimationController(vsync: this, duration: const Duration(seconds: 7));
  late final List<_SlideSpec> _slides = _buildSlides(widget.recap, widget.modules);
  int _page = 0;

  bool get _isLast => _page == _slides.length - 1;

  @override
  void initState() {
    super.initState();
    _timer.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_isLast) _goTo(_page + 1);
    });
    _timer.forward();
  }

  @override
  void dispose() {
    _timer.dispose();
    _pages.dispose();
    _confetti.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    _pages.animateToPage(index, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
  }

  void _onPageChanged(int index) {
    setState(() => _page = index);
    if (_isLast) {
      _timer.value = 1;
      _confetti.play();
      _markSeen();
    } else {
      _timer.forward(from: 0);
    }
  }

  void _markSeen() {
    if (widget.recap.partial) return; // a preview doesn't count as watched
    ref.read(storageServiceProvider).writeCache(recapSeenKey(widget.recap.month), '1');
    ref.invalidate(recapBannerMonthProvider);
  }

  void _close() {
    _markSeen();
    Navigator.of(context).pop();
  }

  void _next() => _isLast ? _close() : _goTo(_page + 1);

  void _previous() {
    if (_page > 0) {
      _goTo(_page - 1);
    } else {
      _timer.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final width = MediaQuery.of(context).size.width;
            details.globalPosition.dx < width * 0.3 ? _previous() : _next();
          },
          onLongPressStart: (_) => _timer.stop(), // hold to read at your pace
          onLongPressEnd: (_) {
            if (!_isLast) _timer.forward();
          },
          child: PageView(
            controller: _pages,
            onPageChanged: _onPageChanged,
            children: [
              for (var i = 0; i < _slides.length; i++)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _slides[i].colors,
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 72, 28, 36),
                      child: _slides[i].build(i == _page),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          for (var i = 0; i < _slides.length; i++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: AnimatedBuilder(
                                  animation: _timer,
                                  builder: (context, _) => ClipRRect(
                                    borderRadius: BorderRadius.circular(2),
                                    child: LinearProgressIndicator(
                                      value: i < _page ? 1 : (i == _page ? _timer.value : 0),
                                      minHeight: 3,
                                      backgroundColor: Colors.white24,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: _close,
                    ),
                  ],
                ),
                if (widget.recap.partial)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, top: 4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(12)),
                      child: const Text(
                        'Preview — the month is not over yet.',
                        style: TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confetti,
            blastDirectionality: BlastDirectionality.explosive,
            numberOfParticles: 28,
            gravity: 0.25,
            colors: const [Colors.white, Color(0xFFF59E0B), Color(0xFF00B894), Color(0xFFEC4899)],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------

  /// The cards, in order. A card only exists when it has something to say and,
  /// for optional modules, when the module is switched on.
  List<_SlideSpec> _buildSlides(MonthRecap r, Set<AppModule> modules) {
    final slides = <_SlideSpec>[];
    List<Color> next() => _palettes[slides.length % _palettes.length];
    int pct(double rate) => (rate * 100).round();

    // 1. Intro
    slides.add(_SlideSpec(next(), (active) {
      return _SlideFrame(
        active: active,
        icon: Icons.auto_awesome,
        kicker: 'Your monthly recap',
        hero: Text(
          '${monthNameOf(r.month)} ${yearOf(r.month)}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900, height: 1.1),
        ),
        lines: const ["Let's look back at your month.", 'Tap to continue, hold to pause.'],
      );
    }));

    if (!r.hasData) {
      slides.add(_SlideSpec(next(), (active) {
        return _SlideFrame(
          active: active,
          icon: Icons.hourglass_empty,
          kicker: 'Nothing yet',
          hero: const Text(
            'Nothing to show yet. Complete a few blocks and come back.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, height: 1.3),
          ),
          lines: const [],
        );
      }));
    } else {
      // 2. Blocks
      slides.add(_SlideSpec(next(), (active) {
        final delta = r.blocksDone - r.prevDone;
        return _SlideFrame(
          active: active,
          icon: Icons.check_circle_outline,
          kicker: 'Blocks',
          hero: _Counter(value: r.blocksDone, active: active, label: 'blocks done'),
          lines: [
            if (r.blocksRate != null) 'You completed ${pct(r.blocksRate!)}% of what you planned.',
            if (r.perfectDays > 0) 'Perfect days: ${r.perfectDays}',
            if (r.prevDone > 0)
              delta > 0
                  ? 'That is $delta more than last month.'
                  : (delta < 0 ? '${-delta} fewer than last month.' : 'The same as last month.'),
          ],
        );
      }));

      // 3. Streak
      if (r.bestStreak >= 2) {
        slides.add(_SlideSpec(next(), (active) {
          return _SlideFrame(
            active: active,
            icon: Icons.local_fire_department_outlined,
            kicker: 'Best streak',
            hero: _Counter(value: r.bestStreak, active: active, label: 'days in a row — your best streak this month'),
            lines: const [],
          );
        }));
      }

      // 4. Weekdays
      if (r.bestWeekday != null && r.bestWeekdayRate != null) {
        slides.add(_SlideSpec(next(), (active) {
          return _SlideFrame(
            active: active,
            icon: Icons.calendar_today_outlined,
            kicker: 'Your strongest day',
            hero: Text(
              weekdayNameOf(r.bestWeekday!),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 54, fontWeight: FontWeight.w900),
            ),
            lines: [
              'You completed ${pct(r.bestWeekdayRate!)}% of your ${weekdayNameOf(r.bestWeekday!)} blocks.',
              if (r.worstWeekday != null && r.worstWeekdayRate != null)
                'Hardest day: ${weekdayNameOf(r.worstWeekday!)} (${pct(r.worstWeekdayRate!)}%).',
            ],
          );
        }));
      }

      // 5. Books
      if (modules.contains(AppModule.books) && r.finishedBooks.isNotEmpty) {
        slides.add(_SlideSpec(next(), (active) {
          return _SlideFrame(
            active: active,
            icon: Icons.menu_book_outlined,
            kicker: 'Books',
            hero: _Counter(value: r.finishedBooks.length, active: active, label: 'books finished'),
            lines: [for (final b in r.finishedBooks.take(3)) b.title],
          );
        }));
      }

      // 6. Quit tracker
      if (modules.contains(AppModule.quit) &&
          r.quitCleanDays != null &&
          (r.quitCleanDays! > 0 || r.quitCravingsHeld > 0)) {
        slides.add(_SlideSpec(next(), (active) {
          return _SlideFrame(
            active: active,
            icon: Icons.shield_outlined,
            kicker: 'Quit tracker',
            hero: _Counter(value: r.quitCleanDays!, active: active, label: 'days clean'),
            lines: [
              if (r.quitCravingsHeld > 0) 'You held on through ${r.quitCravingsHeld} cravings.',
              if (r.quitSlips > 0) 'A slip is part of the road. You kept going.',
            ],
          );
        }));
      }

      // 7. Other modules, only if switched on and there is something to say
      void counterSlide(IconData icon, String kicker, int value, String label) {
        slides.add(_SlideSpec(next(), (active) {
          return _SlideFrame(
            active: active,
            icon: icon,
            kicker: kicker,
            hero: _Counter(value: value, active: active, label: label),
            lines: const [],
          );
        }));
      }

      if (modules.contains(AppModule.journal) && r.journalEntries > 0) {
        counterSlide(Icons.edit_note_outlined, 'Journal', r.journalEntries, 'journal entries');
      }
      if (modules.contains(AppModule.learning) && r.learningMinutes > 0) {
        counterSlide(Icons.school_outlined, 'Learning', r.learningMinutes, 'minutes of learning');
      }
      if (modules.contains(AppModule.music) && r.musicMinutes > 0) {
        counterSlide(Icons.music_note_outlined, 'Music', r.musicMinutes, 'minutes of music');
      }
      if (modules.contains(AppModule.spiritual) && r.spiritualDays > 0) {
        counterSlide(Icons.self_improvement_outlined, 'Spiritual', r.spiritualDays, 'days of practice');
      }
      if (modules.contains(AppModule.health) && r.healthDays > 0) {
        counterSlide(Icons.favorite_outline, 'Health', r.healthDays, 'days of health check-ins');
      }
    }

    // Last: a short note, then done.
    slides.add(_SlideSpec(next(), (active) {
      return _SlideFrame(
        active: active,
        icon: Icons.favorite_border,
        kicker: 'A word to finish',
        hero: Text(
          r.ai ?? 'Thanks for showing up. See you next month.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w600, height: 1.5),
        ),
        lines: const [],
        footer: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF14121F)),
          onPressed: _close,
          child: const Text('Done'),
        ),
      );
    }));

    return slides;
  }
}

/// Common layout of a card: icon, small title, the big thing, a few lines.
/// Fades and slides in when the card becomes the active one.
class _SlideFrame extends StatelessWidget {
  const _SlideFrame({
    required this.active,
    required this.icon,
    required this.kicker,
    required this.hero,
    required this.lines,
    this.footer,
  });

  final bool active;
  final IconData icon;
  final String kicker;
  final Widget hero;
  final List<String> lines;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: active ? 1 : 0,
      duration: const Duration(milliseconds: 500),
      child: AnimatedSlide(
        offset: active ? Offset.zero : const Offset(0, 0.04),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 44, color: Colors.white70),
            const SizedBox(height: 14),
            Text(kicker, style: const TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            hero,
            const SizedBox(height: 22),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  line,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.4),
                ),
              ),
            if (footer != null) ...[const SizedBox(height: 24), footer!],
          ],
        ),
      ),
    );
  }
}

/// A big number that counts up when its card appears.
class _Counter extends StatelessWidget {
  const _Counter({required this.value, required this.active, required this.label});

  final int value;
  final bool active;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: active ? value.toDouble() : 0),
          duration: Duration(milliseconds: active ? 1100 : 200),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Text(
            '${v.round()}',
            style: const TextStyle(color: Colors.white, fontSize: 96, fontWeight: FontWeight.w900, height: 1),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
