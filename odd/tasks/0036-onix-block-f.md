# 0036 — Ónix UI Block F (fixes from the play test on an iPhone)

- **Status:** Done (in review)
- **Owner:** Eduard Velasco
- **Branch / PR:** `feat/onix-f` (from `feat/onix-e`) · #63, paired with hexablock-api #55
- **Requirements:** FR-05, FR-06, FR-08, FR-09, FR-10, FR-13, FR-15, FR-16, FR-18, FR-19, FR-31, FR-35, FR-36, FR-52, FR-61, FR-67, NFR-05, NFR-07
- **ADRs:** ADR-0002, ADR-0003, ADR-0010

## Objective

The faults found while playing the four games on an iPhone are gone, and the cascade of Hexa Sort goes in an order that the player can see.

## Scope

- **In scope:** the pause and its settings, the swipes of Merge, the order of the Sort cascade, the last move of a game, what the app does when the player leaves and comes back, a game without moves, the score of a discarded game, and the work of each frame of the Sort and Lines animations. The fit of each new Lines tray, and the presenters the modules of the level variants depend on.

## Specs

- **S23** (FR-09, FR-18): given the pause, when the player taps Settings, the settings cover it at once; more taps open no other copy; going back shows the pause.
- **S24** (FR-61, FR-10): a swipe that moves nothing shakes the board and says «Nada se mueve hacia ahí» / «Nothing moves that way». No refusal of any game shows its key. With reduced motion the board does not shake.
- **S25** (FR-61): a swipe or an undo made while the tiles slide ends that slide at once and is played.
- **S26** (SORT-3; FR-52, NFR-05): among the pairs that touch the stack changed last, the one whose neighbor has the smallest top block goes first; the lowest cell breaks a tie. Every Sort level can still be won.
- **S27** (FR-06, FR-52): the stacks stay on the board until the animation of the move that ends the game starts.
- **S28** (FR-09): no sound plays while the app is hidden, and none waits to play when it comes back.
- **S29** (FR-16): an animation goes on where it was when the player comes back, and the points of its blocks count. A browser that hides the app pauses and saves the game, as a phone does. The board stays until the screen has gone when the player leaves the game.
- **S30** (FR-16, FR-19): a game in which the player made no move is not saved, shows no saved badge and is not what Continue offers. A move that was undone counts as a move. A saved game that is continued and left without a new move stays saved.
- **S31** (RANK-4; FR-08, FR-13, FR-36, FR-67): when a new game or a restart discards a saved game of Hexa Lines or Hexa Merge, its score counts as when no move is left: it is stored if it beats the best one of whoever played it, an account or the guest, and waits to be sent. The record on screen follows it. Leaving only saves, and a level in progress gives no result.
- **S32** (FR-52, LINES-2, SORT-3): while tiles move, only the layer that has them is drawn again, and the moving tiles use the images of the tiles at rest. The look stays the same.
- **S33** (LINES-6; FR-31, FR-35, NFR-05): each new tray of Hexa Lines brings at least one piece that fits, while the catalog has one; otherwise it is drawn once and the game can end. The same seed and moves give the same trays, also after saving and continuing.
- **S34** (C-20, NFR-04): the modules of Hexa Sort and Hexa Fit depend on `ILevelPresenter`, not on a concrete presenter; layer 2 knows no level.
- **S35** (C-20, NFR-04): the composition root creates `BestResults` once and injects it; no use case creates a collaborator.

## Allowed edit surfaces

- `app/lib/**`, `app/test/**`, `docs/ui/l10n/**`
- `packages/hexablock_engine/lib/src/variants/hexa_sort/cascade_transfer_rule.dart` and its test
- `packages/hexablock_application/**`: only what S30 and S31 need, and its tests; `packages/hexablock_adapters/test/variants/**`; `game_view_model.dart` and its tests
- `packages/hexablock_engine/lib/src/core/pieces/tray.dart`, `.../variants/hexa_lines/**` and their tests (S33)
- `packages/hexablock_adapters/lib/src/variants/**` and their tests, `docs/EXTENSIBILITY.md` (S34)
- `docs/game-rules.md`, `docs/domain-model.md`, `docs/diagrams/**`, `AI_USAGE.md`, this document
- hexablock-api: `tool/simulate-sort.mjs`, `levels/**`, `AI_USAGE.md`

## Tasks

- [x] **T1** (S23) Settings from the pause.
- [x] **T2** (S24, S25) Swipes of Merge and the texts of the refusals.
- [x] **T3** (S26) SORT-3, its simulator and the star thresholds.
- [x] **T4** (S27) The last move of a game.
- [x] **T5** (S28, S29) Leaving and coming back.
- [x] **T6** Findings, class model, `AI_USAGE.md` and pull request.
- [x] **T8** (S30) Games without moves.
- [x] **T9** (S31) The score of a discarded game.
- [x] **T10** (S32) Only what moves is drawn again, measured before and after.
- [x] **T11** (S33) A piece that fits in each new tray.
- [x] **T12** (S34) The presenter of the level variants behind an interface.
- [x] **T13** (S35) `BestResults` injected in `ApplyMoveUseCase` and `StartGameUseCase`.
- [ ] **T7** After hexablock-api #55 merges: `node tool/sync-levels.mjs`, for the new thresholds of Sort levels 4, 5, 7 and 10.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
node tool/run-tests.mjs
node tool/check-architecture.mjs
node tool/check-test-names.mjs
node tool/class-model/generate.mjs --check
node tool/generate-ui.mjs --check
node --test "tool/**/*.test.mjs"
```

| Spec | Evidence | Verdict |
|---|---|---|
| S23 | `pause` tests of `app/test/game` | Pass |
| S24, S25 | `merge_swipe_test.dart`, `refusals_test.dart` | Pass |
| S26 | the cascade tests of the engine; the simulator of hexablock-api | Pass |
| S27 | `last_move_test.dart`, with a storage that answers late | Pass |
| S28 | `audio_manager_test.dart`, `sound_player_test.dart` | Pass; not heard on a phone |
| S29 | `leaving_test.dart`, `save_all_variants_test.dart` | Pass |
| S30 | `games_without_moves_test.dart`, `save_all_variants_test.dart` | Pass |
| S31 | `discarded_games_test.dart`, `game_view_model_test.dart`, `hud_test.dart` | Pass |
| S32 | `stage_test.dart`; the measurement below; 33 frames of a cascade and a line clear compared before and after | Pass; not measured on a phone |
| S33 | `lines_fitting_tray_test.dart` | Pass; its tests fail with the old draw |
| S34 | `level_presenter_test.dart`: both modules with a presenter of no variant | Pass |
| S35 | The tests of both use cases, unchanged except for the wiring | Pass |

### S32, measured

Release build for the web in a headless browser of this PC, 390 × 844 at density 2, with the processor slowed down four times; two rounds of three plays per build, each round on one row as a range. It compares both builds; it does not say how an iPhone does.

| Move | | Time per frame, median | 90 % of the frames under | Frames drawn | Frames over 16.7 ms |
|---|---|---|---|---|---|
| Sort: transfer and block of ten | before | 22 to 26 ms | 67 to 87 ms | 92 to 110 | 60 % |
| | after | 15 to 18 ms | 28 to 37 ms | 152 to 183 | 40 to 56 % |
| Lines: two lines at once | before | 19 to 22 ms | 42 to 50 ms | 50 to 54 | 76 to 81 % |
| | after | 13 to 14 ms | 30 to 31 ms | 82 to 85 | 29 to 36 % |

The compared frames differ only in the smoothing of the edges, one pixel wide: it is the one the tiles at rest already had, because both now come from the same image. The reference images of the tests did not change.

## Findings

Investigated first, without a change. S31, S32 and S33 came later and change the three; the line numbers are the ones of that moment.

- **Do the three pieces of the Lines tray always fit? No.** `CatalogRecipe.draw` takes any entry of the catalog (`catalog_recipe.dart:27`), without looking at the board, and `LinesState.withTrayRefilled` (`lines_state.dart:185`) adds no check. It is the rule LINES-6. The game ends only when none of the three fits (`hexa_lines_rules.dart:56`), so one or two that do not fit are normal. S33 changes it: at least one of a new tray fits.
- **When does a game of Lines or Merge reach the leaderboard?** Only when it ends because no move is left: `ApplyMoveUseCase` stores nothing while the game goes on (`apply_move_use_case.dart:41`) and saves the result only if it beats the best one (`:58` to `:81`). The screen then asks for a synchronization (`game_view_model.dart:100` to `:104`), which sends it if there is a connection and a session (`sync_with_server_use_case.dart:60` and `:76`). Leaving only saves the game (`leave_game_use_case.dart:32`), and a new game or a retry discards it (`start_game_use_case.dart:63`), so its score was lost. S31 changes that.
- **Why do Sort and the combos of Lines stutter?** By reading the code, not measured on a phone:
  1. Each tick of an animation rebuilds the whole game screen (`game_screen.dart:802`), and the frame of the animation is computed twice per build (`:2463` and `:2469`).
  2. A tile at rest is a sprite, but one that moves is drawn again with its paths and gradients in every frame (`tile_look.dart:184` for Sort, `:469` for Lines), and one that lights up or fades adds one or two `saveLayer`, which are costly. A combo of Lines lights and fades every cleared cell at the same time.
  3. `StagePainter.shouldRepaint` is always true (`stage_painter.dart:395`), and for each cell it filters all the moving tiles.

  S32 removes the first two. The third stays: the painter only runs when something moves, and the profile shows no cost in that filter.

## Remaining differences

**On purpose**

- The specification (§7.5) ignores a swipe made while another plays. Now it ends the slide and is played, as asked after the play test.

**Not verified**

- The sounds and the return to the app on a real iPhone. The slight fault on leaving and coming back had no more detail: S29 has the ones found in the code.

## Next step

Merge hexablock-api #55, synchronize the levels (T7) and play on the phone: hide the app in the middle of a cascade and come back.

## Log

- 2026-12-12 — Request (verbatim, Spanish), from Eduard Velasco's orchestrating session:
  > Siguiente tanda en hexablock-app: conflictos de app#55 y correcciones tras la prueba en iPhone. Contexto completo en ../hexablock-workspace/docs/revision-previa/pendientes-12-12.md. Cuida el cupo, sin bajar calidad ni saltar hooks.
  >
  > 1) Resuelve los conflictos de app#55 (feat/onix-a contra main) y propaga a b, c, d, e con merges (sin rebase ni force push). Con CI verde, marca listos (no draft) #55, #57, #58, #59 y #62 para que puedan revisarlos. No fusiones nada. No toques el worktree hexablock-app-onix.
  >
  > 2) En una rama nueva feat/onix-f sobre feat/onix-e (PR propio), cada error con su prueba en rojo primero:
  > - Pausa -> Ajustes: la pausa queda encima de Ajustes y cada toque apila otra copia. Debe verse Ajustes de inmediato, abrirse una sola vez y volver a la pausa.
  > - Merge: el aviso muestra la clave hexa-merge-nothing-moves. Sacudida corta del tablero + "Nada se mueve hacia ahí" (ES/EN).
  > - Merge: un gesto hecho durante la animación la termina al instante y se ejecuta; no se pierde.
  > - Sort, regla SORT-3 (cambio decidido): entre los pares que tocan la pila cambiada más recientemente, tomar primero el del vecino con el bloque superior MÁS PEQUEÑO; empate, la casilla más baja. Motivo: el resultado depende de lo que se ve y no de la posición, y junta las fichas antes de moverlas (FR-52, NFR-05). Actualiza docs/game-rules.md con ejemplo, sin nombres de personas, pruebas, y revisa que los niveles de Sort sigan ganables y sus umbrales de estrellas (SORT-7).
  > - Sort: la pila desaparece un instante antes de recibir fichas, sobre todo si el turno completa una o varias pilas.
  > - Al volver a la app sin cerrarla suenan juntos varios sonidos anteriores. Y hay un fallo leve al salir y volver a entrar (sin más detalle; búscalo).
  >
  > 3) Respóndeme en tu informe, con archivo y línea: ¿las 3 fichas de la bandeja de Lines siempre caben?, ¿cuándo entra una partida de Lines/Merge al leaderboard?, ¿causa de los tirones en Sort y en combos de Lines? Sin cambiar eso todavía.
  >
  > No toques aún el guardado de partidas sin jugadas (depende de app#61).
- 2026-12-12 — The pull requests of blocks A to E have `main` merged in, one into the next, without rebase. Only `AI_USAGE.md` had a conflict; both entries stay.
- 2026-12-12 — S23: red 2bd0c5f, 56c4906. S24 and S25: red 981e22f, 4f9c302. S26: red e17025a, f715d13.
- 2026-12-12 — S26: the working notes say «the neighbor with fewer tiles» and the request says «the smallest top block». The request is newer and more exact, so the rule follows it.
- 2026-12-12 — S26, levels: the greedy player of the simulator wins more than before (levels 6 to 10: 99, 90, 82, 73 and 67 %), and every seed is won within its 3★ threshold. Four thresholds go down by one or two moves, in hexablock-api #55. The app copies the levels from `main` of that repository, so it keeps today's, a little easier, until that merge.
- 2026-12-12 — S27: red 428aa22, 0d77327. The move that ends a game is stored before its animation starts, and the screen showed the final board meanwhile. Any other move has no such wait. The same fix covers Lines and Merge.
- 2026-12-12 — S28 and S29: red 4a18b75, dc5b549, 7e344b2. The clock of the frames runs while the app is hidden, so the first frame back ended the animation with all its sounds: 16 at once in the test, now 1 at most. Found on the way: a pause in the middle of a cascade lost the effects of the move, a browser did not pause nor save the game when hidden, and the board went blank while the screen closed.
- 2026-12-12 — Follow-up of the orchestrating session (verbatim, Spanish): «app#61 (partidas guardadas por usuario) ya está fusionado en main (a37a6e1) y api#54 en el main de la API (054a5bc). Al resolver los conflictos, trae el main nuevo a feat/onix-a y propágalo a toda la cadena, cuidando que no se pierda el guardado por cuenta/invitado. Con eso, agrega a feat/onix-f: una partida sin ninguna jugada no se guarda (ni aparece como continuar), con prueba en rojo primero.»
- 2026-12-12 — `main` (a37a6e1) is in the six branches, by merges. The only conflicts were the generated class explorer, generated again, and `AI_USAGE.md`; the tests of the saved games of each account pass in every branch.
- 2026-12-12 — S30. Opening a game was enough to remember it for Continue. Now the pause, leaving and the move that ends the game remember it, only when it has a move, for whoever opened it (ADR-0009 §6). A new game still discards the saved one of its variant when it starts, as before. Four tests described the old behavior and changed with it.
- 2026-12-12 — Request of the orchestrating session (verbatim, Spanish):
  > Eduard aprobó dos cambios; agrégalos a app#63 (feat/onix-f), en commits separados, cuidando el cupo y sin bajar calidad:
  > 1) Fluidez en Sort y en los combos de Lines: redibujar solo lo que se mueve (causas que reportaste), sin cambiar cómo se ve (las imágenes de referencia deben seguir igual). Mide antes y después y dilo en el PR, sin afirmar mejora en iPhone que no se haya probado.
  > 2) Leaderboard en Lines y Merge: al descartar una partida guardada con jugadas (empezar otra o reintentar), registrar antes su puntaje como resultado terminado, con las mismas condiciones que al perder (supera la mejor marca, por cuenta o invitado, cola de envío sin conexión). Salir solo sigue guardando, sin enviar. No aplica a niveles sin ganar. Revisa si game-rules o requirements dicen cuándo termina una partida y actualízalos si hace falta (requirements idéntico en app y API). Pruebas en rojo primero.
- 2026-12-12 — S31: red 5433d30. The assignment and `docs/requirements.md` say that the two endless games record the high score (FR-36, FR-67), not when a game ends, so the requirements stay as they are, the same in both repositories, and `docs/game-rules.md` has the new rule RANK-4. `ApplyMoveUseCase` and `StartGameUseCase` share the service `BestResults`. No condition on the variant: a game without levels is the one that counts.
- 2026-12-12 — S32: the test of the moving layer fails when a tick builds the whole screen again, checked with that fault put back. Merge keeps its own drawing of the moving tiles and gains only from the layer.
- 2026-12-12 — Three more requests of the orchestrating session (verbatim, Spanish):
  > Un cambio más en app#63, aprobado por Eduard (commit aparte, prueba en rojo primero): LINES-6. Cada bandeja nueva de Hexa Lines trae al menos una ficha que cabe en el tablero en ese momento, siempre que alguna del catálogo quepa; si no cabe ninguna del sorteo, se vuelve a sortear con el mismo generador (determinista con semilla y jugadas, NFR-05). La partida sigue terminando cuando ninguna ficha disponible cabe (FR-35). No se garantizan las tres.
  > Condiciones de diseño: todo dentro del dominio, sin dependencias nuevas ni hacia capas externas; el sorteo no debe conocer las clases de tablero o reglas concretas, recibe solo un criterio "¿esta ficha cabe?" (función o interfaz pequeña del dominio) que le pasan las reglas; sin singletons ni azar no inyectado. Ojo con partidas guardadas y repetición: restaurar debe dar las mismas bandejas. Actualiza LINES-6 (regla y motivo, sin nombres), class-model.json y diagramas si cambia alguna firma, y revisa el efecto en el ranking y en niveles de Lines.
  >
  > app#55 ya está fusionado en main (86b788c, squash). Cuando termines los cambios en curso de app#63: cambia la base de app#57 a main, trae main a feat/onix-b y propaga por merges hasta feat/onix-f, sin rebase ni force push, y deja la CI en verde. No fusiones nada. Al informar, di qué commits de app#63 son posteriores a su aprobación.
  >
  > Agrega a app#63 un desacople (commit aparte): HexaSortModule y HexaFitModule dependen de las clases concretas SortPresenter y FitPresenter (vino en el bloque C). Deben depender de una abstracción: una interfaz pequeña y segregada (la del presentador de variante que además se especializa por nivel), sin que application conozca detalles de cada variante, sin comprobaciones de tipo ni casts. Revisa si el mismo patrón se repite en otros módulos, view models o pantallas que entraron con los bloques B a E y corrígelo igual, o di por qué es correcto (raíz de composición). Actualiza class-model.json y diagramas, con pruebas. Informa lo que cambiaste.
- 2026-12-12 — S33: red 059e589. The tray repeats the draw and gets only a question, «does this piece fit?» (`Tray.refilledWithOneThat`); the state asks it of its board, and the rules give the catalog, to know whether any piece can fit before drawing again. A saved game needs no new field: it keeps the board, the tray and where the generator stands, and that is all the next draw uses. Effect on the ranking, with 200 simulated games of a player that empties the board the most: median of 233 points against 230, and 551 against 541 at the 90 % mark, with the same number of moves. The scores already stored stay comparable. Hexa Lines has no levels. The bundled catalog has a piece of one cell, so some piece fits while the board has an empty cell.
- 2026-12-12 — S34: the other concrete classes that blocks B to E inject are correct as they are. The composition root names the concrete presenters, renderers and players, which is its job. The screens take the view models of layer 3, an inner layer; the board through `IBoardRenderer`, its tiles through `ITileLook`, the sound through `IGameAudio` and the vibration through `IMomentListener`. The animations (`StackCascade`, `LineClear`, `MergeSlide`, `FitWave`) are immutable calculations that the screen creates from the effects of a move; nothing injects them and no second version exists. `FitLevelMapper` and `SortLevelMapper` came before these blocks and have one implementation each.
- 2026-12-12 — #55 is in `main` as one squashed commit (86b788c), with the same content as the head of `feat/onix-a`, which the next branches already had. The merges of `main` into `feat/onix-b` and from there up to `feat/onix-f` change no file; they only join the histories, so the differences of #57 and the next pull requests stay the ones of their block.
- 2026-12-12 — The CI of #63 was red in «Tool tests»: a test of the generator expects the exact signature of `LinesState.start` in the diagram, and S33 added `catalog` to it. The model and the diagram agreed; the test now expects the new signature. The images of the class diagrams are left for the task of the diagrams.
- 2026-12-12 — Review of the inner layers (verbatim, Spanish):
  > Revisión de las capas internas de app#63: un punto por corregir. ApplyMoveUseCase y StartGameUseCase crean `BestResults(progress)` dentro del constructor. Inyéctalo desde la raíz de composición (con la abstracción que corresponda según el patrón del repo), sin que los casos de uso instancien su colaborador; quita la dependencia directa de IProgressRepository donde ya no haga falta. Actualiza class-model.json y diagramas, pruebas, incluidas las de tool/, y CI en verde. No fusiones #63.
- 2026-12-12 — S35: `BestResults` is a service of layer 2, so it is injected as a class, the same as `CurrentPlayer` and `SessionManager` (AGENTS.md §4). It has one implementation and what changes is already behind `IProgressRepository`, so it gets no interface of its own. `ApplyMoveUseCase` no longer receives that port; `StartGameUseCase` still does, to know which levels are open. No other use case creates a collaborator.
