# xRay in a real window: every game in the games bench (tg-03, 22 Dec 2026)

The first run of all 67 Vibecode3D games in the **real xRay**: LiveCode 9.6.3 standalone + xt3d.dll (raylib 6.2), the games bench
`standalone/xt3d_Bench_LibMCP/xt3d_Bench_LibMCP.exe` in a window on the owner's screen (his OK, 22 Dec). The big table
(LIB_DEV/PresentationTube/ENGINE_TABLE.md) could only run the xRay *rules* without raylib; this is the drawing too.

Runner: `tools/xray_games_window.py` (resumable; one JSON line a game in ~/projects/logs/xray_window_2026-12-22/games.jsonl;
pictures of the bench stack only, never the screen, in ~/projects/logs/xray_window_2026-12-22/shots). Per game: gNoMouse on,
xbPlayGame, about 10 s of the games survey's keys (the game's own `<Prefix>.TestKeys` when it has one, rawKeyDown for each
press, also for the 9 games with no TestKeys), a picture, the pause screen (pictured), resumed, stopped. The pause pictures of the full run are from BEFORE the glow fix
(shots/before_fix: only RESUME shows).
Engine file checked fresh first (make_vibe_xt3d.py: no change); the DLL in C:\xt3d\extension matches xt3d.lcb.

## The answer

**64 of 67 play** in the real xRay with no error. The other 3:
- **Simple_Test2, demo**: stop on Space: their script sets the label of btn "Next Preset", which the engine deletes (known since
  26 Nov, GAMES_SURVEY.md; the same in every engine). Waits for the owner's word.
- **DotMazeLean**: once, no answer for ~80 s; afterwards the bench showed its Games list, which only the Games button puts up.
  Played again three times: ok. Canyon gave no answer once in the first try (then ok four times). The owner: he opened the Games list then (ISSUES 0081 closed).

Speeds are what the bench's own line said (frames a second, script ms a frame), with Claude's runner calling in twice a second:
a guide, not a benchmark. Slowest: MeadowMarsh 12, DeadDays 13, DotMaze 15, SquadBuggy 15, PhotonBall 18, uDead 18.

## Fixed in this pass (branch xray-bench-all)

1. **The pause screen and the title card were black on black in xRay.** Since the keepsake look (21 Dec: black letters drawn
   by their green glow) only the lit line showed: `xbPaintText` drew a line's shadow but never its glow. Now the glow is
   painted as three rings of soft copies of the words (no wider than a fifth of the letters). Seen right in the window:
   BatDuel, DeepDive (its PREFERENCES line), uDead (its own long menu), the title card (MAIN).
2. **A menu paint error no longer skips the frame's EndTextureMode**: `xbPaintMenu` catches it and keeps it
   (`xbPaintError()`); before, it was swallowed and the frame stayed half-drawn.
3. **`tools/gamebench` never starts a second bench.** A bench busy for a while did not answer a ping, and gamebench then
   deleted its token and started another copy (two windows on his screen, the first unreachable). Now it says so and stops.

Also seen right after the fix: the GAMES list (Game list button; 25 fps). No game has an overlay file yet.
Tests: the whole run_all_tests.sh: 273 of 275, the 2 others ticketed before (0074, 0075). Tickets: ISSUES 0078 (glow), 0079
(gamebench).

## After the owner's look (22 Dec, morning)

His words: the stalls were him (he opened the Games list); Simple_Test2 / demo stay as they are; take the robot's lines out of
play_record.txt; greyed lines grey, no glow; his three plays: as expected; the glow "intense and ugly" (pictures in
docs/looks/hardglowglitchpixel). Done:
- **The menu font**: a real bold font (Ebrima Bold, then Segoe UI Bold, Arial Bold), smoothed with mipmaps, instead of raylib's
  8-pixel font blown up nine times (the pixel edges).
- **The soft glow**: the glow words drawn into their own half-size picture, blurred with the neon's blur.fs, laid over the veil
  under the black words. The kMenuGlow* constants (bench script, top) set its width and strength.
- **The neon pass took back**: it adds each colour's light again (x 2.6), so grey words came out white; menu words are drawn
  that much darker first.
- **Greyed lines**: plain grey (110) on a dark background, no glow (LIB_SCREENS Screens.Greyed; a light background keeps its faint
  grey, t96).
- **The first try kept** as the example look `hardglowglitchpixel` (`global gMenuGlowStyle`), docs/looks/hardglowglitchpixel.
- **play_record.txt**: 193 robot lines taken out; his 6 lines of that morning kept (GAMES list 4:35, Squad Buggy 4:56, Canyon 5:01,
  and the 5:04 quit where a test ended his Squad Buggy). The file as it was: logs/xray_window_2026-12-22/play_record_before_removal.txt.
  The 67 last.state files stay (nothing reads them).

## Seen, not changed (his word)

- (done after his look) **Greyed menu lines were invisible** (EFFECTS and CONTROLS in a game without them): LIB_SCREENS greys the line colour
  (`Screens.Greyed`), and grey of black on black is black. The same in the Game Player. A grey glow, or grey letters?
- raylib's log says `FILEIO: [] Failed to open text file` three times a game: the bench loads its three neon shaders with an
  empty vertex shader name; raylib then uses its own vertex shader. Harmless.
- uDead's menu has 10 lines: EXIT sits below the view (the menu scrolls).
- **The robot plays wrote to his real Documents** (ISSUES 0082): 171 lines in My Games/Vibecode3D/play_record.txt (2026-12-22,
  3-4 AM, xRay) and a new last.state for all 67 games (nothing reads last.state yet). Nothing removed: his word.

## Every game

| Game | result | fps | step ms | draw ms | objects | keys | note |
|---|---|---|---|---|---|---|---|
| Amazing_Couple | ok | 22 | 4.7 | 22.4 | 6 | testkeys |  |
| Antack | ok | 27 | 0 | 19.3 | 3 | rawKeyDown |  |
| AntackFresh | ok | 27 | 0 | 18.8 | 3 | rawKeyDown |  |
| BankShotBounce | ok | 23 | 0.3 | 25 | 15 | testkeys |  |
| BatDuel | ok | 27 | 0.1 | 19.1 | 5 | testkeys |  |
| BigBallOfVectors | ok | 25 | 0.2 | 20 | 15 | testkeys |  |
| BlockCityHustle | ok | 23 | 1.2 | 21.3 | 30 | testkeys |  |
| BounceRally | ok | 26 | 0.1 | 18.6 | 24 | testkeys |  |
| Canyon | ok | 25 | 2.1 | 18 | 15 | rawKeyDown | first run: no answer (then ok in 4 runs) |
| CityShield | ok | 27 | 0.4 | 17.5 | 11 | testkeys |  |
| CoastRoad | ok | 23 | 3 | 20.7 | 19 | testkeys |  |
| ComfyPong1 | ok | 29 | 0.1 | 16.1 | 6 | testkeys |  |
| ConeProbe3D | ok | 27 | 2.2 | 16.6 | 9 | testkeys |  |
| CorridorLab | ok | 21 | 13 | 18.4 | 0 | testkeys |  |
| CraterCrawler | ok | 23 | 2.9 | 17.7 | 36 | testkeys |  |
| CrossTraffic | ok | 29 | 0.3 | 15.4 | 11 | testkeys |  |
| DeadDays | ok | 13 | 10.6 | 26.4 | 153 | testkeys |  |
| DeepDive | ok | 28 | 1.2 | 16.2 | 10 | testkeys |  |
| demo | LOGGED | 28 | 0.1 | 16 | 15 | rawKeyDown | stops on Space: btn "Next Preset" (known, his word) |
| DodgeTunnel | ok | 27 | 1 | 16.6 | 17 | testkeys |  |
| DotMaze | ok | 15 | 6.1 | 24.9 | 128 | testkeys |  |
| DotMazeLean | STALL | 29 | 0 | 16.7 | 5 |  | no answer ~80 s once; 3 reruns ok (Games list was up after: the window was in use) |
| EagleDive | ok | 20 | 2.5 | 22.1 | 33 | testkeys |  |
| Face | ok | 31 | 0 | 14.6 | 2 | rawKeyDown |  |
| FareDash | ok | 26 | 0.9 | 17.6 | 22 | testkeys |  |
| FloppyFlynn | ok | 23 | 1 | 19.9 | 35 | testkeys |  |
| FuelLine | ok | 24 | 2.6 | 17.2 | 32 | testkeys |  |
| GridSprint | ok | 23 | 2.9 | 19.1 | 37 | testkeys |  |
| Hunter | ok | 27 | 0.4 | 16.8 | 18 | rawKeyDown |  |
| InterceptorRun | ok | 25 | 1.3 | 17.1 | 36 | testkeys |  |
| JaiAlaiBlock | ok | 28 | 0.4 | 15.8 | 23 | testkeys |  |
| LanternLadders | ok | 21 | 4.4 | 22.5 | 26 | testkeys |  |
| LightTrailArena | ok | 27 | 0.1 | 19 | 11 | testkeys |  |
| LongWorm | ok | 30 | 0 | 16.4 | 5 | testkeys |  |
| MatrixLock | ok | 28 | 0.1 | 16.7 | 12 | testkeys |  |
| MeadowMarsh | ok | 12 | 17.3 | 26.3 | 144 | testkeys |  |
| NeonDriftWastes | ok | 22 | 1.3 | 20.4 | 38 | testkeys |  |
| NineBall | ok | 24 | 0.5 | 21.5 | 23 | testkeys |  |
| PhotonBall | ok | 18 | 9.7 | 27.2 | 16 | testkeys |  |
| ProbeVsCone | ok | 25 | 2.5 | 17.4 | 21 | testkeys |  |
| PromptAndGlazeMaze | ok | 28 | 0.1 | 16.9 | 7 | testkeys |  |
| RampRider | ok | 24 | 2.5 | 17.5 | 34 | testkeys |  |
| RockField | ok | 31 | 0 | 14.8 | 4 | testkeys |  |
| ShaftDescent | ok | 25 | 1.1 | 17.7 | 29 | testkeys |  |
| Simple_Test1 | ok | 31 | 0 | 15.8 | 2 | rawKeyDown |  |
| Simple_Test2 | LOGGED | 27 | 0.2 | 17 | 15 | rawKeyDown | stops on Space: btn "Next Preset" (known, his word) |
| SkyRaiders | ok | 24 | 2 | 18.7 | 30 | testkeys |  |
| SoftLanding | ok | 26 | 0.1 | 18.4 | 19 | testkeys |  |
| SonnetArcade | ok | 22 | 4.9 | 22.5 | 5 | testkeys |  |
| SonnetGlaze | ok | 26 | 2.3 | 18.1 | 7 | testkeys |  |
| SonnetPassword | ok | 27 | 1.9 | 16.1 | 10 | testkeys |  |
| SonnetRain | ok | 27 | 2 | 17.9 | 4 | testkeys |  |
| SonnetRuntime | ok | 27 | 1.5 | 17.3 | 7 | testkeys |  |
| SonnetSquad | ok | 28 | 0.1 | 17.8 | 8 | testkeys |  |
| SquadBuggy | ok | 15 | 12.1 | 22.1 | 90 | testkeys |  |
| StackDown | ok | 29 | 0.1 | 15.9 | 9 | testkeys |  |
| TabletopRacers | ok | 23 | 2.7 | 17.5 | 37 | testkeys |  |
| Thrmnlra | ok | 30 | 0.7 | 16.1 | 0 | rawKeyDown |  |
| TrenchRun | ok | 27 | 1 | 16.3 | 16 | testkeys |  |
| uDead | ok | 18 | 10.2 | 20.9 | 52 | testkeys |  |
| uDead_CullTest | ok | 19 | 7.4 | 20.5 | 53 | testkeys |  |
| VectorBlobApocalypse | ok | 29 | 0 | 16.9 | 4 | testkeys |  |
| VectorPong3D | ok | 30 | 0 | 15.7 | 4 | testkeys |  |
| VectorToss | ok | 19 | 7.7 | 26.1 | 12 | testkeys |  |
| VineRun | ok | 30 | 0 | 15.6 | 8 | testkeys |  |
| WallBreaker | ok | 26 | 1 | 16.4 | 32 | testkeys |  |
| WreckRing | ok | 28 | 0.4 | 16 | 12 | testkeys |  |

## For the owner: play three in the window

Start `standalone\xt3d_Bench_LibMCP\xt3d_Bench_LibMCP.exe` (the shortcut beside it), press **Games**, click a game.
Suggested: **Squad Buggy** (heavy, your favourite), **Deep Dive** (its own pause page), **Canyon** (the one that stalled once).
What you should see:
- the game in neon lines with the glow, the fps line at the bottom (Squad Buggy about 15, the others 25-30);
- **Escape**: the pause screen over the game: PAUSED in white-blue glow, black words in green glow, the lit one lighter;
  Up / Down / Return pick; Deep Dive has PREFERENCES as its second line;
- **MAIN**: the title card: the game's name in blue-grey glow and PLAY; PLAY starts the game over;
- **EXIT** asks "Are you sure?" first; the game ends (a game picked from **Game list** goes back to that list).
Close the bench with its small status window. Notes in the game (F2) land in GAME_NOTES.txt as always.
