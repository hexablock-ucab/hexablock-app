import 'dart:math' as math;

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/onix_background.dart';
import '../common/onix/onix_buttons.dart';
import '../common/onix/onix_icons.dart';
import '../common/onix/sync_icon.dart';
import '../l10n/app_strings.dart';
import '../rendering/board_palette.dart';
import '../rendering/board_renderer.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_motion.dart';
import '../theme/onix_type.dart';

/// The home screen (FR-01, FR-19, spec §6.1 and §6.2): the brand with the
/// ranking, account and settings buttons, Continue, a carousel with one card
/// per registered game and its dots. It names no game: the cards come from
/// [HomeViewModel] and the thumbnails from the composition root.
class HomeScreen extends StatefulWidget {
  /// Creates the screen.
  const HomeScreen({
    required this.viewModel,
    required this.onOpenSettings,
    required this.onOpenGame,
    this.onContinue,
    this.onOpenAccount,
    this.onOpenLeaderboard,
    this.previews = const {},
    this.renderers = const {},
    super.key,
  });

  /// The game cards.
  final HomeViewModel viewModel;

  /// Opens the settings.
  final VoidCallback onOpenSettings;

  /// Opens the game of a card.
  final void Function(GameSummary game) onOpenGame;

  /// Continues the last game played (FR-19).
  final VoidCallback? onContinue;

  /// Opens the account screen (FR-11).
  final VoidCallback? onOpenAccount;

  /// Opens the leaderboard screen (FR-13).
  final VoidCallback? onOpenLeaderboard;

  /// The small board of each card, by game id (spec §6.2).
  final Map<String, BoardView> previews;

  /// The renderer that draws each game's thumbnail, by game id.
  final Map<String, IBoardRenderer> renderers;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final last = widget.viewModel.lastPlayed;
    return OnixScaffold(
      key: ScreenKeys.home,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context),
            if (last != null && widget.onContinue != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _ContinueCard(game: last, onTap: widget.onContinue!),
              ),
            Expanded(
              child: _Carousel(
                games: widget.viewModel.games,
                previews: widget.previews,
                renderers: widget.renderers,
                onOpenGame: widget.onOpenGame,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 8, 0),
      child: Row(
        children: [
          // At 360 the three buttons leave less room than the brand needs:
          // it scales down instead of losing «Suite» (NFR-07d).
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: strings.text('homeBrand')),
                    const TextSpan(text: ' '),
                    TextSpan(
                      text: strings.text('homeSuite'),
                      style: TextStyle(
                        color: colors.color('text-muted'),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                style: OnixType.brand.copyWith(color: colors.color('text')),
                maxLines: 1,
              ),
            ),
          ),
          if (widget.onOpenLeaderboard != null)
            OnixIconButton(
              key: ScreenKeys.leaderboardButton,
              label: strings.text('actionLeaderboard'),
              onPressed: widget.onOpenLeaderboard,
              icon: const StrokeIcon(OnixIcons.ranking),
            ),
          if (widget.onOpenAccount != null) _accountButton(strings),
          OnixIconButton(
            key: ScreenKeys.settingsButton,
            label: strings.text('actionSettings'),
            onPressed: widget.onOpenSettings,
            icon: const StrokeIcon(OnixIcons.settings),
          ),
        ],
      ),
    );
  }

  // The account button shows the sync state once signed in, and a person
  // for a guest; its label is the text the sync chip had (FR-15).
  Widget _accountButton(AppStrings strings) {
    final model = widget.viewModel;
    final signedIn = model.account.isSignedIn;
    final label = model.isSyncing
        ? strings.text('syncSyncing')
        : !signedIn
        ? strings.text('syncGuest')
        : switch (model.syncStatus) {
            SyncStatus.synced => strings.text('syncUpToDate'),
            SyncStatus.pending => strings.text('syncFailed'),
            SyncStatus.offline => strings.text('syncOffline'),
          };
    final look = !signedIn
        ? SyncLook.guest
        : model.isSyncing
        ? SyncLook.syncing
        : model.syncStatus == SyncStatus.synced
        ? SyncLook.synced
        : SyncLook.offline;
    return OnixIconButton(
      key: ScreenKeys.homeSyncChip,
      label: label,
      onPressed: () {
        if (signedIn && model.syncStatus == SyncStatus.pending) {
          model.syncNow();
        } else {
          widget.onOpenAccount?.call();
        }
      },
      icon: look == SyncLook.guest
          ? const StrokeIcon(OnixIcons.account)
          : SyncIcon(look, size: 22, strokeWidth: 1.7),
    );
  }
}

/// The saved level number of [game], or null for a game without levels.
int? _savedLevel(GameSummary game) => game.savedLevelId.isEmpty
    ? null
    : int.tryParse(game.savedLevelId.split('-').last);

/// The prototype's number format: groups of three with a space from 10 000.
String _number(int value) => value.abs() >= 10000
    ? '$value'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ')
    : '$value';

/// Continue (FR-19, spec §2.4): a card of min height 60 and radius 18 with
/// the title, what it continues, and an ivory 44 × 44 play button.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.game, required this.onTap});

  final GameSummary game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final name = strings.text(game.nameKey);
    final level = _savedLevel(game);
    final subtitle = level == null
        ? strings.text('homeContinueSubNoLevel', {'game': name})
        : strings.text('homeContinueSub', {'game': name, 'level': level});
    return Semantics(
      button: true,
      child: GestureDetector(
        key: ScreenKeys.continueCard,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.color('line')),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dark
                  ? const [Color(0xFF1A1C20), Color(0xFF141518)]
                  : [colors.color('surface-2'), colors.color('sheet-bottom')],
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.text('homeContinue'),
                      style: OnixType.button.copyWith(
                        color: colors.color('text'),
                        height: 1.45,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OnixType.body.copyWith(
                        fontSize: 13,
                        color: colors.color('text-muted'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.color('primary'),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: StrokeIcon(
                  OnixIcons.play,
                  size: 18,
                  strokeWidth: 0,
                  color: colors.color('text-on-accent'),
                  fill: colors.color('text-on-accent'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The carousel of game cards (spec §6.2): cards of 84 % of the width with
/// 12 between them, snapped to the centre as the prototype's
/// `scroll-snap-align: center` does, and the dots under it.
class _Carousel extends StatefulWidget {
  const _Carousel({
    required this.games,
    required this.previews,
    required this.renderers,
    required this.onOpenGame,
  });

  final List<GameSummary> games;
  final Map<String, BoardView> previews;
  final Map<String, IBoardRenderer> renderers;
  final void Function(GameSummary game) onOpenGame;

  @override
  State<_Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<_Carousel> {
  static const double _side = 16;
  static const double _gap = 12;

  final ScrollController _scroll = ScrollController();
  int _active = 0;
  double _cardWidth = 1;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_follow);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // The prototype picks the dot by rounding the scroll over a card step.
  void _follow() {
    final count = widget.games.length;
    if (count == 0) {
      return;
    }
    final index = (_scroll.offset / (_cardWidth + _gap)).round().clamp(
      0,
      count - 1,
    );
    if (index != _active) {
      setState(() => _active = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final games = widget.games;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final viewport = constraints.maxWidth;
              _cardWidth = (viewport - 2 * _side) * .84;
              return ListView.separated(
                key: ScreenKeys.homeCarousel,
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(_side, 16, _side, 6),
                physics: _CentreSnapPhysics(
                  _snaps(viewport, _cardWidth, games.length),
                ),
                itemCount: games.length,
                separatorBuilder: (_, _) => const SizedBox(width: _gap),
                itemBuilder: (context, index) => SizedBox(
                  width: _cardWidth,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 520),
                      child: _GameCard(
                        game: games[index],
                        preview: widget.previews[games[index].gameId],
                        renderer: widget.renderers[games[index].gameId],
                        onOpen: () => widget.onOpenGame(games[index]),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        _Dots(count: games.length, active: _active),
      ],
    );
  }

  // Where each card stops: centred in the viewport, within the scroll range.
  static List<double> _snaps(double viewport, double card, int count) {
    final end = 2 * _side + count * card + math.max(0, count - 1) * _gap;
    final max = math.max(0.0, end - viewport);
    return [
      for (var i = 0; i < count; i++)
        (_side + i * (card + _gap) + card / 2 - viewport / 2).clamp(0.0, max),
    ];
  }
}

/// Scroll physics that come to rest on one of [snaps], the next one in the
/// direction of a fling.
class _CentreSnapPhysics extends ScrollPhysics {
  const _CentreSnapPhysics(this.snaps, {super.parent});

  final List<double> snaps;

  @override
  _CentreSnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _CentreSnapPhysics(snaps, parent: buildParent(ancestor));

  double _target(ScrollMetrics position, double velocity) {
    final here = position.pixels;
    final still = toleranceFor(position).velocity;
    if (velocity > still) {
      return snaps.firstWhere((s) => s > here + 1, orElse: () => snaps.last);
    }
    if (velocity < -still) {
      return snaps.lastWhere((s) => s < here - 1, orElse: () => snaps.first);
    }
    return snaps.reduce((a, b) => (a - here).abs() <= (b - here).abs() ? a : b);
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (snaps.isEmpty ||
        position.outOfRange ||
        (velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final target = _target(position, velocity);
    if ((target - position.pixels).abs() < toleranceFor(position).distance) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }
}

/// One card of the carousel (spec §2.4, §6.2): name, tagline, thumbnail,
/// status line, saved-game chip and Play.
class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.game,
    required this.preview,
    required this.renderer,
    required this.onOpen,
  });

  final GameSummary game;
  final BoardView? preview;
  final IBoardRenderer? renderer;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final status = _status(strings, game);
    final board = preview;
    final painter = renderer;
    return GestureDetector(
      key: ScreenKeys.gameCard(game.gameId),
      behavior: HitTestBehavior.opaque,
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: colors.color('line')),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark
                ? const [Color(0xFF17191C), Color(0xFF0F1012)]
                : [colors.color('surface'), colors.color('sheet-bottom')],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.text(game.nameKey),
              style: OnixType.cardTitle.copyWith(color: colors.color('text')),
            ),
            const SizedBox(height: 8),
            Text(
              strings.text(game.rulesKey),
              style: OnixType.body.copyWith(color: colors.color('text-muted')),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: board == null || painter == null
                  ? const SizedBox.shrink()
                  : _Thumbnail(board: board, renderer: painter),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 24),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OnixType.subtitle.copyWith(
                        color: colors.color('primary-deep'),
                        fontFeatures: OnixType.tabular,
                      ),
                    ),
                  ),
                  if (game.hasSavedGame)
                    OnixChip(
                      strings.text('savedGameBadge'),
                      key: ScreenKeys.savedGameBadge(game.gameId),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            OnixButton(
              key: ScreenKeys.gamePlay(game.gameId),
              label: strings.text('actionPlay'),
              onPressed: onOpen,
            ),
          ],
        ),
      ),
    );
  }

  // The status line: the best score of an endless game, or the saved level
  // and the stars earned of a level game.
  static String _status(AppStrings strings, GameSummary game) {
    if (!game.hasLevels) {
      return game.hasBest
          ? strings.text('homeBest', {
              'score': _number(game.best['score'] ?? 0),
            })
          : '';
    }
    final level = _savedLevel(game);
    return [
      if (level != null) strings.text('levelNumber', {'level': level}),
      if (game.hasBest)
        strings.text('homeStars', {'stars': game.best['stars'] ?? 0}),
    ].join(' · ');
  }
}

/// A small board with tiles, drawn by the game's own renderer, in the
/// prototype's 280 × 230 frame of at most 260 high.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.board, required this.renderer});

  final BoardView board;
  final IBoardRenderer renderer;

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(
          constraints.maxWidth / 280,
          math.min(constraints.maxHeight, 260) / 230,
        );
        return Center(
          child: ExcludeSemantics(
            child: CustomPaint(
              size: Size(280 * scale, 230 * scale),
              painter: _ThumbnailPainter(board, renderer, palette),
            ),
          ),
        );
      },
    );
  }
}

class _ThumbnailPainter extends CustomPainter {
  _ThumbnailPainter(this.board, this.renderer, this.palette);

  final BoardView board;
  final IBoardRenderer renderer;
  final Map<String, Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    // The prototype's boards take about 85 % of the frame.
    final space = size * .85;
    canvas
      ..save()
      ..translate(
        (size.width - space.width) / 2,
        (size.height - space.height) / 2,
      );
    renderer.fitted(board, space).paint(canvas, board, palette, false);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ThumbnailPainter old) =>
      old.board != board || old.palette != palette;
}

/// One dot per card (spec §2.4): 6 × 6 in white at 20 %; the active one is
/// 18 wide and ivory, animated in 200 ms.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              AnimatedContainer(
                key: ScreenKeys.carouselDot(i),
                duration: OnixMotion.dot,
                curve: OnixMotion.easeOutCubic,
                width: i == active ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: i == active
                      ? colors.color('primary')
                      : dark
                      ? const Color(0x33FFFFFF)
                      : colors.color('line-strong'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
