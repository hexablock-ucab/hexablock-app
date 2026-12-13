import 'package:flutter/animation.dart';

/// Animation curves (§4.1) and timing/motion constants (§4.2, §2.4, §6.3, §6.6,
/// Table 8) of the Ónix visual direction.
///
/// Every duration in `app/lib/` lives here; `tool/architecture-rules.json`
/// forbids literal `Duration(...)` outside this file.
abstract final class OnixMotion {
  // ── Curves (§4.1) ──────────────────────────────────────────────────────────

  /// `Cubic(0, 0, 1, 1)` — drop-preview fade, sync icon rotation.
  static const Curve linear = Curves.linear;

  /// `Cubic(0.215, 0.61, 0.355, 1)` — default enter and settle motion.
  static const Curve easeOutCubic = Curves.easeOutCubic;

  /// `Cubic(0.55, 0.055, 0.675, 0.19)` — sheet dismiss, tile shrink/clear.
  static const Curve easeInCubic = Curves.easeInCubic;

  /// `Cubic(0.645, 0.045, 0.355, 1)` — Sort flights, anticipation, undo, hint,
  /// defeat dim veil.
  static const Curve easeInOutCubic = Curves.easeInOutCubic;

  /// `Cubic(0.55, 0.085, 0.68, 0.53)` — score orbs accelerating to the HUD.
  static const Curve easeInQuad = Curves.easeInQuad;

  /// `Cubic(0.175, 0.885, 0.32, 1.275)` — settle bounce, HUD punch, stars,
  /// tray refill, Merge spawn.
  static const Curve easeOutBack = Curves.easeOutBack;

  /// `Cubic(0.23, 1, 0.32, 1)` — reserved for future use (§4.1).
  static const Curve easeOutQuint = Curves.easeOutQuint;

  // ── Screens & sheets (§4.2, §2.4) ──────────────────────────────────────────

  /// Screen transition (200 ms).
  static const Duration screen = Duration(milliseconds: 200);

  /// Open bottom sheet (280 ms).
  static const Duration sheetIn = Duration(milliseconds: 280);

  /// Close bottom sheet (180 ms).
  static const Duration sheetOut = Duration(milliseconds: 180);

  /// Primary button press scale transition (§2.4, 120 ms).
  static const Duration buttonPress = Duration(milliseconds: 120);

  /// Settings/pause switch transition (§2.4, 180 ms).
  static const Duration toggle = Duration(milliseconds: 180);

  /// Home carousel page indicator dot transition (§2.4, 200 ms).
  static const Duration dot = Duration(milliseconds: 200);

  // ── Drag, lift & tray (§4.2) ───────────────────────────────────────────────

  /// Lift a piece or stack (120 ms).
  static const Duration lift = Duration(milliseconds: 120);

  /// Height (px) of a lifted piece above the finger.
  static const double liftY = 56;

  /// Elevation multiplier (× R) of a dragged piece above its drop shadow.
  static const double liftElev = 0.9;

  /// Scale of a lifted stack in Hexa Sort.
  static const double liftScale = 1.04;

  /// Valid/invalid drop preview fade-in (90 ms).
  static const Duration hover = Duration(milliseconds: 90);

  /// Drop and settle onto target (150 ms).
  static const Duration drop = Duration(milliseconds: 150);

  /// Return rejected piece to tray (220 ms).
  static const Duration back = Duration(milliseconds: 220);

  /// Tray refill piece entrance (220 ms).
  static const Duration trayIn = Duration(milliseconds: 220);

  /// Stagger between refilled tray pieces (90 ms).
  static const Duration trayStagger = Duration(milliseconds: 90);

  // ── Score, orbs & HUD (§4.2, §6.3) ─────────────────────────────────────────

  /// Floating "+N" score text duration (520 ms).
  static const Duration plus = Duration(milliseconds: 520);

  /// Vertical rise (px) of floating "+N" text.
  static const double plusRise = 28;

  /// Score counter roll duration (600 ms).
  static const Duration roll = Duration(milliseconds: 600);

  /// HUD stat punch scale duration (220 ms).
  static const Duration punch = Duration(milliseconds: 220);

  /// Score orb flight in Sort and Lines (450 ms).
  static const Duration orb = Duration(milliseconds: 450);

  /// Score orb flight in Merge (380 ms).
  static const Duration orbMerge = Duration(milliseconds: 380);

  /// Stagger between simultaneous orbs (100 ms).
  static const Duration orbStagger = Duration(milliseconds: 100);

  /// Sync icon full 360° rotation loop (§6.3, 1200 ms).
  static const Duration syncSpin = Duration(milliseconds: 1200);

  /// Shortest life of a particle (420 ms).
  static const Duration burst = Duration(milliseconds: 420);

  /// How much longer a particle may live (200 ms).
  static const Duration burstSpread = Duration(milliseconds: 200);

  /// Life of the sparks around a merged tile (380 ms).
  static const Duration spark = Duration(milliseconds: 380);

  /// Score roll of a placed piece in Lines (300 ms).
  static const Duration rollPlaced = Duration(milliseconds: 300);

  /// Periodic HUD timer refresh interval (1 s).
  static const Duration clockTick = Duration(seconds: 1);

  // ── Hexa Sort (§4.2) ───────────────────────────────────────────────────────

  /// Single tile flight during a Sort transfer (260 ms).
  static const Duration sortFly = Duration(milliseconds: 260);

  /// Stagger between tiles flying in a Sort transfer (45 ms).
  static const Duration sortStagger = Duration(milliseconds: 45);

  /// Arc apex height multiplier (× cell width) above the taller stack.
  static const double sortArc = 0.75;

  /// Anticipation brighten before removing a 10+ block (200 ms).
  static const Duration sortAntic = Duration(milliseconds: 200);

  /// Single tile shrink during block removal (110 ms).
  static const Duration sortTile = Duration(milliseconds: 110);

  /// Stagger between tiles removed from a block (60 ms).
  static const Duration sortStep = Duration(milliseconds: 60);

  /// Reduced-motion cross-fade for Sort transfer (160 ms).
  static const Duration sortFade = Duration(milliseconds: 160);

  // ── Hexa Lines (§4.2) ──────────────────────────────────────────────────────

  /// Per-cell settle bounce after placing in Lines (160 ms).
  static const Duration lineLand = Duration(milliseconds: 160);

  /// Stagger between cells settling in Lines (15 ms).
  static const Duration lineLandStagger = Duration(milliseconds: 15);

  /// Pause between the seat and the line clear in Lines (120 ms).
  static const Duration lineWait = Duration(milliseconds: 120);

  /// Additive flash before clearing lines (80 ms).
  static const Duration lineFlash = Duration(milliseconds: 80);

  /// Delay per hex-distance ring in the clear wave (30 ms).
  static const Duration lineStep = Duration(milliseconds: 30);

  /// Per-cell clear pop and shrink duration (180 ms).
  static const Duration lineShrink = Duration(milliseconds: 180);

  /// Impact hit-stop pause on multi-line combos (60 ms).
  static const Duration hitStop = Duration(milliseconds: 60);

  /// Stage shake duration on combos (140 ms).
  static const Duration shake = Duration(milliseconds: 140);

  /// How late a sound may start (300 ms): later it would not go with what
  /// the player sees.
  static const Duration soundDelay = Duration(milliseconds: 300);

  /// Stage shake amplitude in px.
  static const double shakeAmp = 3;

  /// Combo/streak label entrance (160 ms).
  static const Duration labelIn = Duration(milliseconds: 160);

  /// Combo/streak label hold (500 ms).
  static const Duration labelHold = Duration(milliseconds: 500);

  /// Combo/streak label exit (260 ms).
  static const Duration labelOut = Duration(milliseconds: 260);

  // ── Hexa Merge (§4.2, §6.6) ────────────────────────────────────────────────

  /// Reduced-motion Merge slide, without stretch (80 ms).
  static const Duration mReducedSlide = Duration(milliseconds: 80);

  /// Reduced-motion merge flash and new-tile fade-in (120 ms).
  static const Duration mReducedFade = Duration(milliseconds: 120);

  /// Tile slide duration (120 ms).
  static const Duration mSlide = Duration(milliseconds: 120);

  /// Merge bump pulse duration (180 ms).
  static const Duration mBump = Duration(milliseconds: 180);

  /// Extra impact delay for merges ≥ 128 (25 ms).
  static const Duration mHit = Duration(milliseconds: 25);

  /// Stagger between multiple merges in one move (25 ms).
  static const Duration mStagger = Duration(milliseconds: 25);

  /// Wait after slide before spawning a new tile (80 ms).
  static const Duration mSpawnDelay = Duration(milliseconds: 80);

  /// New tile spawn bounce (180 ms).
  static const Duration mSpawn = Duration(milliseconds: 180);

  /// Expanding hex ring (≥ 256) and 2048 toast entrance (360 ms).
  static const Duration mRing = Duration(milliseconds: 360);

  /// Undo/redo transition in Merge and Fit (200 ms).
  static const Duration undo = Duration(milliseconds: 200);

  /// 2048 milestone toast hold duration (2400 ms).
  static const Duration toast = Duration(milliseconds: 2400);

  /// 2048 milestone toast exit fade (§6.6, 260 ms).
  static const Duration toastOut = Duration(milliseconds: 260);

  // ── Hexa Fit (§4.2) ────────────────────────────────────────────────────────

  /// 60° tray rotation duration (160 ms).
  static const Duration fRot = Duration(milliseconds: 160);

  /// Magnet snap onto target figure (140 ms).
  static const Duration fSnap = Duration(milliseconds: 140);

  /// Diagonal sheen sweep after snapping (280 ms).
  static const Duration fSheen = Duration(milliseconds: 280);

  /// Pause before the completion wave (150 ms).
  /// Reduced-motion light of a completed Fit figure (200 ms).
  static const Duration fReducedWave = Duration(milliseconds: 200);

  static const Duration fWaitWin = Duration(milliseconds: 150);

  /// Stagger per column in the completion wave (30 ms).
  static const Duration fWaveStep = Duration(milliseconds: 30);

  /// Lift-and-flash cycle per cell in the completion wave (220 ms).
  static const Duration fWaveCell = Duration(milliseconds: 220);

  /// Vertical lift (px) per cell during the completion wave.
  static const double fWaveLift = 6;

  // ── End states & HUD stars (§4.2) ──────────────────────────────────────────

  /// Delay before stars and score roll in the result sheet (300 ms).
  static const Duration winDelay = Duration(milliseconds: 300);

  /// Single result star entrance (320 ms).
  static const Duration starIn = Duration(milliseconds: 320);

  /// Life of the sparks of a result star (420 ms).
  static const Duration starSpark = Duration(milliseconds: 420);

  /// Stagger between result stars (260 ms).
  static const Duration starStagger = Duration(milliseconds: 260);

  /// Score count-up duration in the result sheet (900 ms).
  static const Duration scoreCount = Duration(milliseconds: 900);

  /// Pause before a lost Merge game ends (400 ms).
  static const Duration mLoseWait = Duration(milliseconds: 400);

  /// Pull of the particles and sparks, in px/s² halved as in the
  /// prototype's `260·t²`.
  static const double gravity = 260;

  /// Loading: the left column comes in (120 ms).
  static const Duration splashLeft = Duration(milliseconds: 120);

  /// Loading: the right column comes in (210 ms).
  static const Duration splashRight = Duration(milliseconds: 210);

  /// Loading: each column moving (220 ms).
  static const Duration splashPiece = Duration(milliseconds: 220);

  /// Loading: the bar falls (360 ms).
  static const Duration splashBar = Duration(milliseconds: 360);

  /// Loading: the bar falling (200 ms).
  static const Duration splashBarIn = Duration(milliseconds: 200);

  /// Loading: the name appears (420 ms).
  static const Duration splashName = Duration(milliseconds: 420);

  /// Loading: the name fading in (200 ms).
  static const Duration splashNameIn = Duration(milliseconds: 200);

  /// Loading: the sheen starts (580 ms).
  static const Duration splashSheen = Duration(milliseconds: 580);

  /// Loading: the sheen crossing (280 ms).
  static const Duration splashSheenIn = Duration(milliseconds: 280);

  /// Loading: the snap of the bar landing (440 ms).
  static const Duration splashSnap = Duration(milliseconds: 440);

  /// Loading: the segments show (1000 ms).
  static const Duration splashSlow = Duration(milliseconds: 1000);

  /// Loading: one round of the segments (1200 ms).
  static const Duration splashSegments = Duration(milliseconds: 1200);

  /// Loading: delay between segments (200 ms).
  static const Duration splashSegmentStep = Duration(milliseconds: 200);

  /// Loading: the home screen takes over (1300 ms).
  static const Duration splashEnd = Duration(milliseconds: 1300);

  /// Defeat: the tiles start to go dark (150 ms).
  static const Duration loseOff = Duration(milliseconds: 150);

  /// Defeat: each tile going dark (520 ms).
  static const Duration loseCell = Duration(milliseconds: 520);

  /// Defeat: delay per step from the centre (35 ms).
  static const Duration loseStep = Duration(milliseconds: 35);

  /// Defeat: the message appears (520 ms).
  static const Duration loseMessage = Duration(milliseconds: 520);

  /// Defeat: the message coming in (280 ms).
  static const Duration loseMessageIn = Duration(milliseconds: 280);

  /// Defeat: the tray goes dark (570 ms).
  static const Duration loseTray = Duration(milliseconds: 570);

  /// Defeat: the sheet rises (1700 ms).
  static const Duration loseSheet = Duration(milliseconds: 1700);

  /// Defeat with reduced motion: the sheet rises (1400 ms).
  static const Duration loseSheetReduced = Duration(milliseconds: 1400);

  /// Defeat with reduced motion: all go dark (120 ms).
  static const Duration loseOffReduced = Duration(milliseconds: 120);

  /// Defeat with reduced motion: the darkening (200 ms).
  static const Duration loseCellReduced = Duration(milliseconds: 200);

  /// Defeat with reduced motion: the message (200 ms).
  static const Duration loseMessageReduced = Duration(milliseconds: 200);

  /// Defeat with reduced motion: its fade (120 ms).
  static const Duration loseMessageInReduced = Duration(milliseconds: 120);

  /// Defeat: time in which a tap is ignored (250 ms).
  static const Duration loseTapGuard = Duration(milliseconds: 250);

  /// HUD star loss pulse duration (240 ms).
  static const Duration hudStar = Duration(milliseconds: 240);

  // ── Idle hint & gestures (§4.2, §13) ───────────────────────────────────────

  /// Wait before showing the first-move idle hint (6000 ms).
  static const Duration hintWait = Duration(milliseconds: 6000);

  /// Duration of one idle-hint demonstration cycle (2400 ms).
  static const Duration hintCycle = Duration(milliseconds: 2400);

  /// The hand of the idle hint appears (250 ms).
  static const Duration hintIn = Duration(milliseconds: 250);

  /// It presses the piece (200 ms).
  static const Duration hintPress = Duration(milliseconds: 200);

  /// It carries the piece to its target (1000 ms).
  static const Duration hintCarry = Duration(milliseconds: 1000);

  /// It lets the piece go (300 ms).
  static const Duration hintRelease = Duration(milliseconds: 300);

  /// It leaves (400 ms).
  static const Duration hintLeave = Duration(milliseconds: 400);

  /// Pause between idle-hint cycles (1600 ms).
  static const Duration hintGap = Duration(milliseconds: 1600);

  /// Maximum idle-hint cycles before re-arming.
  static const int hintMax = 3;

  /// Re-arm delay after cancelled or completed hint cycles (20000 ms).
  static const Duration hintRearm = Duration(milliseconds: 20000);

  // ── Secondary screens (§6.7) ───────────────────────────────────────────────

  /// Stagger between levels as the board comes in (30 ms).
  static const Duration levelStagger = Duration(milliseconds: 30);

  /// A tile of a secondary screen comes in, easeOutBack (220 ms).
  static const Duration tileIn = Duration(milliseconds: 220);

  /// Stagger per step from the middle as an entry board comes in (60 ms).
  static const Duration entryStep = Duration(milliseconds: 60);

  /// One turn of the light around the account rosette (1.2 s).
  static const Duration rosetteChase = Duration(milliseconds: 1200);

  /// Between the places of the podium as they appear (90 ms).
  static const Duration podiumStagger = Duration(milliseconds: 90);

  /// The thumb of a segmented selector slides (200 ms).
  static const Duration segment = Duration(milliseconds: 200);

  /// The selected level rises (150 ms).
  static const Duration levelLift = Duration(milliseconds: 150);

  /// The selected level rises this far, in px.
  static const double levelLiftY = 6;

  /// The content of an anchored sheet changes (180 ms).
  static const Duration dockSwap = Duration(milliseconds: 180);

  /// The new content of an anchored sheet rises this far, in px.
  static const double dockRise = 6;

  /// Minimum swipe distance in px (Hexa Merge).
  static const double swipeMin = 24;

  // ── Reduced-motion fallbacks (Table 8) ─────────────────────────────────────

  /// Reduced-motion screen opacity transition (120 ms).
  static const Duration reducedScreen = Duration(milliseconds: 120);

  /// Reduced-motion return-to-tray fade (120 ms).
  static const Duration reducedBack = Duration(milliseconds: 120);

  /// Reduced-motion tray refill fade (160 ms).
  static const Duration reducedTrayIn = Duration(milliseconds: 160);

  /// Reduced-motion floating "+N" visibility (300 ms).
  static const Duration reducedFloat = Duration(milliseconds: 300);

  /// Reduced-motion clear/completion fade (200 ms).
  static const Duration reducedClear = Duration(milliseconds: 200);

  /// Reduced-motion Merge slide (80 ms).
  static const Duration reducedSlide = Duration(milliseconds: 80);

  /// Reduced-motion Merge flash and spawn fade (120 ms).
  static const Duration reducedMerge = Duration(milliseconds: 120);

  /// Reduced-motion idle-hint fade (300 ms).
  static const Duration reducedHintFade = Duration(milliseconds: 300);
}
