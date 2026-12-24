script "xt3dTestBenchLibMCP"
-- xt3d Test Bench + LIB_MCP + Vibecode3D games (a copy of xt3d_testbench.livecodescript).
-- Everything the plain bench does, plus:
--   Games ................. lists the game card scripts in ../LIB_GAMES/Vibecode3D_Games;
--                           click one: its script becomes this card's script and it runs
--                           in the 3D view, on the Vibecode3D engine's xt3d edition
--                           (testbench/vibe_engine_xt3d.livecodescript, made by
--                           tools/make_vibe_xt3d.py from the owner's engine script)
--   Editor ................ lists LIB_EDITOR's example cards (../LIB_EDITOR/examples, E01..E13);
--                           click one to play it the same way (E13 Walk The Map: walk a
--                           cellmap level with Amazing Couple's hero)
--   Stop game ............. ends it (Escape does too); Folder... goes back to models
--   Game list ............. LIB_SCREENS' GAMES list (tube s1-12), drawn by raylib: the menu screen's lines, the
--                           pictures as textures, the lit line's GIF frame by frame. A pick plays the game here;
--                           when it ends (or EXIT on the pause screen) the list is back, lit on that game
--   Console ............... always under the view (LIB_ig3d lib_console): type engine calls,
--                           Tab = a menu of the words, Return runs; a game waits while you type
-- LIB_MCP: the dev server starts with the bench (port 8766 in the IDE); in the standalone
-- (standalone/launcher_lib_mcp.livecodescript) it is already running, on port 8770.
--
-- A script-only stack. In LiveCode: File > Open Stack, pick this
-- file. It builds its own controls each time it opens (nothing is saved but this
-- script), so edits to the file show up the next time it is opened.
--
-- WHEN CLOSING THIS STACK, CHOOSE "DON'T SAVE". This file is the source; saving from the
-- IDE writes LiveCode's in-memory copy back over it, which may be older.
--
-- Needs the xt3d extension loaded first (Extension Builder > open
-- C:\xt3d\extension\xt3d.lcb > Test).
--
--   drag on the view ...... orbit the camera
--   mouse wheel on view ... zoom
--   file list ............. click a model to load it; "Folder..." picks another folder
--   Dev server ............ lets Claude Code drive this bench; starts with it. It is the LIB_MCP
--                           library, found as a sibling project (../LIB_MCP); optional
--   Run checks ............ crash guards, pure functions, the test models, a frame copy;
--                           each step is written to C:/xt3d/bench_checks.txt before it runs
--
-- Layout numbers are in "logical" pixels (as at 100% display scaling). The stack's
-- scaleFactor cancels Windows display scaling so the 3D image is never stretched;
-- px() then scales every control back up so they keep their usual size.

constant kRaylibLog = "C:/xt3d/raylib_log.txt"
constant kCheckLog = "C:/xt3d/bench_checks.txt"
constant kTestModels = "C:/xt3d/test_models"
constant kModelTypes = "(?i)\.(glb|gltf|obj|iqm|m3d|vox)$"
constant kViewW = 720      -- view size in logical pixels
constant kViewH = 540
constant kPanelX = 730     -- left edge of the side panel
constant kPanelW = 250
constant kSample = 2       -- 2 = render at double size and shrink (smooth edges); 1 = off
constant kAnimFPS = 60     -- raylib samples glTF animations at 60 key frames a second
constant kSpin = 30        -- degrees a second when Spin is on
constant kFrameMS = 16     -- milliseconds between frames while something moves
constant kGameMS = 16      -- a game's frame timer (the engine simulates at its own 33 ms steps)
constant kGameScale = 0.01 -- engine units to raylib units: keeps big scenes inside raylib's far plane
-- the neon glow (tube f1-06, LIB_SHADERS/NEON_REVEAL_PLAN.md): soft, like the Vectrex preset (his word 9 Dec 2026)
constant kNeonSigma = 2.0     -- the glow's blur, in view pixels
constant kNeonStrength = 1.6  -- how much of the blurred lines is added
-- a painted menu (the GAMES list, owner 15 Dec): its glow smaller so the names read. The lit line's own glow strokes at
-- kMenuLitGlow of the menu file's size; the whole picture's neon blur at kMenuGlow of the usual (the only glow of the
-- other lines; owner 15 Dec: 0.5 / 0.375 still thick on such small text, now 0.25 / 0.128). The rest of the game keeps its glow.
constant kMenuLitGlow = 0.25
constant kMenuGlow = 0.128
-- the menu's letter lines at this part of the file's width (owner 15 Dec: 4, "style bold" doubles "line width 2"; now 2)
constant kMenuLineK = 0.5
constant kNeonSoft = 0.15     -- how wide the wipe's edge is (0..1 of the way)
constant kNeonWipes = "radial,clock,diamonds,noise,bars"
constant kGamesRel = "LIB_GAMES/Vibecode3D_Games"
constant kExamplesRel = "LIB_EDITOR/examples"
constant kEngineFile = "vibe_engine_xt3d.livecodescript"

-- view and GPU resources
-- sDirty: something changed and the view needs one new frame (see xbRedraw). The loop
-- runs only while Spin is on or an animation plays; otherwise the bench sleeps.
local sScale, sViewW, sViewH, sRunning, sFrameMsg, sDirty
local sTarget, sBig, sBigTexture, sCamera
-- the loaded model
local sModel, sModelPath, sFit, sLift
local sWireColor   -- set while a line-only model (the face card) is shown: draw only its lines, in this colour
local sModel2, sWireColor2   -- a second line-only model drawn with it (the face card's panel)
local sAnimFirst, sAnimCount, sAnim, sAnimFrames, sAnimFrame
-- camera orbit, spin, timing
local sYaw, sPitch, sDist, sAngle, sLastTick, sDragging, sDragX, sDragY
local sFrames, sFPSTick, sFPS
-- browsing and checks
local sFolder, sSettingSlider, sReport
-- games: sListMode is "models", "games" or "examples" (LIB_EDITOR's cards, sExamplesFolder); sGameOn while a game runs; its xt3d models
-- per engine mesh name (rebuilt when the mesh changes)
local sExamplesFolder
local sOver, sOverFile        -- s1-31: true while the game's overlay is up, its file
local sListMode, sGamesFolder, sGameOn, sGameMsg, sGameName, sGameModels, sGameSig
local sGameFrames, sGameFPSTick, sGameFPS
-- hidden lines in xRay (19 Nov 2026): per engine mesh a second model of its closed faces,
-- drawn in the background colour so raylib's depth buffer hides the lines behind them
local sGameFills, sGameFillSig, sGameFillCount
-- timing, summed over each second: simulation, scene (Vibe.Frame), drawing (raylib + copy)
local sGameStepMS, sGameSceneMS, sGameDrawMS, sGameStats
-- view only (19 Nov 2026, for LIB_HOWTO): when gXbViewRect holds a screen rect as this stack
-- opens, it is only the 3D view, a window of its own on that rect (no panel, no dev server);
-- another stack (the HOWTO stack) calls xbPlayFile. Its cViewOnly is true. Empty = the whole bench.
global gXbViewRect
local sViewOnly
local sLoadOn      -- true when LIB_LOADING_SCREEN's lib_loading is in use (xbLoadingStart)
local sScreensOn   -- true when LIB_SCREENS' lib_screens is in use (xbScreensLoad): Escape shows the pause screen
local sPauseFile, sPauseScene   -- s1-16: the pause screen is a menu file painted by raylib; the scene last painted
local sTitle, sTitleDue, sTitleSkip   -- s1-02: "main" / "start" while the title card shows; show it when the loading screen
                                      -- is gone; a Restart (not a game picked) never opens on it
local sGameFile    -- the game script file playing (the ... menu's Restart)
-- the GAMES list in xRay (LIB_SCREENS tube s1-12): sListFile its card script; sListBack true while a game picked from it
-- plays (it ends: the list again). sMenuTex[file] a still's texture; sMenuGif the lit line's GIF: ["file"] ["image"]
-- ["tex"] ["frames"] ["frame"] ["at"] (ms of the last frame step)
local sListFile, sListBack, sMenuTex, sMenuGif
constant kGamesListRel = "LIB_SCREENS/games/Vibecode3D_Play_GameList.livecodescript"
constant kGifFrameMS = 100   -- a picture's time when the GIF does not say (each picture keeps its own: xbGifDelays)
-- the neon glow (xbNeonLoad): its shaders and two view-sized render textures; the reveal's state
-- sNeonReady: all loaded. sNeonProgress 0..1 (1 = the glow on everywhere: it stays on after a reveal),
-- sNeonWipe 0..4 (kNeonWipes), sNeonSpot "u,v" (0..1 from the top left), sNeonOn false = the game turned it off
-- tg-03: the menu's font and soft glow (see "the menu's soft glow" below)
constant kMenuFontSize = 96                  -- the font is made once at this size and drawn smaller (trilinear, mipmaps)
constant kMenuFontSpacing = 0.02             -- letter spacing, of the letter size
constant kMenuGlowDiv = 2                    -- the glow picture: the view's size / this
constant kMenuGlowSigma = 0.4              -- blur sigma, of the menu file's glow size (glow 15: sigma 6 view pixels)
constant kMenuGlowFat = 0.03               -- the glow words fattened by this much of their size before the blur
constant kMenuGlowGain = 1               -- the blurred glow drawn this many times (added): its strength
local sMenuFont, sMenuFontTried, sMGlowA, sMGlowB, sMGlowATex, sMGlowBTex, sMGlowW, sMGlowH, sMGlowScene
local sNeonReady, sNeonBright, sNeonBlur, sNeonShader, sGlowA, sGlowB, sGlowATex, sGlowBTex, sNeonLocs
local sNeonProgress, sNeonWipe, sNeonSpot, sNeonKey, sNeonOn, sNeonStrength
-- the user's own (... > Options > Glow..., LIB_SCREENS, kept by LIB_CONFIG section "neon"): sNeonUserOn false =
-- no glow whatever the game says; sNeonAmount percent of the strength; sNeonSigma the blur; sNeonLines true =
-- thin lines brighter; sNeonUserWipe a wipe name (else the game's: LIB_LOADING_SCREEN). sNeonTry: TRY A REVEAL.
local sNeonUserOn, sNeonAmount, sNeonSigma, sNeonLines, sNeonUserWipe, sNeonTry
-- true while this frame painted a menu (xbPaintMenu): xbShrink makes the blur smaller
local sMenuPaintedNow
global gNeonOff    -- true: no glow pass at all (tests and GIF logs pin the old picture; gif_log's neon: off)

-------------------------------------------------------------------- open / close

on preOpenStack
   set the defaultStack to the short name of me
   if gXbViewRect is not empty then
      xbViewOnlyOpen
      exit preOpenStack
   end if
   put false into sViewOnly
   put the screenPixelScale into sScale
   if sScale is empty or sScale <= 0 then put 1 into sScale
   -- one stack unit = one screen pixel, so the 3D image is never stretched
   set the scaleFactor of me to 1 / sScale
   set the title of me to "xt3d Test Bench + LIB_MCP + games"
   set the resizable of me to false
   set the destroyStack of me to true   -- closing removes it from memory, so reopening reads the file
   set the width of me to px(kPanelX + kPanelW + 10)
   set the height of me to px(kViewH + 130)
   set the textSize of me to px(12)
   put px(kViewW) into sViewW
   put px(kViewH) into sViewH
   if sFolder is empty then put kTestModels into sFolder
   put 0 into sModel
   put 0 into sAnimCount
   put 0 into sAnimFrames
   put 0 into sLift
   put 1 into sFit
   xbBuildControls
   xbListFolder
   xbPlaceWindow
end preOpenStack

-- centre the window on the main screen; a script-only stack has no saved position,
-- and changing scaleFactor and size can leave it hanging off the screen
command xbPlaceWindow
   set the loc of me to the screenLoc
   if the top of me < 30 then set the top of me to 30
   if the left of me < 0 then set the left of me to 0
end xbPlaceWindow

-- the stack as only a 3D view on gXbViewRect (screen pixels): one image and a hidden
-- info and log field (the game code writes there); 1 stack unit = 1 screen point
command xbViewOnlyOpen
   local i, tW, tH
   put true into sViewOnly
   put 1 into sScale
   set the scaleFactor of me to 1
   set the destroyStack of me to true
   set the cViewOnly of me to true
   set the resizable of me to false
   put item 3 of gXbViewRect - item 1 of gXbViewRect into tW
   put item 4 of gXbViewRect - item 2 of gXbViewRect into tH
   set the rect of me to gXbViewRect
   put tW into sViewW
   put tH into sViewH
   put 0 into sModel
   put 0 into sAnimCount
   put 0 into sAnimFrames
   put 0 into sLift
   put 1 into sFit
   lock screen
   repeat with i = the number of controls of this card down to 1
      delete control i of this card
   end repeat
   create image "view"
   set the rect of image "view" to 0, 0, tW, tH
   set the lockLoc of image "view" to true
   create field "info"
   hide field "info"
   create field "log"
   hide field "log"
   set the backgroundColor of me to black
   unlock screen
end xbViewOnlyOpen

on openStack
   global gXbNoServer      -- a download: no AI port unless its user turned it on
   local tError
   xbLoadXt3d
   if sViewOnly is true then
      try
         get xt3d_Version()
      catch tError
         put "The xt3d extension is not loaded (C:/xt3d/extension)." into field "info"
         exit openStack
      end try
      put 45 into sYaw
      put 25 into sPitch
      put 5 into sDist
      xbStartView
      put "Ready." && xt3d_Version() into field "info"
      exit openStack
   end if
   try
      get xt3d_Version()
   catch tError
      put "The xt3d extension is not loaded." & return & return & \
            "Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test," & return & \
            "then close and reopen this stack." into field "info"
      exit openStack
   end try
   xbPlaceWindow
   -- always on screen: a standalone build once opened it hidden
   if not the visible of me then show me
   -- the dev server (and its error log) starts with the bench; untick to stop it
   if gXbNoServer is not true and not xbDevRunning() then xbDevServer true
   put 45 into sYaw
   put 25 into sPitch
   put 5 into sDist
   xbStartView
   put "Ready. " & xt3d_Version() & return & "Click a model in the list, or Run checks." & return & \
         "Dev server:" && xbDevRunning() & ". Errors go to C:/LIB_MCP/livecode_errors.txt" into field "info"
   -- the default card while Claude is connected: the face (the Face button brings it back)
   if xbDevRunning() then xbShowFace
end openStack

on closeStack
   put false into sListBack
   xbStopGame
   xbStopView
   xbCancelPending
   -- the engine's xt3d edition goes too, so the next open loads the current file
   if there is a stack "VibeEngineXt3d" then
      stop using stack "VibeEngineXt3d"
      delete stack "VibeEngineXt3d"
   end if
   set the scaleFactor of me to 1
   put false into sViewOnly
   set the cViewOnly of me to empty
end closeStack

-- cancel every message this stack still has queued (frame timers, redraws), so closing
-- leaves nothing behind that could keep the old copy in memory
command xbCancelPending
   local tLine, tLong
   put the long name of me into tLong
   repeat for each line tLine in the pendingMessages
      if item 4 to -1 of tLine contains tLong then cancel item 1 of tLine
   end repeat
end xbCancelPending

-- In a standalone (the xt3d_Bench build) load the xt3d extension from where build.bat
-- installs it, so the standalone always uses the latest build and needs no inclusion.
-- The library mapping comes first: the DLL is bound on the first xt3d call.
-- In the IDE the Extension Builder loads it, so nothing happens here.
command xbLoadXt3d
   global gXt3dFolder      -- a download's own extension folder (its launcher sets it); empty: build.bat's
   local tErr, tDir
   put gXt3dFolder into tDir
   if tDir is empty then put "C:/xt3d/extension" into tDir
   if the environment is "development" and sViewOnly is not true then exit xbLoadXt3d
   if the loadedExtensions contains "org.xtalk.raylibxtalk" or the loadedExtensions contains "org.xtalk.xtbridge" then exit xbLoadXt3d
   try
      set the revLibraryMapping["xt3d"] to tDir & "/code/x86_64-win32/xt3d.dll"
      load extension from file (tDir & "/module.2.lcm") with resource path tDir
   catch tErr
   end try
end xbLoadXt3d

function px pLogical
   if sScale is not a number or sScale <= 0 then return round(pLogical)   -- before preOpenStack (a test with no window)
   return round(pLogical * sScale)
end px

-------------------------------------------------------------------- controls

command xbBuildControls
   local i, tX, tY
   lock screen
   repeat with i = the number of controls of this card down to 1
      delete control i of this card
   end repeat

   xbMake "image", "view", 0, 0, kViewW, kViewH
   set the lockLoc of image "view" to true
   -- under the view: the console, always there (owner 22 Nov): its answers (and raylib's log) above, the line below
   xbMake "field", "log", 0, kViewH + 6, kViewW, 92
   set the vScrollbar of field "log" to true
   set the textSize of field "log" to px(11)
   xbMake "field", "conIn", 0, kViewH + 100, kViewW, 22
   set the textSize of field "conIn" to px(12)
   xbConsoleSetup

   put kPanelX into tX
   put 8 into tY
   xbMake "button", "folderBtn", tX, tY, 70, 24, "Folder..."
   xbMake "field", "folder", tX + 76, tY + 2, kPanelW - 76, 22
   set the textSize of field "folder" to px(10)
   add 30 to tY
   xbMake "list", "fileList", tX, tY, kPanelW, 150
   add 156 to tY
   xbMake "button", "loadBtn", tX, tY, 120, 24, "Load file..."
   xbMake "button", "checksBtn", tX + 130, tY, 120, 24, "Run checks"
   add 32 to tY
   xbMake "checkbox", "spinChk", tX, tY, 80, 20, "Spin"
   xbMake "checkbox", "gridChk", tX + 85, tY, 80, 20, "Grid"
   xbMake "checkbox", "tintChk", tX + 170, tY, 80, 20, "Tint"
   add 22 to tY
   xbMake "checkbox", "solidChk", tX, tY, 80, 20, "Solid"
   xbMake "checkbox", "wiresChk", tX + 85, tY, 80, 20, "Wires"
   add 22 to tY
   xbMake "checkbox", "cullChk", tX, tY, 80, 20, "Culling"
   xbMake "checkbox", "frontChk", tX + 85, tY, 160, 20, "Cull front faces"
   set the hilite of button "gridChk" to true
   set the hilite of button "tintChk" to true
   set the hilite of button "solidChk" to true
   set the hilite of button "wiresChk" to true
   add 28 to tY
   xbMake "option", "animMenu", tX, tY, kPanelW, 24
   add 30 to tY
   xbMake "checkbox", "playChk", tX, tY + 2, 60, 20, "Play"
   set the hilite of button "playChk" to true
   xbMake "scrollbar", "frameBar", tX + 62, tY, kPanelW - 62, 22
   add 30 to tY
   xbMake "button", "camBtn", tX, tY, 104, 24, "Reset camera"
   xbMake "button", "faceBtn", tX + 110, tY, 64, 24, "Face"
   xbMake "button", "unloadBtn", tX + 180, tY, 70, 24, "Unload"
   add 30 to tY
   xbMake "button", "gamesBtn", tX, tY, 78, 24, "Games"
   xbMake "button", "examplesBtn", tX + 86, tY, 78, 24, "Editor"
   xbMake "button", "stopGameBtn", tX + 172, tY, 78, 24, "Stop game"
   add 30 to tY
   xbMake "button", "gameListBtn", tX, tY, 120, 24, "Game list"
   add 30 to tY
   xbMake "checkbox", "devChk", tX, tY, kPanelW, 20, "Dev server (lets Claude drive this bench)"
   set the hilite of button "devChk" to xbDevRunning()
   add 26 to tY
   xbMake "field", "info", tX, tY, kPanelW, kViewH + 124 - tY
   set the vScrollbar of field "info" to true
   set the textSize of field "info" to px(11)
   xbAnimMenu
   unlock screen
end xbBuildControls

-- xbMake type, name, left, top, width, height [, label]   (logical pixels)
command xbMake pType, pName, pLeft, pTop, pWidth, pHeight, pLabel
   switch pType
      case "image"
         create image pName
         break
      case "field"
      case "list"
         create field pName
         set the lockText of it to true
         set the dontWrap of it to (pType is "list")
         if pType is "list" then
            set the listBehavior of it to true
            set the vScrollbar of it to true
         end if
         break
      case "scrollbar"
         create scrollbar pName
         set the style of it to "scale"
         set the startValue of it to 0
         set the endValue of it to 1
         set the showValue of it to false
         break
      default
         create button pName
         if pType is "checkbox" then
            set the style of it to "checkbox"
         else if pType is "option" then
            set the style of it to "menu"
            set the menuMode of it to "option"
         end if
         if pLabel is not empty then set the label of it to pLabel
         -- never the keyboard's: Space or Return would press it again during a game (owner 15 Dec)
         set the traversalOn of it to false
   end switch
   set the rect of it to px(pLeft), px(pTop), px(pLeft + pWidth), px(pTop + pHeight)
end xbMake

command xbListFolder
   local tFiles, tOld
   put the defaultFolder into tOld
   set the defaultFolder to sFolder
   if the result is not empty then
      put empty into tFiles
   else
      put the files into tFiles
   end if
   set the defaultFolder to tOld
   filter tFiles with regex pattern kModelTypes
   sort lines of tFiles
   put sFolder into field "folder"
   put tFiles into field "fileList"
   put "models" into sListMode
end xbListFolder

command xbAnimMenu
   local i, tMenu, tInfo
   if sAnimCount > 0 then
      repeat with i = 0 to sAnimCount - 1
         put xt3d_ModelAnimationInfo(sAnimFirst + i) into tInfo
         -- name,boneCount,keyframeCount (the name may itself hold commas)
         put i & ": " & item 1 to -3 of tInfo & " (" & item -1 of tInfo & " frames)" & return after tMenu
      end repeat
      delete the last char of tMenu
   else
      put "(no animations)" into tMenu
   end if
   set the text of button "animMenu" to tMenu
   set the menuHistory of button "animMenu" to 1
end xbAnimMenu

-------------------------------------------------------------------- events

on mouseUp pButton
   local tLabel
   put false into sDragging
   -- the ... over the view (a game plays): found by where the click was, its menu pops up on the release
   put xbMenuLabelAt(the mouseLoc) into tLabel
   if tLabel is not empty then
      xbMenuOpen tLabel
      exit mouseUp
   end if
   switch the short name of the target
      case "folderBtn"
         xbStopGame
         answer folder "Choose a folder of models" with sFolder
         if it is not empty then
            put it into sFolder
            xbListFolder
         end if
         break
      case "gameListBtn"
         xbListStart
         break
      case "fileList"
         put false into sListBack
         if the selectedText of field "fileList" is empty then break
         if sListMode is "games" then
            xbPlayGame the selectedText of field "fileList"
         else if sListMode is "examples" then
            xbPlayExample the selectedText of field "fileList"
         else
            xbLoadModel sFolder & "/" & the selectedText of field "fileList"
         end if
         break
      case "gamesBtn"
         xbListGames
         break
      case "examplesBtn"
         xbListExamples
         break
      case "stopGameBtn"
         put false into sListBack
         xbStopGame
         put "Game stopped." into field "info"
         break
      case "view"
         -- a click in the view gives the keys back from the console line to the view (and the game)
         focus on nothing
         -- s1-16: the painted pause screen takes the click
         if sPauseFile is true and xbPaused() then
            xbPauseClick the mouseH, the mouseV
            break
         end if
         -- a click in the view while a game runs is the game's click
         -- s1-31: a line of the game's overlay takes it first
         if pButton is 1 and xbOverlayClick(the mouseH, the mouseV) then break
         if sGameOn is true and not xbLoadingBusy() and not xbPaused() then dispatch "Game.OnClick" to this card with the mouseH, the mouseV, pButton
         break
      case "loadBtn"
         answer file "Choose a model file (glb, gltf, obj, iqm, m3d, vox)"
         if it is not empty then xbLoadModel it
         break
      case "checksBtn"
         xbRunChecks
         break
      case "camBtn"
         put 45 into sYaw
         put 25 into sPitch
         put 5 into sDist
         put 0 into sAngle
         break
      case "devChk"
         xbDevServer the hilite of button "devChk"
         break
      case "faceBtn"
         xbShowFace
         break
      case "unloadBtn"
         xbUnloadModel
         put "No model loaded." into field "info"
         break
   end switch
   -- any click may have changed the picture (a checkbox, the camera, a model)
   xbRedraw
end mouseUp

on mouseRelease
   put false into sDragging
end mouseRelease

on mouseDown
   if xbMenuLabelAt(the mouseLoc) is not empty then exit mouseDown     -- the ...'s press: no drag, no game click
   if the short name of the target is "view" and sGameOn is not true then
      put true into sDragging
      put the mouseH into sDragX
      put the mouseV into sDragY
   end if
end mouseDown

on mouseMove pX, pY
   -- s1-16: over the painted pause screen the mouse lights its lines
   if sPauseFile is true and xbPaused() and sDragging is not true then
      xbPauseHover pX, pY
      pass mouseMove
   end if
   if sOver is true then xbOverlayHover pX, pY
   if sDragging is not true then pass mouseMove
   if the mouse is up then
      put false into sDragging
      exit mouseMove
   end if
   subtract (pX - sDragX) * 0.4 from sYaw
   add (pY - sDragY) * 0.4 to sPitch
   put max(-85, min(85, sPitch)) into sPitch
   put pX into sDragX
   put pY into sDragY
   xbRedraw
end mouseMove

-- the mouse wheel arrives as raw keys 65308 (down) and 65309 (up)
on rawKeyDown pKey
   global bPaused
   -- a game in the view: Escape pauses it (LIB_ALPHA rule 18; 29 Nov 2026, LIB_SCREENS step 3b): RESUME / EXIT
   -- over the view; EXIT ends the game as Escape used to. Up / Down / Return pick while it is up.
   if sGameOn is true and not xbConsoleTyping() then
      if pKey is 65307 then
         -- s1-16: the pause screen from a file: Escape first goes back a page or out of "Are you sure?"
         if xbPauseKey(pKey) then exit rawKeyDown
         if sTitle is not empty then exit rawKeyDown       -- s1-02: Escape on the title card does nothing
         xbTogglePause
         exit rawKeyDown
      end if
      if bPaused is true and sScreensOn is true then
         if sPauseFile is true then
            if xbPauseKey(pKey) then
               exit rawKeyDown
            end if
         else if Screens.Key(pKey) then
            exit rawKeyDown
         end if
      end if
      -- Return, Enter and Space never press a bench button while a game plays (owner 15 Dec: Return went back to the
      -- GAMES list). They do nothing unless the game (its card, before this) or a menu that is up uses them.
      if pKey is among the items of "65293,65421,32" and the focusedObject is not empty then
         if word 1 of the name of the focusedObject is "button" then
            focus on nothing
            exit rawKeyDown
         end if
      end if
   end if
   if (pKey is 65308 or pKey is 65309) and the mouseLoc is within the rect of image "view" then
      if pKey is 65308 then
         multiply sDist by 1.1
      else
         divide sDist by 1.1
      end if
      put max(0.5, min(200, sDist)) into sDist
      xbRedraw
   else
      pass rawKeyDown
   end if
end rawKeyDown

-- Escape is the pause's while a game plays (the engine would end the game)
on escapeKey
   if sGameOn is true then exit escapeKey
   pass escapeKey
end escapeKey

on menuPick pItem
   if the short name of the target is "animMenu" and sAnimCount > 0 then
      xbSelectAnim the menuHistory of button "animMenu" - 1
   end if
end menuPick

on scrollbarDrag pValue
   if the short name of the target is "frameBar" and sSettingSlider is not true then
      put pValue into sAnimFrame
      set the hilite of button "playChk" to false
      xbRedraw
   end if
end scrollbarDrag

-------------------------------------------------------------------- the console (owner, 22 Nov 2026)
-- Always there under the view: LIB_ig3d's lib_console (the same as iGame3D XT's Window > Console).
-- Typing fills in an engine name, Tab = a menu of what fits ("Entity." + Tab), Return runs the line
-- here (Con.DoHere: the engine's calls, and the bench's own xb... handlers), Up/Down the lines before,
-- help, clear. While the line has the keyboard a game waits; a click on the view gives the keys back.

command xbConsoleSetup
   local tLib, tErr
   if there is not a field "conIn" then exit xbConsoleSetup
   put xbFindAbove("LIB_ig3d/livecode/lib_console.livecodescript") into tLib
   if tLib is empty then
      put "No console: LIB_ig3d/livecode/lib_console.livecodescript not found above this stack." into field "log"
      set the lockText of field "conIn" to true
      exit xbConsoleSetup
   end if
   try
      if not ("LibConsole" is among the lines of the stacksInUse) then start using stack tLib
      Con.Load
      if the result is not empty then put "Console: " & the result into field "log"
      Con.Attach the long id of field "conIn", the long id of field "log", the long id of me
      set the cConHint of field "conIn" to "the engine runs only while a game plays (Games, pick one)"
   catch tErr
      put "No console:" && line 1 of tErr into field "log"
      exit xbConsoleSetup
   end try
   if field "log" is empty then put "Console: type Entity. and press Tab; Return runs the line; help lists the groups. A click on the view gives the keys back." into field "log"
end xbConsoleSetup

-- Tab anywhere in the bench (the line lost the keyboard: a click, a redraw) is the console's Tab,
-- EXCEPT while a game plays (ISSUES 0015, the cheap guard): then Tab is the game's (it reads the
-- keysDown, Thrmnlra's card tabKey comes first) and nothing happens here. Tab in the line is always
-- the console's (the line's own tabKey).
on tabKey
   if there is a field "conIn" and the cConOut of field "conIn" is not empty and the short name of the target is not "conIn" then
      if Con.TabIsMine(sGameOn) then
         Con.TabFromHost the long id of field "conIn"
      end if
   else
      pass tabKey
   end if
end tabKey

-- for a test with no window: true while a game runs in the bench
function xbGameOn
   return sGameOn is true
end xbGameOn

function xbConsoleTyping
   local tErr
   if not ("LibConsole" is among the lines of the stacksInUse) then return false
   try
      return Con.Typing()
   catch tErr
      return false
   end try
end xbConsoleTyping

-- a console line runs here (the bench's stack script): the engine's calls and the xb... handlers
on Con.DoHere pGlobals, pCode, pIsValue
   local tAnswer
   if pIsValue then
      do pGlobals & cr & "put (" & pCode & ") into tAnswer"
   else
      do pGlobals & cr & pCode
      put the result into tAnswer
   end if
   xbRedraw
   return tAnswer
end Con.DoHere

-------------------------------------------------------------------- dev server

-- the server is the LIB_MCP library (a separate project), so it survives this bench being reloaded
command xbDevServer pOn
   local tPath
   if pOn then
      put xbFindLibMCP() into tPath
      if tPath is empty then
         put "Dev server: LIB_MCP not found next to this project" & return & \
               "(looked for LIB_MCP/livecode/lib_mcp.livecodescript above" && the effective filename of me & ")" into field "info"
         set the hilite of button "devChk" to false
         exit xbDevServer
      end if
      start using stack tPath
      DevServer.Start 8766, the short name of me
      put the result into field "info"
      set the hilite of button "devChk" to xbDevRunning()
   else
      if xbDevRunning() then DevServer.Stop
      put "Dev server stopped." into field "info"
   end if
end xbDevServer

-- walk up from this file; at each folder look for a LIB_MCP project beside it
function xbFindLibMCP
   local tPath, tTry
   put the effective filename of me into tPath
   set the itemDel to "/"
   repeat 6 times
      delete item -1 of tPath
      if tPath is empty then exit repeat
      put tPath & "/LIB_MCP/livecode/lib_mcp.livecodescript" into tTry
      if there is a file tTry then return tTry
   end repeat
   return empty
end xbFindLibMCP

function xbDevRunning
   local tErr
   try
      return DevServer.Running()
   catch tErr
      return false
   end try
end xbDevRunning

-- called by the dev server: run statements / evaluate an expression in this script,
-- so its handlers and script locals are reachable
command DevServer.Exec pCode
   local tErr
   local tResult
   try
      do pCode
      put the result into tResult
   catch tErr
      DevServer.LogError tErr, "/run in the bench"
      xbRedraw
      return "ERROR:" & return & DevServer.ErrorText(tErr)
   end try
   -- code run from Claude Code may have changed what the view shows
   xbRedraw
   return tResult
end DevServer.Exec

function DevServer.Eval pExpr
   local tErr
   try
      return value(pExpr)
   catch tErr
      DevServer.LogError tErr, "/eval in the bench"
      return "ERROR:" & return & DevServer.ErrorText(tErr)
   end try
end DevServer.Eval

-------------------------------------------------------------------- view

command xbStartView
   if sRunning is true then exit xbStartView
   -- raylib's own messages go to a file; INFO while loading, WARNING while running
   get xt3d_SetTraceLogFile(kRaylibLog)
   xt3d_SetTraceLogLevel 3
   xt3d_InitHidden sViewW, sViewH, "xt3d test bench"
   put xt3d_LoadRenderTexture(sViewW, sViewH) into sTarget
   put xt3d_LoadRenderTexture(sViewW * kSample, sViewH * kSample) into sBig
   put xt3d_RenderTextureGetTexture(sBig) into sBigTexture
   xt3d_SetTextureFilter sBigTexture, 1     -- 1 = bilinear, for the shrink
   xbNeonLoad
   put xt3d_CameraCreate(6,5,6, 0,0.5,0, 0,1,0, 45, 0) into sCamera
   xt3d_SetTraceLogLevel 4
   put 0 into sModel
   put 0 into sAnimCount
   put 0 into sAngle
   put 0 into sFrames
   put 0 into sFPS
   put the milliseconds into sLastTick
   put sLastTick into sFPSTick
   put true into sRunning
   xbShowLog
   put true into sDirty
   xbFrame
end xbStartView

-- Ask for one new frame: call after anything that changes what the view shows. Cheap to
-- call often; the frame is drawn once, after the current handler finishes. If the loop
-- is already running (Spin, an animation playing) the next frame picks the change up.
command xbRedraw
   put true into sDirty
   if sRunning is not true or sFrameMsg is not empty or sGameOn is true then exit xbRedraw
   -- waking from rest: restart the clocks so Spin and animation don't jump ahead
   put the milliseconds into sLastTick
   put sLastTick into sFPSTick
   put 0 into sFrames
   send "xbFrame" to me in 0 milliseconds
   put the result into sFrameMsg
end xbRedraw

-- true while the picture changes by itself, so the loop must keep running
function xbMoving
   if there is not a button "spinChk" then return false
   if the hilite of button "spinChk" then return true
   if sModel > 0 and sAnimFrames > 0 and the hilite of button "playChk" then return true
   return false
end xbMoving

command xbStopView
   if sRunning is not true then exit xbStopView
   put false into sRunning
   if sFrameMsg is not empty then cancel sFrameMsg
   put empty into sFrameMsg
   xbUnloadModel
   xbNeonFree
   xbMenuGlowFree
   xt3d_UnloadRenderTexture sTarget
   xt3d_UnloadRenderTexture sBig
   xt3d_CameraFree sCamera
   xt3d_CloseWindow
end xbStopView

command xbFrame
   local tNow, tSeconds, tYaw, tPitch, tEX, tEY, tEZ, tTint, tWire, tText, tMoving
   put empty into sFrameMsg
   if sRunning is not true or sGameOn is true then exit xbFrame
   if sViewOnly is true then exit xbFrame      -- only games draw in the view-only mode
   -- at rest with nothing changed: draw nothing and sleep until xbRedraw
   put xbMoving() into tMoving
   if not tMoving and sDirty is not true then exit xbFrame
   put false into sDirty
   put the milliseconds into tNow
   put (tNow - sLastTick) / 1000 into tSeconds
   put tNow into sLastTick
   add 1 to sFrames
   if tNow - sFPSTick >= 1000 then
      put round(sFrames * 1000 / (tNow - sFPSTick)) into sFPS
      put 0 into sFrames
      put tNow into sFPSTick
   end if
   if the hilite of button "spinChk" then add kSpin * tSeconds to sAngle

   -- animation
   if sModel > 0 and sAnimFrames > 0 then
      if the hilite of button "playChk" then
         add kAnimFPS * tSeconds to sAnimFrame
         repeat while sAnimFrame >= sAnimFrames
            subtract sAnimFrames from sAnimFrame
         end repeat
         put true into sSettingSlider
         set the thumbPosition of scrollbar "frameBar" to trunc(sAnimFrame)
         put false into sSettingSlider
      end if
      xt3d_UpdateModelAnimation sModel, sAnimFirst + sAnim, sAnimFrame
   end if

   -- orbit camera around the model's middle
   put sYaw * pi / 180 into tYaw
   put sPitch * pi / 180 into tPitch
   put sDist * cos(tPitch) * sin(tYaw) into tEX
   put sLift + sDist * sin(tPitch) into tEY
   put sDist * cos(tPitch) * cos(tYaw) into tEZ
   xt3d_CameraSet sCamera, tEX, tEY, tEZ, 0, sLift, 0, 0, 1, 0, 45, 0

   xt3d_BeginTextureMode sBig
   xt3d_ClearBackground 30, 30, 40, 255
   xt3d_BeginMode3D sCamera
   if the hilite of button "gridChk" then xt3d_DrawGrid 10, 1
   if sModel > 0 then
      xt3d_SetBackfaceCulling the hilite of button "cullChk"
      if the hilite of button "frontChk" then
         xt3d_SetCullFace 0
      else
         xt3d_SetCullFace 1
      end if
      if sWireColor is not empty then
         -- a line-only model (the face card): its lines, nothing else
         xt3d_DrawModelWiresEx sModel, 0,sLift,0, 0,1,0, sAngle, sFit,sFit,sFit, item 1 of sWireColor, item 2 of sWireColor, item 3 of sWireColor, 255
         if sModel2 > 0 then
            xt3d_DrawModelWiresEx sModel2, 0,sLift,0, 0,1,0, sAngle, sFit,sFit,sFit, item 1 of sWireColor2, item 2 of sWireColor2, item 3 of sWireColor2, 255
         end if
      else if the hilite of button "tintChk" then
         put "255,160,0" into tTint
      else
         put "255,255,255" into tTint
      end if
      if sWireColor is not empty then
         -- drawn above
      else if the hilite of button "solidChk" then
         xt3d_DrawModelEx sModel, 0,sLift,0, 0,1,0, sAngle, sFit,sFit,sFit, item 1 of tTint, item 2 of tTint, item 3 of tTint, 255
         put "0,0,0" into tWire
      else
         put tTint into tWire
      end if
      if the hilite of button "wiresChk" and sWireColor is empty then
         xt3d_DrawModelWiresEx sModel, 0,sLift,0, 0,1,0, sAngle, sFit,sFit,sFit, item 1 of tWire, item 2 of tWire, item 3 of tWire, 255
      end if
      xt3d_SetCullFace 1
      xt3d_SetBackfaceCulling true
   end if
   xt3d_EndMode3D
   if tMoving then
      put sFPS & " fps" into tText
   else
      put "at rest" into tText
   end if
   if sModel > 0 and sAnimFrames > 0 then put "   frame " & trunc(sAnimFrame) & " / " & sAnimFrames after tText
   if sModel = 0 then put "   no model loaded" after tText
   xt3d_DrawText tText, 10 * kSample, 10 * kSample, 20 * kSample, 255,255,255,255
   xt3d_EndTextureMode

   -- shrink into the view-sized target (negative source height keeps it upright)
   xt3d_BeginTextureMode sTarget
   xt3d_DrawTexturePro sBigTexture, 0,0,sViewW * kSample,-(sViewH * kSample), 0,0,sViewW,sViewH, 0,0, 0, 255,255,255,255
   xt3d_EndTextureMode
   set the imageData of image "view" to xt3d_RenderTextureImageData(sTarget)

   -- keep going only while something moves (Spin or animation may have just stopped)
   if xbMoving() then
      send "xbFrame" to me in kFrameMS milliseconds
      put the result into sFrameMsg
   end if
end xbFrame

-------------------------------------------------------------------- models

command xbLoadModel pPath
   local i, tBox, tSizeX, tSizeY, tSizeZ, tCX, tCY, tCZ, tBiggest, tAnims, tInfo
   xbStopGame
   if sRunning is not true then xbStartView
   xbUnloadModel
   xt3d_SetTraceLogLevel 3
   put xt3d_LoadModel(pPath) into sModel
   if sModel is not a number or sModel <= 0 then
      put 0 into sModel
      xt3d_SetTraceLogLevel 4
      put "Could not load:" & return & pPath & return & return & "See the raylib lines below the view." into field "info"
      xbShowLog
      return false
   end if
   put pPath into sModelPath
   xbFitModel
   put the result into tBox
   put item 4 of tBox - item 1 of tBox into tSizeX
   put item 5 of tBox - item 2 of tBox into tSizeY
   put item 6 of tBox - item 3 of tBox into tSizeZ

   -- animations: "firstHandle,count"; handles are consecutive
   put xt3d_LoadModelAnimations(pPath) into tAnims
   put item 1 of tAnims into sAnimFirst
   put item 2 of tAnims into sAnimCount
   if sAnimCount is not a number then put 0 into sAnimCount
   xt3d_SetTraceLogLevel 4
   xbAnimMenu
   xbSelectAnim 0

   put "file: " & pPath & return into tInfo
   put "meshes,materials,bones: " & xt3d_ModelInfo(sModel) & return after tInfo
   put "bounding box: " & tBox & return after tInfo
   put "size: " & tSizeX & ", " & tSizeY & ", " & tSizeZ & return after tInfo
   put "animations: " & sAnimCount & return after tInfo
   repeat with i = 0 to sAnimCount - 1
      put "  " & i & ": " & xt3d_ModelAnimationInfo(sAnimFirst + i) & "  (name,bones,frames)" & return after tInfo
   end repeat
   put tInfo into field "info"
   xbShowLog
   return true
end xbLoadModel

-- scale sModel to 2 units across, centre it on its own origin and stand it on the grid;
-- returns its bounding box (minX,minY,minZ,maxX,maxY,maxZ)
command xbFitModel
   local tBox, tSizeY, tCX, tCY, tCZ, tBiggest
   put xt3d_GetModelBoundingBox(sModel) into tBox
   put item 5 of tBox - item 2 of tBox into tSizeY
   put (item 1 of tBox + item 4 of tBox) / 2 into tCX
   put (item 2 of tBox + item 5 of tBox) / 2 into tCY
   put (item 3 of tBox + item 6 of tBox) / 2 into tCZ
   put max(item 4 of tBox - item 1 of tBox, tSizeY, item 6 of tBox - item 3 of tBox) into tBiggest
   if tBiggest <= 0 then put 1 into tBiggest
   put 2 / tBiggest into sFit
   put tSizeY * sFit / 2 into sLift
   -- move the model's middle to its origin, so it sits on the grid and spins about its middle
   xt3d_ModelSetTransform sModel, 1,0,0,0, 0,1,0,0, 0,0,1,0, -tCX,-tCY,-tCZ,1
   return tBox
end xbFitModel

-- The face card: Claude's face from LIB_MCP's assets (a 1-bit grid) as raised wireframe
-- blocks on a grid panel, made with LIB_MAP. All its lines are one mesh, so the whole
-- face is one draw call a frame. Each line is stored as a sliver triangle, which raylib's
-- wire mode draws as that line. Shown by itself when the dev server starts.
command xbShowFace
   local tLib, tMapLib, tFaceFile, tGrid, tBlank, tEdges, tCount, tMatrix
   xbStopGame
   put xbFindLibMCP() into tLib
   if tLib is empty then
      put "Face: LIB_MCP not found next to this project." into field "info"
      exit xbShowFace
   end if
   set the itemDel to "/"
   put item 1 to -3 of tLib & "/assets/claude_face_bits.txt" into tFaceFile
   put item 1 to -4 of tLib & "/LIB_MAP/livecode/lib_map.livecodescript" into tMapLib
   set the itemDel to comma
   if there is not a file tFaceFile or there is not a file tMapLib then
      put "Face: needs" && tFaceFile & return & "and" && tMapLib into field "info"
      exit xbShowFace
   end if
   -- always the current file: an older LIB_MAP may still be in memory
   if there is a stack "LIB_MAP" then
      stop using stack "LIB_MAP"
      delete stack "LIB_MAP"
   end if
   start using stack tMapLib
   if sRunning is not true then xbStartView
   put URL ("file:" & tFaceFile) into tGrid
   xbUnloadModel
   -- the panel's grid (dim) is the main model, so the fit is taken from the whole picture;
   -- the face's blocks (bright) are a second model placed the same way
   put tGrid into tBlank
   replace "1" with "0" in tBlank
   put Map.BlockEdges(tBlank, 0.1, 0.6, true) into tEdges
   put xbLinesModel(tEdges) into sModel
   put Map.BlockEdges(tGrid, 0.1, 0.6, false) into tEdges
   put the number of lines of tEdges into tCount
   put xbLinesModel(tEdges) into sModel2
   if sModel is 0 or sModel2 is 0 then
      put "Face: could not build the meshes." into field "info"
      exit xbShowFace
   end if
   xbFitModel
   put xt3d_ModelGetTransform(sModel) into tMatrix
   xt3d_ModelSetTransform sModel2, item 1 of tMatrix, item 2 of tMatrix, item 3 of tMatrix, item 4 of tMatrix, \
         item 5 of tMatrix, item 6 of tMatrix, item 7 of tMatrix, item 8 of tMatrix, \
         item 9 of tMatrix, item 10 of tMatrix, item 11 of tMatrix, item 12 of tMatrix, \
         item 13 of tMatrix, item 14 of tMatrix, item 15 of tMatrix, item 16 of tMatrix
   put "30,95,105" into sWireColor
   put "130,250,250" into sWireColor2
   put "claude face" into sModelPath
   -- a three-quarter view, a little from above, no floor grid
   put 28 into sYaw
   put 16 into sPitch
   put 3.0 into sDist
   put 0 into sAngle
   set the hilite of button "spinChk" to false
   set the hilite of button "gridChk" to false
   put "Claude (LIB_MCP connected)" & return & tCount && "face lines + panel grid, two draw calls a frame" & return & \
         "from" && tFaceFile into field "info"
   xbRedraw
end xbShowFace

-- line segments (x1,y1,z1,x2,y2,z2 per line) as one model for wire drawing: each segment
-- becomes a sliver triangle, which raylib's wire mode draws as that line. 0 on failure.
function xbLinesModel pSegments
   local tSeg, tVerts, tMesh
   repeat for each line tSeg in pSegments
      put item 1 to 3 of tSeg & return & item 4 to 6 of tSeg & return & \
            item 4 of tSeg + 0.0004 & "," & item 5 of tSeg + 0.0004 & "," & item 6 of tSeg & return after tVerts
   end repeat
   if tVerts is empty then return 0
   delete the last char of tVerts
   put xt3d_MeshFromText(tVerts, "", "") into tMesh
   if tMesh is not a number or tMesh <= 0 then return 0
   return xt3d_LoadModelFromMesh(tMesh)
end xbLinesModel

command xbSelectAnim pIndex
   put 0 into sAnimFrame
   put 0 into sAnimFrames
   put 0 into sAnim
   if sAnimCount > 0 and pIndex >= 0 and pIndex < sAnimCount then
      put pIndex into sAnim
      put item -1 of xt3d_ModelAnimationInfo(sAnimFirst + sAnim) into sAnimFrames
   end if
   put true into sSettingSlider
   set the endValue of scrollbar "frameBar" to max(1, sAnimFrames - 1)
   set the thumbPosition of scrollbar "frameBar" to 0
   put false into sSettingSlider
   xbRedraw
end xbSelectAnim

command xbUnloadModel
   if sAnimCount > 0 then xt3d_UnloadModelAnimations sAnimFirst
   if sModel > 0 then xt3d_UnloadModel sModel
   if sModel2 > 0 then xt3d_UnloadModel sModel2
   put 0 into sModel
   put 0 into sModel2
   put 0 into sAnimCount
   put 0 into sAnimFrames
   put 0 into sLift
   put 1 into sFit
   put empty into sModelPath
   put empty into sWireColor
   put empty into sWireColor2
   if there is a button "animMenu" then xbAnimMenu
   xbRedraw
end xbUnloadModel

-- warnings, errors and load reports from raylib's log, newest last
command xbShowLog
   local tLog, tCount
   if there is not a file kRaylibLog then exit xbShowLog
   put URL ("file:" & kRaylibLog) into tLog
   filter tLog with regex pattern "(WARNING|ERROR|FATAL|MODEL:|ANIM)"
   put the number of lines of tLog into tCount
   if tCount > 40 then put line tCount - 39 to tCount of tLog into tLog
   put tLog into field "log"
   set the vScroll of field "log" to 100000
end xbShowLog

-------------------------------------------------------------------- checks

command xbStep pText
   open file kCheckLog for append
   write pText & return to file kCheckLog
   close file kCheckLog
end xbStep

command xbCheck pName, pGot, pExpected
   local tLine
   if pGot is pExpected then
      put "PASS  " & pName into tLine
   else
      put "FAIL  " & pName & "   got [" & pGot & "] expected [" & pExpected & "]" into tLine
   end if
   put tLine & return after sReport
   xbStep "   " & tLine
   put sReport into field "info"
end xbCheck

command xbNote pText
   put "      " & pText & return after sReport
   xbStep "   " & pText
   put sReport into field "info"
end xbNote

on xbRunChecks
   local tKeep, tFiles, tFile, tInfo, tExpect, tData
   put empty into sReport
   put empty into URL ("file:" & kCheckLog)
   put sModelPath into tKeep
   put "Running checks... (each step is logged to " & kCheckLog & ")" into field "info"

   -- 1. crash guards: with no window, these must do nothing instead of crashing
   xbStep "G0 close the view"
   xbStopView
   xbStep "G1 IsWindowReady with no window"
   xbCheck "no window is open", xt3d_IsWindowReady(), "false"
   xbStep "G2 DrawCube with no window"
   xt3d_DrawCube 0,0,0, 1,1,1, 255,0,0,255
   xbCheck "DrawCube with no window did not crash", "ok", "ok"
   xbStep "G3 LoadModel with no window"
   xbCheck "LoadModel with no window answers 0", xt3d_LoadModel(kTestModels & "/skinned_bend.glb"), 0
   xbStep "G4 GetMousePosition with no window"
   xbCheck "GetMousePosition with no window answers empty", xt3d_GetMousePosition(), empty
   xbStep "G5 CloseWindow with no window"
   xt3d_CloseWindow
   xbCheck "CloseWindow with no window did not crash", "ok", "ok"
   xbStep "G6 UnloadModel 7 with no window"
   xt3d_UnloadModel 7
   xbCheck "UnloadModel with no window did not crash", "ok", "ok"

   -- 2. work that needs no window
   xbStep "P1 ColorToInt"
   xbCheck "ColorToInt(1,2,3,4)", xt3d_ColorToInt(1,2,3,4), 16909060
   xbStep "P2 CheckCollisionSpheres"
   xbCheck "spheres 1.5 apart touch", xt3d_CheckCollisionSpheres(0,0,0,1, 1.5,0,0,1), "true"
   xbStep "P3 Version"
   xbCheck "Version starts with xt3d", (xt3d_Version() begins with "xt3d "), "true"

   -- 3. reopen and load every test model
   xbStep "W1 open the view again"
   xbStartView
   xbCheck "window open again", xt3d_IsWindowReady(), "true"
   put "skinned_bend.glb,3,1" & return & "body_block_baked.glb,65,1" into tExpect
   put the defaultFolder into tData
   set the defaultFolder to kTestModels
   put the files into tFiles
   set the defaultFolder to tData
   filter tFiles with regex pattern kModelTypes
   repeat for each line tFile in tFiles
      xbStep "M load " & tFile
      xbLoadModel kTestModels & "/" & tFile
      if the result is not "true" then
         xbCheck tFile & " loads", "failed", "loaded"
         next repeat
      end if
      put xt3d_ModelInfo(sModel) into tInfo
      repeat for each line tData in tExpect
         if item 1 of tData is tFile then
            xbCheck tFile & " bones", item 3 of tInfo, item 2 of tData
            xbCheck tFile & " animations", sAnimCount, item 3 of tData
            put empty into tFile
            exit repeat
         end if
      end repeat
      if tFile is not empty then xbNote tFile & ": meshes,materials,bones " & tInfo & ", animations " & sAnimCount
   end repeat
   xbUnloadModel

   -- 4. one frame copied into LiveCode
   xbStep "F1 frame copy"
   put xt3d_RenderTextureImageData(sTarget) into tData
   xbCheck "frame bytes", the number of bytes in tData, sViewW * sViewH * 4

   xbStep "done"
   put return & "Done. Log: " & kCheckLog after sReport
   if tKeep is not empty then
      xbLoadModel tKeep
      put sReport & return & return & field "info" into field "info"
   else
      put sReport into field "info"
   end if
end xbRunChecks

-------------------------------------------------------------------- games (Vibecode3D card scripts)

-- walk up from this file; at each folder try pRelative beneath it
function xbFindAbove pRelative
   local tPath, tTry
   put the effective filename of me into tPath
   set the itemDel to "/"
   repeat 8 times
      delete item -1 of tPath
      if tPath is empty then exit repeat
      put tPath & "/" & pRelative into tTry
      if there is a file tTry or there is a folder tTry then return tTry
   end repeat
   return empty
end xbFindAbove

-- the game list: one line per Vibecode3D_Play_<Name>.livecodescript, shown as <Name>
command xbListGames
   local tOld, tFiles, tFile, tList
   xbStopGame
   put xbFindAbove(kGamesRel) into sGamesFolder
   if sGamesFolder is empty then
      put "Games: no" && kGamesRel && "folder found above" && the effective filename of me into field "info"
      exit xbListGames
   end if
   put the defaultFolder into tOld
   set the defaultFolder to sGamesFolder
   put the files into tFiles
   set the defaultFolder to tOld
   repeat for each line tFile in tFiles
      if tFile begins with "Vibecode3D_Play_" and tFile ends with ".livecodescript" then
         put char 17 to -16 of tFile & return after tList
      end if
   end repeat
   delete the last char of tList
   sort lines of tList
   put "games" into sListMode
   put sGamesFolder into field "folder"
   put tList into field "fileList"
   put "Vibecode3D games from" && sGamesFolder & return & "Click one to play it in the 3D view. Escape pauses (RESUME or EXIT), Stop game ends it." into field "info"
end xbListGames

-- the engine's xt3d edition, loaded once (made by tools/make_vibe_xt3d.py). Found beside
-- this file, or as testbench/vibe_engine_xt3d.livecodescript in a folder above it (so a
-- copy of this script in another stack or a standalone finds it too), or in WSL.
function xbVibeReady
   local tPath
   if there is a stack "VibeEngineXt3d" and "VibeEngineXt3d" is among the lines of the stacksInUse then return true
   put the effective filename of me into tPath
   set the itemDel to "/"
   put kEngineFile into item -1 of tPath
   set the itemDel to comma
   if there is not a file tPath then put xbFindAbove("testbench/" & kEngineFile) into tPath
   if tPath is empty then put xbFindAbove("xt3D_Raylib_Livecode_Bridge/testbench/" & kEngineFile) into tPath
   if tPath is empty then put "//wsl$/Ubuntu/home/igame3d/projects/xt3D_Raylib_Livecode_Bridge/testbench/" & kEngineFile into tPath
   if there is not a file tPath then
      put "Games: can't find the engine's xt3d edition (testbench/" & kEngineFile & ")" & return & \
            "above" && the effective filename of me & return & \
            "Make it with: python3 tools/make_vibe_xt3d.py" into field "info"
      return false
   end if
   start using stack tPath
   return true
end xbVibeReady

-- the game's script becomes this card's script; the engine sends it Game.OnStart and
-- Game.OnUpdate as on a Play.<game> card in Vibecode3D
-- game notes (LIB_GAMES/tools/GameNotes): ` or F2 in a game opens a note box; notes go to
-- LIB_LLMIN/LIB_GAMES/GAME_NOTES.txt. Loaded once, as a front script.
command xbGameNotes
   local tFile, tErr
   if there is a stack "GameNotes" and "GameNotes" is in the frontScripts then exit xbGameNotes
   put sGamesFolder into tFile
   if tFile is empty then put xbFindAbove(kGamesRel) into tFile
   set the itemDel to "/"
   put item 1 to -2 of tFile & "/tools/GameNotes.livecodescript" into tFile    -- LIB_GAMES/tools
   set the itemDel to comma
   if there is not a file tFile then return "no file" && tFile
   try
      start using stack tFile
      insert script of stack "GameNotes" into front
   catch tErr
      return "notes failed:" && tErr
   end try
   return "notes on"
end xbGameNotes

-- LIB_EDITOR's example cards (E01_Blocks .. E13_WalkTheMap): each one is a game card script
-- too, played by xbPlayFile; they find LIB_BIT and LIB_MOCAP above this bench by themselves
command xbListExamples
   local tOld, tFiles, tFile, tList
   xbStopGame
   put xbFindAbove(kExamplesRel) into sExamplesFolder
   if sExamplesFolder is empty then
      put "Editor: no" && kExamplesRel && "folder found above" && the effective filename of me into field "info"
      exit xbListExamples
   end if
   put the defaultFolder into tOld
   set the defaultFolder to sExamplesFolder
   put the files into tFiles
   set the defaultFolder to tOld
   repeat for each line tFile in tFiles
      if char 1 of tFile is "E" and tFile ends with ".livecodescript" then
         put char 1 to -16 of tFile & return after tList
      end if
   end repeat
   delete the last char of tList
   sort lines of tList
   put "examples" into sListMode
   put sExamplesFolder into field "folder"
   put tList into field "fileList"
   put "LIB_EDITOR example cards from" && sExamplesFolder & return & \
         "Click one to play it in the 3D view (E13_WalkTheMap: walk a map with Amazing Couple's hero). Escape pauses (RESUME or EXIT), Stop game ends it." into field "info"
end xbListExamples

command xbPlayExample pName
   if sExamplesFolder is empty then put xbFindAbove(kExamplesRel) into sExamplesFolder
   xbPlayFile sExamplesFolder & "/" & pName & ".livecodescript", pName
end xbPlayExample

command xbPlayGame pName
   local tFile, tBase
   if sGamesFolder is empty then put xbFindAbove(kGamesRel) into sGamesFolder
   put sGamesFolder & "/Vibecode3D_Play_" & pName & ".livecodescript" into tFile
   if there is not a file tFile and xbConfigLoad() then
      -- saved in the Game Player with "Save game as...": the script of the game it is made from
      put Config.BaseGame(pName) into tBase
      if tBase is not empty then put sGamesFolder & "/Vibecode3D_Play_" & tBase & ".livecodescript" into tFile
   end if
   xbPlayFile tFile, pName
   return the result
end xbPlayGame

-- a saved game's shapes (its look.txt: "shapes<tab>kind:Rock.Small|shape<tab>gen:Containers/crate"), over the game's own. Its glow
-- effects and marker looks are LiveCode graphics' own: the Game Player shows them, raylib does not
command xbSavedShapes pName
   local tFile, tLine, tWho, tShape, tText
   if not xbConfigLoad() then exit xbSavedShapes
   if Config.BaseGame(pName) is empty then exit xbSavedShapes
   put Config.GamesFolder() & "/" & pName into tFile
   if there is not a file (tFile & "/look.txt") then exit xbSavedShapes
   put textDecode(URL ("binfile:" & tFile & "/look.txt"), "UTF-8") into tText
   replace numToChar(13) with empty in tText
   repeat for each line tLine in tText
      set the itemDelimiter to tab
      if item 1 of tLine is not "shapes" then next repeat
      put item 2 of tLine into tWho
      put item 3 of tLine into tShape
      set the itemDelimiter to "|"
      put item 1 of tWho into tWho
      set the itemDelimiter to ":"
      if item 1 of tShape is "script" then
         put char 8 to -1 of tShape into tShape
         if tShape contains "/" or tShape contains "\" or tShape contains ".." then next repeat
         put Shape.ReadScript(tFile & "/Data/Scripts/Wireframe/" & Shape.FolderName(char 6 to -1 of tWho) & "/" & tShape) into tShape
         if tShape contains return then Entity.SetShape tWho, tShape
         next repeat
      end if
      if item 1 of tShape is among the words of "gen box prism pyramid sphere" then Entity.SetShape tWho, tShape
   end repeat
end xbSavedShapes

-- any game card script file (a LIB_HOWTO step, a game in the making) played like a game;
-- pName is what the info field and the game notes call it. Writes nothing into LIB_GAMES.
command xbPlayFile pFile, pName
   local tScript, tErr, tHeader, tLine
   -- "this card" (the engine's game card) is the default stack's: here, even when another
   -- stack (the HOWTO stack) is the one calling
   set the defaultStack to the short name of me
   xbStopGame
   if there is not a file pFile then
      put "Games: no file" && pFile into field "info"
      return "no file" && pFile
   end if
   if not xbVibeReady() then return "no engine"
   if sRunning is not true then xbStartView
   xbUnloadModel
   put textDecode(URL ("binfile:" & pFile), "UTF-8") into tScript
   replace numToChar(13) with empty in tScript
   set the script of this card to tScript
   if the result is not empty then
      put the result into tErr
      put "Games:" && pName && "does not compile:" & return & tErr into field "info"
      set the script of this card to empty
      return "does not compile:" && tErr
   end if
   put pName into sGameName
   put pFile into sGameFile
   -- any new game is not one picked from the list (xbListPlay says so after this)
   put false into sListBack
   -- as the Game Player does: a game finds its own folder (and the ones above it) from the stack's uScriptFile
   set the uScriptFile of me to pFile
   set the uGame of me to pName
   xbGameNotes
   -- the engine contract: Engine.Info("edition") and Engine.Has() answer from these
   global gV3DEdition, gV3DHas
   put "xRay" into gV3DEdition
   put empty into gV3DHas
   -- the neon glow: on everywhere unless the game turns it off; a reveal (LIB_LOADING_SCREEN) wipes it in
   put empty into sNeonOn
   put kNeonStrength into sNeonStrength
   put 1 into sNeonProgress
   xbAudioStart pName, pFile
   put empty into sOverFile
   set the defaultStack to the short name of me
   -- before Game.OnStart: a game may build a menu screen there (the GAMES list does)
   xbScreensLoad
   xbApplyHiding                 -- xr-01: the Screen page's Hiding, before init.globals copies it in
   try
      Shape.Begin                   -- no shape of the game before is left
      Vibe.Begin the rect of image "view"
      dispatch "Game.OnStart" to this card
      xbSavedShapes pName
      Vibe.Go
   catch tErr
      xbGameError tErr, "starting"
      return "error while starting"
   end try
   try
      Audio.StartMusic
   catch tErr
   end try
   -- the header comment (title, controls) into the info field
   repeat for each line tLine in line 1 to 14 of tScript
      if tLine begins with "##" and tLine is not "##" and char 3 to 5 of tLine is not "###" then
         put char 4 to -1 of tLine & return after tHeader
      end if
   end repeat
   put "Playing" && pName & " (Escape pauses: RESUME or EXIT; Stop game ends it)" & return & return & tHeader into field "info"
   put true into sGameOn
   put 0 into sGameFrames
   put the milliseconds into sGameFPSTick
   put 0 into sGameFPS
   put 0 into sGameStepMS
   put 0 into sGameSceneMS
   put 0 into sGameDrawMS
   put empty into sGameStats
   if sFrameMsg is not empty then cancel sFrameMsg
   put empty into sFrameMsg
   xbLoadingStart tScript, pName
   xbScreensLoad
   xbOverlayUp
   -- s1-02: a game with its own title card opens on it (picked, not restarted)
   put sTitleSkip is not true and xbOwnTitle() into sTitleDue
   put false into sTitleSkip
   xbMenuBuild
   xbApplyVolumes
   xbApplyGlow
   -- the keyboard off the button that started this (Game list, Games...): Space or Return would press it again
   -- (owner 15 Dec: Space in a game picked from the list played the list again). The console line keeps it.
   if not xbConsoleTyping() then focus on nothing
   xbGameTick
   return empty
end xbPlayFile

-- sound and music (29 Nov 2026): LIB_AUDIO as in the Game Player's launcher (GL.Audio): the hidden
-- AUDIO stack opens once, learns the games folder, and this game's sounds start filling its players;
-- the engine's Sound.Play / Audio.StartMusic go there (Audio.Hosted). No LIB_AUDIO or bNoAudio: silence.
command xbAudioStart pName, pFile
   global bNoAudio, gV3DHas
   local tLib, tFolder, tErr
   if bNoAudio is true then exit xbAudioStart
   put xbFindAbove("LIB_AUDIO/livecode/lib_audio.livecodescript") into tLib
   if tLib is empty then exit xbAudioStart
   put pFile into tFolder
   set the itemDel to "/"
   delete item -1 of tFolder
   set the itemDel to comma
   try
      if not ("lib_audio" is among the lines of the stacksInUse) then start using stack tLib
      if not Audio.IsOpen() then
         Audio.Open
         Audio.Refresh tFolder
      end if
      Audio.Select pName, pFile
      put "sound,music" into gV3DHas
   catch tErr
   end try
   set the defaultStack to the short name of me
end xbAudioStart

-- the loading screen (LIB_LOADING_SCREEN, 22 Nov 2026): the first level behind it, and every
-- Loading.Go of the game; no library found: everything as before
command xbLoadingStart pScript, pName
   local tLib, tPrefix, tErr
   put false into sLoadOn
   put xbFindAbove("LIB_LOADING_SCREEN/livecode/lib_loading.livecodescript") into tLib
   if tLib is empty then exit xbLoadingStart
   get matchText(pScript, "(?m)^\s*on\s+([A-Za-z0-9_]+)\.StartLevel\b", tPrefix)
   try
      start using stack tLib
      Loading.Host the long id of this card, tPrefix, the rect of image "view", pName
      Loading.Begin 1, "start", false
      put true into sLoadOn
   catch tErr
      put false into sLoadOn
   end try
end xbLoadingStart

function xbLoadingBusy
   if sLoadOn is true then return Loading.Busy()
   return false
end xbLoadingBusy

-- the game ended (pEvent end) or was stopped (quit): one line in the play record, the screen down
command xbLoadingEnd pEvent
   local tErr
   if sLoadOn is not true then exit xbLoadingEnd
   try
      Loading.Record pEvent
      Loading.Stop
   catch tErr
   end try
end xbLoadingEnd

command xbGameTick
   local tErr, tFrame, tNow, tT0, tT1, tT2, tOld
   put empty into sGameMsg
   if sGameOn is not true then exit xbGameTick
   -- the engine sends Game.OnUpdate to "this card": make it ours for this tick, and give the
   -- default stack back after (in an IDE other stacks are open beside this one)
   put the defaultStack into tOld
   set the defaultStack to the short name of me
   xbGameTickBody
   if there is a stack tOld then set the defaultStack to tOld
end xbGameTick

command xbGameTickBody
   local tErr, tFrame, tNow, tT0, tT1, tT2, tWasLoading
   -- paused: nothing stepped or drawn (the last picture stays under the pause screen); the screen goes
   -- with the pause however the pause ended (bPaused is a global)
   if xbPaused() then
      xbPauseDraw            -- s1-16: the painted pause screen again when it changed (a pick, a page, the mouse)
      send "xbGameTick" to me in 100 milliseconds
      put the result into sGameMsg
      exit xbGameTickBody
   end if
   xbScreensDown
   try
      if not Vibe.Playing() then
         xbGameEnded
         exit xbGameTickBody
      end if
      put the milliseconds into tT0
      -- while the console line has the keyboard the game waits (games read the keysDown themselves);
      -- it is still drawn, so what a console line changes shows at once
      -- the loading screen: stepped every frame; while it is up the game waits (still drawn)
      if sLoadOn is true then
         put Loading.Busy() into tWasLoading
         Loading.Tick
         if tWasLoading and not Loading.Busy() then Vibe.Go      -- a fresh clock: no catch-up burst of game steps
      end if
      if not xbConsoleTyping() and not xbLoadingBusy() then Vibe.Step
      if not Vibe.Playing() then
         xbGameEnded
         exit xbGameTickBody
      end if
      put the milliseconds into tT1
      put Vibe.Frame() into tFrame
      put the milliseconds into tT2
      xbDrawGame tFrame
      -- s1-02: the game's own title card over its first picture, once the loading screen is gone
      if sTitleDue is true and not xbLoadingBusy() then
         put false into sTitleDue
         xbTitleUp "start"
      end if
      add tT1 - tT0 to sGameStepMS
      add tT2 - tT1 to sGameSceneMS
      add the milliseconds - tT2 to sGameDrawMS
   catch tErr
      xbGameError tErr, "playing"
      exit xbGameTickBody
   end try
   add 1 to sGameFrames
   put the milliseconds into tNow
   if tNow - sGameFPSTick >= 1000 then
      put round(sGameFrames * 1000 / (tNow - sGameFPSTick)) into sGameFPS
      if there is a graphic "xbMenuDots" then set the foregroundColor of graphic "xbMenuDots" to xbContrast(tFrame["background"])
      -- one line a second: what xbGameStats() answers and the view's bottom line shows
      put "mode" && xbCullMode() && "fps" && sGameFPS && \
            "step" && round(sGameStepMS / sGameFrames, 1) && \
            "scene" && round(sGameSceneMS / sGameFrames, 1) && \
            "draw" && round(sGameDrawMS / sGameFrames, 1) && \
            "objects" && the number of lines of tFrame["objects"] && \
            "solids" && sGameFillCount into sGameStats
      put 0 into sGameStepMS
      put 0 into sGameSceneMS
      put 0 into sGameDrawMS
      put 0 into sGameFrames
      put tNow into sGameFPSTick
   end if
   send "xbGameTick" to me in kGameMS milliseconds
   put the result into sGameMsg
end xbGameTickBody

-------------------------------------------------------------------- the pause screen (LIB_SCREENS)

function xbPaused
   global bPaused
   return bPaused is true
end xbPaused

command xbScreensLoad
   local tLib, tErr
   if sScreensOn is true and "LIB_SCREENS" is among the lines of the stacksInUse then exit xbScreensLoad
   put false into sScreensOn
   put xbFindAbove("LIB_SCREENS/default/lib_screens.livecodescript") into tLib
   if tLib is empty then exit xbScreensLoad
   try
      start using stack tLib
      put true into sScreensOn
   catch tErr
      put false into sScreensOn
   end try
end xbScreensLoad

command xbTogglePause
   global bPaused
   local tErr
   if sGameOn is not true then exit xbTogglePause
   -- s1-02: on the title card going on is PLAY (the ... menu's Resume)
   if sTitle is not empty and bPaused is true then
      xbTitlePlay
      exit xbTogglePause
   end if
   if bPaused is true then
      put false into bPaused
      xbScreensDown
      try
         Audio.ResumeMusic
      catch tErr
      end try
      dispatch "Game.OnResume" to this card
      Vibe.Go                       -- a fresh clock: no catch-up burst after the pause
   else
      put true into bPaused
      try
         Audio.PauseMusic
      catch tErr
      end try
      dispatch "Game.OnPause" to this card
      xbScreensLoad
      if sScreensOn is true then
         try
            Screens.Host the long id of this card, the long id of me, "xbScreenPick", the rect of image "view"
            -- s1-16: the pause screen's menu file, painted by raylib over the last picture; none (or an older lib_screens, or
            -- a menu already up: the GAMES list): the one built as before
            if not xbPauseFromFile() then Screens.ShowPause "RESUME,EXIT"
         catch tErr
            put "PAUSED (Escape goes on)" into field "info"
         end try
         if there is a graphic "xbMenuDots" then
            set the layer of graphic "xbMenuDots" to top
         end if
      else
         put "PAUSED (Escape goes on, Stop game ends it)" into field "info"
      end if
   end if
end xbTogglePause

command xbScreensDown
   local tErr
   if sScreensOn is not true then exit xbScreensDown
   put empty into sTitle
   try
      if sPauseFile is true then
         put false into sPauseFile
         put empty into sPauseScene
         if Screens.MenuShown() then Screens.ClearMenu the long id of this card
         Screens.MenuPainted false
      end if
      if Screens.PauseShown() then Screens.HidePause
   catch tErr
   end try
end xbScreensDown

on xbScreenPick pItem
   global bPaused
   switch pItem
      case "RESUME"
         if bPaused is true then xbTogglePause
         break
      case "EXIT"
         put false into bPaused
         xbScreensDown
         xbStopGame
         put sGameName && "stopped." & return & "Pick it again to restart." into field "info"
         xbListBackSoon
         break
   end switch
end xbScreenPick

-------------------------------------------------------------------- the pause screen from a menu file (LIB_SCREENS s1-16, 15 Dec 2026)
-- As in the Game Player: Screens.MenuFile("pause", the game) (the player's own Documents/Data/GUI/Menus first, then LIB_SCREENS/Data),
-- but painted with raylib as the GAMES list is (Screens.MenuPainted): while paused nothing is stepped, and the last picture is drawn
-- again with the menu over it only when the menu changed (keys, the mouse, a page).

-- true: the pause screen from the file is up (painted)
function xbPauseFromFile
   local tFile, tMenu, tErr
   try
      if Screens.MenuShown() then return false
      put Screens.MenuFile("pause", sGameName) into tFile
      if tFile is empty then return false
      put Screens.LoadMenu(tFile) into tMenu
      if tMenu["error"] is not empty then return false
      Screens.MenuPainted true
      Screens.MenuOwnMouse false
      Screens.MenuHost the long id of me, "xbPauseDo", "xbPauseHas"
      Screens.ClearMenu the long id of this card
      -- the veil is black, as our games' background (owner 15 Dec: the card's own colour made the view all white)
      Screens.BuildMenu tMenu, the long id of this card, the rect of image "view", "0,0,0"
   catch tErr
      return false
   end try
   put true into sPauseFile
   put empty into sPauseScene
   xbPauseDraw
   return true
end xbPauseFromFile

-- the last picture again with the menu over it, when the menu changed since it was last painted
command xbPauseDraw
   local tScene, tFrame, tErr
   if sPauseFile is not true or sGameOn is not true then exit xbPauseDraw
   try
      if not Screens.MenuShown() then exit xbPauseDraw
      put Screens.MenuScene() into tScene
      if tScene is sPauseScene then exit xbPauseDraw
      put tScene into sPauseScene
      put Vibe.Frame() into tFrame
      xbDrawGame tFrame
   catch tErr
   end try
end xbPauseDraw

-- a key on the painted pause screen: true when the menu took it
function xbPauseKey pKey
   local tTook, tErr
   if sPauseFile is not true then return false
   -- the AI note box (GameNotes) is open: its keys, Return saves it (owner, 16 Dec 2026)
   try
      if the focusedObject is not empty and word 1 of the focusedObject is "field" and the short name of the focusedObject is "GameNote" then return false
      if there is a field "GameNote" and the visible of field "GameNote" then return false
   catch tErr
   end try
   try
      if not Screens.MenuShown() then return false
      put Screens.MenuKey(pKey) into tTook
   catch tErr
      return false
   end try
   if tTook then xbPauseDraw
   return tTook is true
end xbPauseKey

command xbPauseClick pX, pY
   local tLine, tErr
   try
      put Screens.MenuMouseLine(Screens.MenuControlAt(pX, pY)) into tLine
      if tLine > 0 then Screens.PickMenu tLine, pX      -- s1-17: a click on "<" steps a setting down
   catch tErr
   end try
end xbPauseClick

command xbPauseHover pX, pY
   local tErr
   try
      Screens.MenuHover Screens.MenuControlAt(pX, pY)
   catch tErr
   end try
   xbPauseDraw
end xbPauseHover

-- a pick on it: the ready-made actions the bench has (as its ... menu); the rest it says it can't do
on xbPauseDo pLine, pId, pDo, pName
   global bPaused
   switch pDo
      case "continue"
         if bPaused is true then xbTogglePause
         break
      case "exit"
         xbScreenPick "EXIT"
         break
      case "restart"
         xbMenuPick "Restart"
         break
      case "main"
         -- s1-02: the title card; none found: the pause screen again, and why
         xbTitleUp "main"
         if the result is not empty then
            put the result into field "info"
            get xbPauseFromFile()
         end if
         break
      case "play"
         if sTitle is not empty then xbTitlePlay
         break
      default
         if pDo is empty then put pId into pDo
         put "The bench has no answer to" && quote & pDo & quote & return & "(Escape goes on)" into field "info"
         xbPauseDraw
   end switch
end xbPauseDo

-------------------------------------------------------------------- the title card (LIB_SCREENS s1-02, 21 Dec 2026)
-- As in the Game Player: MAIN on the pause screen stops the game (it stays paused) and shows Screens.MenuFile("title", the game)
-- over the last picture, painted; PLAY starts the game over. A game with its own <Game>_title.txt opens on it when picked: PLAY
-- lets it begin. Its title "*" is the game's name. the result: empty, or why there is no title card

command xbTitleUp pFrom
   global bPaused
   local tMenu, tErr
   if sGameOn is not true then return "No game plays"
   xbScreensLoad
   if sScreensOn is not true then return "No title card here (no LIB_SCREENS)"
   if bPaused is not true then
      put true into bPaused
      try
         Audio.PauseMusic
      catch tErr
      end try
      dispatch "Game.OnPause" to this card
   end if
   xbScreensDown
   put xbTitleMenu() into tMenu
   if tMenu is not an array then return "No title card for this game"
   try
      if Screens.MenuShown() then return "No title card over this game's own menu"
      Screens.Host the long id of this card, the long id of me, "xbScreenPick", the rect of image "view"
      Screens.MenuPainted true
      Screens.MenuOwnMouse false
      Screens.MenuHost the long id of me, "xbPauseDo", "xbPauseHas"
      Screens.ClearMenu the long id of this card
      Screens.BuildMenu tMenu, the long id of this card, the rect of image "view", "0,0,0"
   catch tErr
      return "No title card:" && line 1 of tErr
   end try
   put true into sPauseFile
   put empty into sPauseScene
   put pFrom into sTitle
   if there is a graphic "xbMenuDots" then set the layer of graphic "xbMenuDots" to top
   xbPauseDraw
   return empty
end xbTitleUp

-- PLAY: after MAIN the game starts over (as Restart); at the start the game begins
command xbTitlePlay
   global bPaused
   local tFrom
   put sTitle into tFrom
   put empty into sTitle
   if tFrom is "start" then
      xbScreensDown
      if bPaused is true then xbTogglePause
      exit xbTitlePlay
   end if
   put true into sTitleSkip
   xbMenuPick "Restart"
end xbTitlePlay

function xbTitleShown
   return sTitle is not empty
end xbTitleShown

-- the title card's menu file, read, its "*" the game's name; empty: none
function xbTitleMenu
   local tFile, tMenu, tTitle, tErr
   try
      put Screens.MenuFile("title", sGameName) into tFile
      if tFile is empty then return empty
      put Screens.LoadMenu(tFile) into tMenu
   catch tErr
      return empty
   end try
   if tMenu["error"] is not empty then return empty
   put tMenu["title"] into tTitle
   if word 1 of tTitle is "*" then
      put xbTitleWords(sGameName) into word 1 of tTitle
      put tTitle into tMenu["title"]
   end if
   return tMenu
end xbTitleMenu

-- the game has a title card of its own (<Game>_title.txt, not every game's)
function xbOwnTitle
   local tFile, tErr
   if sScreensOn is not true or sGameName is empty then return false
   try
      put Screens.MenuFile("title", sGameName) into tFile
   catch tErr
      return false
   end try
   return tFile ends with ("/" & sGameName & "_title.txt")
end xbOwnTitle

-- "DeadDays" -> "Dead Days", "ConeProbe3D" -> "Cone Probe 3D" (as the Game Player and the GAMES list)
function xbTitleWords pKey
   local tOut, tC, tPrev, i
   replace "_" with space in pKey
   put 32 into tPrev
   repeat with i = 1 to the number of chars of pKey
      put charToNum(char i of pKey) into tC
      if (tC >= 65 and tC <= 90 and tPrev >= 97 and tPrev <= 122) or (tC >= 48 and tC <= 57 and (tPrev < 48 or tPrev > 57) and tPrev is not 32) then put space after tOut
      put char i of pKey after tOut
      put tC into tPrev
   end repeat
   return tOut
end xbTitleWords

function xbPauseHas pNeed
   -- xr-01 (owner, 16 Dec: "a house looks like a house and not a transparent box"): the Screen page's Hiding line is live here
   if pNeed is "hiding" then return xbHasHiding()
   return false
end xbPauseHas

-------------------------------------------------------------------- Hiding on the Screen page (tube xr-01, 17 Dec 2026)
-- As in the Game Player: the Screen page's "Hiding" line (LIB_SCREENS "set: hiding") is the engine's default cull mode
-- (Cull.Default / Cull.SetDefault: Off, Back Faces, Whole Objects, Hidden Lines), kept by LIB_CONFIG (section "screens",
-- key "hiding") and put back before the next game starts (xbApplyHiding). Here every mode but Off draws the same:
-- closed solids filled in the background colour (xbGameFill), so lines behind them are hidden by the depth buffer.

-- true when the engine has the hiding switches
function xbHasHiding
   local tErr
   try
      get Cull.ModeNames()
      return true
   catch tErr
      return false
   end try
end xbHasHiding

-- LIB_SCREENS asks for a setting's words (pStep 0) or steps it (-1 / 1); "hiding" is ours, the rest pass on
on Screens.Setting pKey, pStep
   local tErr, tMode
   -- a game's own setting (DeepDive's MOST AIR, the owner's note 21 Dec): "set: game:<name>" in its menu file; the game answers
   -- function Game.OnSetting pName, pStep (pStep -1 / 1: a step first; 0: only asked) with the words to show
   if pKey begins with "game:" then
      try
         dispatch function "Game.OnSetting" to this card with char 6 to -1 of pKey, pStep
         if it is "handled" and the result is not empty then return the result
      catch tErr
      end try
      return "-"
   end if
   if pKey is not "hiding" then pass Screens.Setting
   try
      put Cull.Default() into tMode
      if pStep is not 0 then
         put max(0, min(3, tMode + pStep)) into tMode
         Cull.SetDefault tMode
         get xbConfigLoad()
         if "LIB_CONFIG" is among the lines of the stacksInUse then Config.Set "screens", "hiding", tMode
      end if
      return Cull.ModeName(tMode)
   catch tErr
      pass Screens.Setting
   end try
end Screens.Setting

-- LIB_CONFIG beside (true: in use)
function xbConfigLoad
   local tLib, tErr
   if "LIB_CONFIG" is among the lines of the stacksInUse then return true
   try
      put xbFindAbove("LIB_CONFIG/livecode/lib_config.livecodescript") into tLib
      if tLib is empty then return false
      start using stack tLib
   catch tErr
      return false
   end try
   return "LIB_CONFIG" is among the lines of the stacksInUse
end xbConfigLoad

-- the hiding the player chose on the Screen page, as the engine's default BEFORE the game starts (Vibe.Begin's init.globals
-- runs Cull.Reset, which copies it in); the game's own Game.OnStart may still choose its own (Cull.SetMode)
command xbApplyHiding
   local tErr, tMode
   if not xbConfigLoad() then exit xbApplyHiding
   try
      put Config.Get("screens", "hiding") into tMode
      if tMode is an integer and xbHasHiding() then Cull.SetDefault tMode
   catch tErr
   end try
end xbApplyHiding

-------------------------------------------------------------------- the GAMES list in xRay (LIB_SCREENS tube s1-12, 15 Dec 2026)
-- The Game Player's GAMES list (LIB_SCREENS/games), played here as a game: its card script finds edition "xRay" and asks
-- lib_screens to keep its menu hidden; each frame xbPaintMenu draws Screens.MenuScene() with raylib into the view's picture.
-- A pick sends xbListPlay; the game plays here; when it ends, stops with an error or is left by EXIT, the list comes back.

command xbListStart
   put xbFindAbove(kGamesListRel) into sListFile
   if sListFile is empty then
      put "Game list: no" && kGamesListRel && "found above" && the effective filename of me into field "info"
      exit xbListStart
   end if
   put false into sListBack
   xbPlayFile sListFile, "GameList"
end xbListStart

-- from the list's pick (a moment later: the list's own script is replaced by the game's)
command xbListPlay pKey
   local tWhy
   xbPlayGame pKey
   put the result into tWhy
   put true into sListBack
   if tWhy is not empty then
      xbListBackSoon
      put "Game list:" && pKey && "did not start:" && tWhy into field "info"
   end if
end xbListPlay

command xbListBackSoon
   if sListBack is not true or sListFile is empty then exit xbListBackSoon
   put false into sListBack
   send "xbListBack" to me in 100 milliseconds
end xbListBackSoon

command xbListBack
   local tSaid
   put field "info" into tSaid
   xbPlayFile sListFile, "GameList"
   -- what the game's end said stays readable under the list's own words
   put return & return & tSaid after field "info"
end xbListBack

-- the bench as a player for a game that asks (the GAMES list)
command Player.Message pText, pMS
   put pText into field "info"
end Player.Message

function Player.ConsoleTyping
   return xbConsoleTyping()
end Player.ConsoleTyping

-- the menu screen, painted inside the render pass (BeginTextureMode on sBig, before the shrink); card points to texture pixels:
-- (x - pL) * pK. Draws nothing when no menu is up or the game draws its own (Screens.MenuIsPainted false)
local sPaintErr                -- tg-03: the last error of a painted menu (xbPaintError)

command xbPaintMenu pL, pT, pK
   local tScene, tErr
   put false into sMenuPaintedNow
   if sScreensOn is not true then exit xbPaintMenu
   -- s1-31: the game's overlay, under a menu that is up
   if sOver is true and not xbLoadingBusy() then
      try
         if not xbPaused() then Screens.OverlayStep
         -- (not sMenuPaintedNow: the game keeps its own glow under an overlay)
         xbPaintScene Screens.OverlayScene(), pL, pT, pK
      catch tErr
      end try
   end if
   try
      if not Screens.MenuIsPainted() or not Screens.MenuShown() then exit xbPaintMenu
      put Screens.MenuScene() into tScene
   catch tErr
      exit xbPaintMenu
   end try
   put true into sMenuPaintedNow
   -- tg-03: an error here must not skip the frame's EndTextureMode; the last one is kept (xbPaintError())
   try
      xbPaintScene tScene, pL, pT, pK
   catch tErr
      put tErr into sPaintErr
   end try
end xbPaintMenu

function xbPaintError
   return sPaintErr
end xbPaintError

command xbPaintScene pScene, pL, pT, pK
   local tLine, tKind, tR, tCol, tGlowDone
   set the itemDel to tab
   repeat for each line tLine in pScene
      put item 1 of tLine into tKind
      -- the soft glow (xbMenuGlowPrep), over the veil and under the words
      if tKind is "text" and tGlowDone is not true then
         put true into tGlowDone
         if pScene is sMGlowScene then xbMenuGlowDraw pK
         set the itemDel to tab
      end if
      switch tKind
         case "rect"
            put item 2 of tLine into tR
            put item 3 of tLine into tCol
            set the itemDel to comma
            xt3d_DrawRectangle round((item 1 of tR - pL) * pK), round((item 2 of tR - pT) * pK), \
                  round((item 3 of tR - item 1 of tR) * pK), round((item 4 of tR - item 2 of tR) * pK), \
                  item 1 of tCol, item 2 of tCol, item 3 of tCol, item 4 of tCol
            break
         case "lines"
            xbPaintLines tLine, pL, pT, pK
            break
         case "text"
            xbPaintText tLine, pL, pT, pK
            break
         case "picture"
            xbPaintPicture tLine, pL, pT, pK
            break
      end switch
      set the itemDel to tab
   end repeat
   set the itemDel to comma
end xbPaintScene

-------------------------------------------------------------------- the game's overlay (LIB_SCREENS s1-31, 21 Dec 2026)
-- As in the Game Player: <Game>_overlay.txt over the game while it plays, painted with raylib (xbPaintMenu), under the pause menu. A
-- click on one of its lines is not the game's; "console line" items run here, as if typed in the console.

command xbOverlayUp
   local tErr, tWhy
   put false into sOver
   if sScreensOn is not true then exit xbOverlayUp
   try
      if sOverFile is empty then put Screens.OverlayFile(sGameName) into sOverFile
      if sOverFile is empty then exit xbOverlayUp
      Screens.OverlayOpen sOverFile, the long id of this card, the rect of image "view", the long id of me, "xbOverlayDo", "xbPauseHas", empty, true
      put the result into tWhy
      put (tWhy is empty) into sOver
   catch tErr
      put line 1 of tErr into tWhy
   end try
   if tWhy is not empty then put "The overlay" && sOverFile & ":" && tWhy into field "info"
end xbOverlayUp

command xbOverlayDown
   local tErr
   if sOver is not true then exit xbOverlayDown
   put false into sOver
   try
      Screens.OverlayClose
   catch tErr
   end try
end xbOverlayDown

function xbOverlayClick pX, pY
   local tErr
   if sOver is not true or sGameOn is not true or xbLoadingBusy() or xbPaused() then return false
   try
      return Screens.OverlayClick(pX, pY)
   catch tErr
      return false
   end try
end xbOverlayClick

command xbOverlayHover pX, pY
   local tErr
   if xbPaused() or xbLoadingBusy() then exit xbOverlayHover
   try
      Screens.OverlayMouse pX, pY
   catch tErr
   end try
end xbOverlayHover

-- a pick, a moment later: out of the overlay's own handler (Restart and Stop take it away)
on xbOverlayDo pLine, pId, pDo, pName
   send "xbOverlayPick pLine, pId, pDo, pName" to me in 0 milliseconds
end xbOverlayDo

on xbOverlayPick pLine, pId, pDo, pName
   local tRuns, tErr
   if sGameOn is not true then exit xbOverlayPick
   if pDo is not "console line" then
      xbPauseDo pLine, pId, pDo, pName
      exit xbOverlayPick
   end if
   put Screens.OverlayRuns(pLine, pId) into tRuns
   if tRuns is empty or there is not a field "conIn" then exit xbOverlayPick
   try
      Con.Say the long id of field "conIn", "> " & tRuns
      Con.Say the long id of field "conIn", Con.Do(the long id of field "conIn", tRuns)
   catch tErr
      put "No console:" && line 1 of tErr into field "log"
   end try
end xbOverlayPick

-- the console's: any menu file over the game that plays; empty: the game's own again
command xbOverlayTry pFile
   if sGameOn is not true then return "no game plays"
   if pFile is not empty and there is not a file pFile then return "no file" && pFile
   xbOverlayDown
   put pFile into sOverFile
   xbOverlayUp
   if sOver is not true then return "no overlay"
   return "overlay:" && sOverFile
end xbOverlayTry

-- "lines<tab>width<tab>r,g,b,a<tab>shadow<tab>glow<tab>points": the shadow a step down and right, the glow as two wider
-- see-through strokes under the lines (raylib has no blur here; the neon pass softens it all after)
command xbPaintLines pLine, pL, pT, pK
   local tW, tCol, tShadow, tGlow, tPts, tN
   set the itemDel to tab
   put item 2 of pLine * kMenuLineK into tW
   put item 3 of pLine into tCol
   put item 4 of pLine into tShadow
   put item 5 of pLine into tGlow
   put item 6 of pLine into tPts
   set the itemDel to comma
   if tShadow is not empty then
      put word 2 of tShadow into tN
      xbStrokes tPts, pL - tN * 0.7, pT - tN * 0.7, pK, tW * pK, word 1 of tShadow & ",170"
   end if
   if tGlow is not empty then
      put (word 2 of tGlow) * kMenuLitGlow into tN
      xbStrokes tPts, pL, pT, pK, (tW + tN) * pK, word 1 of tGlow & ",60"
      xbStrokes tPts, pL, pT, pK, (tW + tN / 2) * pK, word 1 of tGlow & ",110"
   end if
   xbStrokes tPts, pL, pT, pK, tW * pK, tCol
end xbPaintLines

-- one pass over the points ("x,y x,y - x,y": "-" lifts the pen), thick pThick, colour "r,g,b,a"
command xbStrokes pPts, pL, pT, pK, pThick, pCol
   local tPrev, tPt, tR, tG, tB, tA
   put item 1 of pCol into tR
   put item 2 of pCol into tG
   put item 3 of pCol into tB
   put item 4 of pCol into tA
   repeat for each word tPt in pPts
      if tPt is "-" then
         put empty into tPrev
         next repeat
      end if
      if tPrev is not empty then
         xt3d_DrawLineEx (item 1 of tPrev - pL) * pK, (item 2 of tPrev - pT) * pK, \
               (item 1 of tPt - pL) * pK, (item 2 of tPt - pT) * pK, pThick, tR, tG, tB, tA
      end if
      put tPt into tPrev
   end repeat
end xbStrokes

-- "text<tab>l,t,r,b<tab>r,g,b,a<tab>shadow<tab>glow<tab>size<tab>align<tab>words": raylib's own letters (a menu of a font)
command xbPaintText pLine, pL, pT, pK
   local tR, tCol, tShadow, tSize, tAlign, tWords, tX, tY, tW, tN, tSc, tGlow, tFont, tSp
   set the itemDel to tab
   put item 2 of pLine into tR
   put item 3 of pLine into tCol
   put item 4 of pLine into tShadow
   put item 5 of pLine into tGlow
   put item 6 of pLine into tSize
   put item 7 of pLine into tAlign
   put item 8 to -1 of pLine into tWords
   set the itemDel to comma
   if tSize is not a number then put 16 into tSize
   put round(tSize * pK) into tSize
   if xbMenuGlowStyle() is "hardglowglitchpixel" then
      xbPaintTextHard tWords, tR, tCol, tShadow, tGlow, tSize, tAlign, pL, pT, pK
      exit xbPaintText
   end if
   -- tg-03 (owner, 22 Dec 2026: "intense and ugly"): a real bold font, smoothed, instead of raylib's 8-pixel one blown up;
   -- the glow is not drawn here: xbMenuGlowPrep blurs it in its own picture, xbPaintScene lays that under the words
   put xbMenuFont() into tFont
   put tSize * kMenuFontSpacing into tSp
   if tFont > 0 then
      put item 1 of xt3d_MeasureTextEx(tFont, tWords, tSize, tSp) into tW
   else
      put xt3d_MeasureText(tWords, tSize) into tW
   end if
   put (item 1 of tR - pL) * pK into tX
   if tAlign is "center" then put tX + ((item 3 of tR - item 1 of tR) * pK - tW) / 2 into tX
   if tAlign is "right" then put (item 3 of tR - pL) * pK - tW into tX
   put (item 2 of tR - pT) * pK + ((item 4 of tR - item 2 of tR) * pK - tSize) / 2 into tY
   if tShadow is not empty then
      put word 2 of tShadow * pK * 0.7 into tN
      put word 1 of tShadow into tSc
      xbMenuWords tFont, tWords, tX + tN, tY + tN, tSize, tSp, item 1 of tSc, item 2 of tSc, item 3 of tSc, 170
   end if
   -- no blurred glow (no shader, a picture not made yet): a thin rim in the glow colour keeps black words readable
   if tGlow is not empty and sMGlowScene is empty then
      put word 1 of tGlow into tSc
      put max(1, tSize / 24) into tN
      xbMenuWords tFont, tWords, tX - tN, tY, tSize, tSp, item 1 of tSc, item 2 of tSc, item 3 of tSc, 200
      xbMenuWords tFont, tWords, tX + tN, tY, tSize, tSp, item 1 of tSc, item 2 of tSc, item 3 of tSc, 200
      xbMenuWords tFont, tWords, tX, tY - tN, tSize, tSp, item 1 of tSc, item 2 of tSc, item 3 of tSc, 200
      xbMenuWords tFont, tWords, tX, tY + tN, tSize, tSp, item 1 of tSc, item 2 of tSc, item 3 of tSc, 200
   end if
   -- the neon pass after this adds the letters' own light again (x 1 + strength): a grey line came out white. Taken back here,
   -- so the words show in the menu file's colour
   if xbNeonActive() then
      put 1 + sNeonStrength into tN
      put round(item 1 of tCol / tN) & comma & round(item 2 of tCol / tN) & comma & round(item 3 of tCol / tN) & comma & item 4 of tCol into tCol
   end if
   xbMenuWords tFont, tWords, tX, tY, tSize, tSp, item 1 of tCol, item 2 of tCol, item 3 of tCol, item 4 of tCol
end xbPaintText

-------------------------------------------------------------------- the menu's soft glow (tg-03, 22 Dec 2026)
-- The keepsake look: black words drawn by their glow. Here the glow words are drawn (in the menu font, a little fattened) into a
-- picture of half the view's size, blurred across and down with the neon's blur.fs, and laid over the veil, under the words,
-- added (black adds nothing). Made again only when the menu's scene changes. No shader: xbPaintText's thin rim instead.
-- gMenuGlowStyle "hardglowglitchpixel": the first try kept as an example (docs/looks/hardglowglitchpixel): raylib's 8-pixel
-- font blown up and 24 hard copies of the words as the glow.


-- the neon pass runs on this frame (as xbShrink decides)
function xbNeonActive
   global gNeonOff
   return sNeonReady is true and gNeonOff is not true and sNeonOn is not false and sNeonUserOn is not false and sNeonStrength is a number
end xbNeonActive

function xbMenuGlowStyle
   global gMenuGlowStyle
   return gMenuGlowStyle
end xbMenuGlowStyle

-- the menu font: the menu files ask for Ebrima (bold), then Segoe UI, then Arial; 0 = raylib's own
function xbMenuFont
   local tFile, tF, tTex
   if sMenuFontTried is true then return sMenuFont
   put true into sMenuFontTried
   put 0 into sMenuFont
   repeat for each item tFile in "C:/Windows/Fonts/ebrimabd.ttf,C:/Windows/Fonts/segoeuib.ttf,C:/Windows/Fonts/arialbd.ttf"
      if there is not a file tFile then next repeat
      put xt3d_LoadFontEx(tFile, kMenuFontSize, "") into tF
      if tF is a number and tF > 0 then
         put xt3d_FontGetTexture(tF) into tTex
         xt3d_GenTextureMipmaps tTex
         xt3d_SetTextureFilter tTex, 2          -- trilinear: smooth edges at every size
         put tF into sMenuFont
         exit repeat
      end if
   end repeat
   return sMenuFont
end xbMenuFont

command xbMenuWords pFont, pWords, pX, pY, pSize, pSp, pR, pG, pB, pA
   if pFont > 0 then
      xt3d_DrawTextEx pFont, pWords, pX, pY, pSize, pSp, pR, pG, pB, pA
   else
      xt3d_DrawText pWords, round(pX), round(pY), round(pSize), pR, pG, pB, pA
   end if
end xbMenuWords

-- before the frame: the glow picture for the menu that is up (or nothing)
command xbMenuGlowPrep
   local tScene, tErr, tW, tH, tSig
   if xbMenuGlowStyle() is "hardglowglitchpixel" or sNeonReady is not true or sScreensOn is not true then
      put empty into sMGlowScene
      exit xbMenuGlowPrep
   end if
   try
      put empty into tScene
      if Screens.MenuIsPainted() and Screens.MenuShown() then put Screens.MenuScene() into tScene
   catch tErr
      put empty into tScene
   end try
   if tScene is empty then
      put empty into sMGlowScene
      exit xbMenuGlowPrep
   end if
   if tScene is sMGlowScene then exit xbMenuGlowPrep
   put round(sViewW / kMenuGlowDiv) into tW
   put round(sViewH / kMenuGlowDiv) into tH
   if sMGlowA is empty or sMGlowW is not tW or sMGlowH is not tH then
      xbMenuGlowFree
      put xt3d_LoadRenderTexture(tW, tH) into sMGlowA
      put xt3d_RenderTextureGetTexture(sMGlowA) into sMGlowATex
      put xt3d_LoadRenderTexture(tW, tH) into sMGlowB
      put xt3d_RenderTextureGetTexture(sMGlowB) into sMGlowBTex
      xt3d_SetTextureFilter sMGlowATex, 1
      xt3d_SetTextureFilter sMGlowBTex, 1
      put tW into sMGlowW
      put tH into sMGlowH
   end if
   -- 1. the glow words, sharp
   xt3d_BeginTextureMode sMGlowB
   xt3d_ClearBackground 0, 0, 0, 255
   put xbMenuGlowWords(tScene, tW / sViewW) into tSig
   xt3d_EndTextureMode
   -- 2. across, then down (sigma in the glow picture's pixels)
   xt3d_BeginTextureMode sMGlowA
   xt3d_ClearBackground 0, 0, 0, 255
   xt3d_BeginShaderMode sNeonBlur
   xt3d_SetShaderValueFloats sNeonBlur, sNeonLocs["texel"], 2, 1 / tW, 1 / tH, 0, 0
   xt3d_SetShaderValueFloats sNeonBlur, sNeonLocs["dir"], 2, 1, 0, 0, 0
   xt3d_SetShaderValueFloats sNeonBlur, sNeonLocs["sigma"], 1, tSig, 0, 0, 0
   xt3d_DrawTexturePro sMGlowBTex, 0,0,tW,-tH, 0,0,tW,tH, 0,0, 0, 255,255,255,255
   xt3d_EndShaderMode
   xt3d_EndTextureMode
   xt3d_BeginTextureMode sMGlowB
   xt3d_ClearBackground 0, 0, 0, 255
   xt3d_BeginShaderMode sNeonBlur
   xt3d_SetShaderValueFloats sNeonBlur, sNeonLocs["dir"], 2, 0, 1, 0, 0
   xt3d_DrawTexturePro sMGlowATex, 0,0,tW,-tH, 0,0,tW,tH, 0,0, 0, 255,255,255,255
   xt3d_EndShaderMode
   xt3d_EndTextureMode
   put tScene into sMGlowScene
end xbMenuGlowPrep

-- draws the glow words of the scene's text lines at pK (glow picture pixels a card pixel); answers the blur sigma (the biggest glow's)
function xbMenuGlowWords pScene, pK
   local tLine, tR, tGlow, tSize, tAlign, tWords, tFont, tSp, tW, tX, tY, tC, tN, tBig, tL, tT
   put xbMenuFont() into tFont
   put the left of image "view" into tL
   put the top of image "view" into tT
   put 0 into tBig
   repeat for each line tLine in pScene
      set the itemDel to tab
      if item 1 of tLine is not "text" then next repeat
      put item 2 of tLine into tR
      put item 5 of tLine into tGlow
      put item 6 of tLine into tSize
      put item 7 of tLine into tAlign
      put item 8 to -1 of tLine into tWords
      set the itemDel to comma
      if tGlow is empty or tWords is empty then next repeat
      if tSize is not a number then put 16 into tSize
      put tSize * pK into tSize
      put tSize * kMenuFontSpacing into tSp
      if tFont > 0 then
         put item 1 of xt3d_MeasureTextEx(tFont, tWords, tSize, tSp) into tW
      else
         put xt3d_MeasureText(tWords, round(tSize)) into tW
      end if
      put (item 1 of tR - tL) * pK into tX
      if tAlign is "center" then put tX + ((item 3 of tR - item 1 of tR) * pK - tW) / 2 into tX
      if tAlign is "right" then put (item 3 of tR - tL) * pK - tW into tX
      put (item 2 of tR - tT) * pK + ((item 4 of tR - item 2 of tR) * pK - tSize) / 2 into tY
      put word 1 of tGlow into tC
      put max(0.5, tSize * kMenuGlowFat) into tN
      xbMenuWords tFont, tWords, tX - tN, tY, tSize, tSp, item 1 of tC, item 2 of tC, item 3 of tC, 255
      xbMenuWords tFont, tWords, tX + tN, tY, tSize, tSp, item 1 of tC, item 2 of tC, item 3 of tC, 255
      xbMenuWords tFont, tWords, tX, tY - tN, tSize, tSp, item 1 of tC, item 2 of tC, item 3 of tC, 255
      xbMenuWords tFont, tWords, tX, tY + tN, tSize, tSp, item 1 of tC, item 2 of tC, item 3 of tC, 255
      xbMenuWords tFont, tWords, tX, tY, tSize, tSp, item 1 of tC, item 2 of tC, item 3 of tC, 255
      put max(tBig, word 2 of tGlow) into tBig
   end repeat
   set the itemDel to comma
   return max(1, tBig * kMenuGlowSigma * pK)
end xbMenuGlowWords

-- inside the frame's texture mode: the blurred glow over the whole view, added
command xbMenuGlowDraw pK
   local i
   if sMGlowBTex is empty then exit xbMenuGlowDraw
   xt3d_BeginBlendMode 1
   repeat with i = 1 to kMenuGlowGain
      xt3d_DrawTexturePro sMGlowBTex, 0,0,sMGlowW,-sMGlowH, 0,0,sViewW * pK,sViewH * pK, 0,0, 0, 255,255,255,255
   end repeat
   xt3d_EndBlendMode
end xbMenuGlowDraw

command xbMenuGlowFree
   if sMGlowA is not empty then xt3d_UnloadRenderTexture sMGlowA
   if sMGlowB is not empty then xt3d_UnloadRenderTexture sMGlowB
   put empty into sMGlowA
   put empty into sMGlowB
   put empty into sMGlowATex
   put empty into sMGlowBTex
   put empty into sMGlowScene
   if sMenuFont is a number and sMenuFont > 0 then xt3d_UnloadFont sMenuFont
   put 0 into sMenuFont
   put false into sMenuFontTried
end xbMenuGlowFree

-- the first try (22 Dec 2026), kept on the owner's word as an example: gMenuGlowStyle "hardglowglitchpixel"
command xbPaintTextHard pWords, pR, pCol, pShadow, pGlow, pSize, pAlign, pL, pT, pK
   local tW, tX, tY, tN, tSc, tRing, tRad, tDir, tGX, tGY, tA
   put xt3d_MeasureText(pWords, pSize) into tW
   put (item 1 of pR - pL) * pK into tX
   if pAlign is "center" then put tX + ((item 3 of pR - item 1 of pR) * pK - tW) / 2 into tX
   if pAlign is "right" then put (item 3 of pR - pL) * pK - tW into tX
   put (item 2 of pR - pT) * pK + ((item 4 of pR - item 2 of pR) * pK - pSize) / 2 into tY
   if pShadow is not empty then
      put word 2 of pShadow * pK * 0.7 into tN
      put word 1 of pShadow into tSc
      xt3d_DrawText pWords, round(tX + tN), round(tY + tN), pSize, item 1 of tSc, item 2 of tSc, item 3 of tSc, 170
   end if
   if pGlow is not empty then
      put min(word 2 of pGlow * pK * 0.4, pSize * 0.2) into tN
      put word 1 of pGlow into tSc
      repeat with tRing = 3 down to 1
         put tN * tRing / 3 into tRad
         put 14 + (3 - tRing) * 12 into tA
         repeat with tDir = 0 to 7
            put round(tX + tRad * cos(tDir * pi / 4)) into tGX
            put round(tY + tRad * sin(tDir * pi / 4)) into tGY
            xt3d_DrawText pWords, tGX, tGY, pSize, item 1 of tSc, item 2 of tSc, item 3 of tSc, tA
         end repeat
      end repeat
   end if
   xt3d_DrawText pWords, round(tX), round(tY), pSize, item 1 of pCol, item 2 of pCol, item 3 of pCol, item 4 of pCol
end xbPaintTextHard

-- "picture<tab>l,t,r,b<tab>file<tab>a<tab>shadow<tab>glow<tab>playing": a still's texture, or the lit line's GIF a frame at a time
command xbPaintPicture pLine, pL, pT, pK
   local tR, tFile, tA, tShadow, tGlow, tPlaying, tTex, tInfo, tX, tY, tW, tH, tN, tC, i
   set the itemDel to tab
   put item 2 of pLine into tR
   put item 3 of pLine into tFile
   put item 4 of pLine into tA
   put item 5 of pLine into tShadow
   put item 6 of pLine into tGlow
   put item 7 of pLine into tPlaying
   set the itemDel to comma
   if tPlaying is true and tFile ends with ".gif" then
      put xbMenuGifTex(xbSafeGif(tFile)) into tTex
      -- a GIF raylib can't read: its still (beside it, .png) stays
      if tTex is not a number or tTex <= 0 then
         put xbMenuStillTex(char 1 to -5 of tFile & ".png") into tTex
      end if
   else
      put xbMenuStillTex(tFile) into tTex
   end if
   if tTex is not a number or tTex <= 0 then exit xbPaintPicture
   put xt3d_TextureInfo(tTex) into tInfo
   if item 2 of tInfo < 1 or item 3 of tInfo < 1 then exit xbPaintPicture
   put (item 1 of tR - pL) * pK into tX
   put (item 2 of tR - pT) * pK into tY
   put (item 3 of tR - item 1 of tR) * pK into tW
   put (item 4 of tR - item 2 of tR) * pK into tH
   if tShadow is not empty then
      put word 2 of tShadow * pK * 0.7 into tN
      put word 1 of tShadow into tC
      xt3d_DrawRectangle round(tX + tN), round(tY + tN), round(tW), round(tH), item 1 of tC, item 2 of tC, item 3 of tC, 170
   end if
   if tGlow is not empty then
      -- a frame round it, fading outwards
      put word 2 of tGlow * pK into tN
      put word 1 of tGlow into tC
      repeat with i = 1 to 3
         xt3d_DrawRectangleLinesEx tX - tN * i / 3, tY - tN * i / 3, tW + 2 * tN * i / 3, tH + 2 * tN * i / 3, max(1, tN / 3), \
               item 1 of tC, item 2 of tC, item 3 of tC, 150 - i * 40
      end repeat
   end if
   xt3d_DrawTexturePro tTex, 0, 0, item 2 of tInfo, item 3 of tInfo, tX, tY, tW, tH, 0, 0, 0, 255, 255, 255, tA
end xbPaintPicture

-- the copy of a GIF that raylib may read: <folder>_xray/<name>.gif beside the GIF's folder (LIB_GIF small_gifs.py --xray:
-- every picture whole). raylib's GIF reader closes the whole program on some optimized GIFs (ISSUES 0061), so any other
-- GIF is never given to it: empty, and the line keeps its still
function xbSafeGif pFile
   local tCopy
   set the itemDel to "/"
   put item 1 to -3 of pFile & "/" & item -2 of pFile & "_xray/" & item -1 of pFile into tCopy
   set the itemDel to comma
   if there is a file tCopy then return tCopy
   return empty
end xbSafeGif

-- a still's texture, loaded once (until the game stops); 0: it could not be read
function xbMenuStillTex pFile
   if sMenuTex[pFile] is empty then
      put xt3d_LoadTexture(pFile) into sMenuTex[pFile]
      if sMenuTex[pFile] is not a number then put 0 into sMenuTex[pFile]
   end if
   return sMenuTex[pFile]
end xbMenuStillTex

-- the playing GIF: one at a time (a new one frees the old), its texture stepped on as each picture's own time passes
-- (["delays"]: ms a picture, read from the file, as the XT list's image plays them)
function xbMenuGifTex pFile
   local tAnim, tNow, tWait
   if pFile is empty then return 0
   if sMenuGif["file"] is not pFile then
      xbMenuGifFree
      put pFile into sMenuGif["file"]
      put xt3d_LoadImageAnim(pFile) into tAnim
      if item 1 of tAnim is not a number or item 1 of tAnim <= 0 then
         put 0 into sMenuGif["tex"]
         return 0
      end if
      put item 1 of tAnim into sMenuGif["image"]
      put max(1, item 2 of tAnim) into sMenuGif["frames"]
      put xt3d_LoadTextureFromImage(sMenuGif["image"]) into sMenuGif["tex"]
      put xbGifDelays(pFile) into sMenuGif["delays"]
      put 0 into sMenuGif["frame"]
      put the milliseconds into sMenuGif["at"]
   end if
   if sMenuGif["tex"] is not a number or sMenuGif["tex"] <= 0 then return 0
   if sMenuGif["frames"] < 2 then return sMenuGif["tex"]
   put the milliseconds into tNow
   -- as many pictures on as their times have passed (a slow frame of the bench skips, never slows the GIF)
   repeat 400 times
      put line sMenuGif["frame"] + 1 of sMenuGif["delays"] into tWait
      if tWait is not a number or tWait < 20 then put kGifFrameMS into tWait
      if tNow - sMenuGif["at"] < tWait then exit repeat
      add tWait to sMenuGif["at"]
      put (sMenuGif["frame"] + 1) mod sMenuGif["frames"] into sMenuGif["frame"]
      put true into sMenuGif["moved"]
   end repeat
   if tNow - sMenuGif["at"] > 1000 then put tNow into sMenuGif["at"]
   if sMenuGif["moved"] is true then
      put false into sMenuGif["moved"]
      xt3d_UpdateTextureFromImage sMenuGif["tex"], sMenuGif["image"], sMenuGif["frame"]
   end if
   return sMenuGif["tex"]
end xbMenuGifTex

-- each picture's time in ms, a line each: <name>.txt beside the whole-picture copy (LIB_GIF small_gifs.py --xray writes it).
-- None: every picture kGifFrameMS. (Reading the GIF's own bytes with byteOffset here closed the whole bench, 15 Dec 2026)
function xbGifDelays pFile
   local tTimes
   put char 1 to -5 of pFile & ".txt" into tTimes
   if there is not a file tTimes then return empty
   return url ("file:" & tTimes)
end xbGifDelays

command xbMenuGifFree
   if sMenuGif["tex"] is a number and sMenuGif["tex"] > 0 then xt3d_UnloadTexture sMenuGif["tex"]
   if sMenuGif["image"] is a number and sMenuGif["image"] > 0 then xt3d_UnloadImage sMenuGif["image"]
   put empty into sMenuGif
end xbMenuGifFree

-- every texture of the menu goes (the game stops, the bench closes)
command xbMenuTexFree
   local tFile
   xbMenuGifFree
   repeat for each key tFile in sMenuTex
      if sMenuTex[tFile] is a number and sMenuTex[tFile] > 0 then xt3d_UnloadTexture sMenuTex[tFile]
   end repeat
   put empty into sMenuTex
end xbMenuTexFree

-------------------------------------------------------------------- the ... menu over the view (29 Nov 2026)
-- As the Game Player's (the owner's rule): the "..." is a see-through graphic in a colour that stands out from
-- the game (xbMenuDots, uPopupMenu = its menu); the real menu is a hidden button in the theme's look with black
-- words (xbMenu; white words in OXT-Beyond: xbMenuInk). Pause / Resume, Restart, Options (volumes only: window size and full screen would change the
-- whole bench), Stop game. Made when a game starts, gone when it stops.

command xbMenuBuild
   local tR
   put the rect of image "view" into tR
   lock messages
   if there is not a button "xbMenu" then
      reset the templateButton
      set the foregroundColor of the templateButton to xbMenuInk()
      create button "xbMenu"
      set the style of button "xbMenu" to "menu"
      set the menuMode of button "xbMenu" to "popup"
      set the visible of button "xbMenu" to false
      set the traversalOn of button "xbMenu" to false
      set the script of button "xbMenu" to "on menuPick pItem" & return & "  xbMenuPick pItem" & return & "end menuPick"
      reset the templateButton
   end if
   if there is not a graphic "xbMenuDots" then
      reset the templateGraphic
      set the foregroundColor of the templateGraphic to "255,255,255"
      create graphic "xbMenuDots"
      set the style of graphic "xbMenuDots" to "rectangle"
      set the opaque of graphic "xbMenuDots" to false
      set the filled of graphic "xbMenuDots" to false
      set the lineSize of graphic "xbMenuDots" to 0
      set the showName of graphic "xbMenuDots" to true
      set the label of graphic "xbMenuDots" to "..."
      set the textSize of graphic "xbMenuDots" to 16
      set the textStyle of graphic "xbMenuDots" to "bold"
      set the traversalOn of graphic "xbMenuDots" to false
      set the uPopupMenu of graphic "xbMenuDots" to "xbMenu"
      reset the templateGraphic
   end if
   set the rect of graphic "xbMenuDots" to item 3 of tR - 44, item 2 of tR + 2, item 3 of tR - 4, item 2 of tR + 24
   set the layer of graphic "xbMenuDots" to top
   unlock messages
   xbMenuText
end xbMenuBuild

command xbMenuText
   local tText
   if there is not a button "xbMenu" then exit xbMenuText
   if xbPaused() then
      put "Resume" into tText
   else
      put "Pause" into tText
   end if
   put return & "Restart" after tText
   if sScreensOn is true then put return & Screens.OptionsMenu(the long id of me, "audio") after tText
   put return & "-" & return & "Stop game" after tText
   set the text of button "xbMenu" to tText
end xbMenuText

command xbMenuRemove
   lock messages
   if there is a graphic "xbMenuDots" then delete graphic "xbMenuDots"
   if there is a button "xbMenu" then delete button "xbMenu"
   unlock messages
end xbMenuRemove

-- the ... label under the point (a visible control with uPopupMenu), else empty
function xbMenuLabelAt pPoint
   local i, tC
   if sGameOn is not true then return empty
   repeat with i = the number of controls of this card down to 1
      put the long id of control i of this card into tC
      if the uPopupMenu of tC is empty or not the visible of tC then next repeat
      if pPoint is within the rect of tC then return tC
   end repeat
   return empty
end xbMenuLabelAt

-- a popup menu's text: white in OXT-Beyond, black in LiveCode (owner, 12 Dec 2026; its background is not ours).
-- Asked just before every popup command, so a built app gets the colour of the engine it runs in.
function xbMenuInk
   local tErr
   try
      if the version contains "Beyond" then return "255,255,255"
   catch tErr
      -- the Python window has no "the version"
   end try
   return "0,0,0"
end xbMenuInk

command xbMenuOpen pLabel
   local tMenu
   put the uPopupMenu of pLabel into tMenu
   if tMenu is "xbMenu" then xbMenuText
   if there is not a button tMenu then exit xbMenuOpen
   set the foregroundColor of button tMenu to xbMenuInk()
   popup button tMenu at the left of pLabel, the bottom of pLabel
end xbMenuOpen

on xbMenuPick pItem
   global bPaused
   local tBack
   set the itemDelimiter to "|"
   switch item 1 of pItem
      case "Pause"
      case "Resume"
         xbTogglePause
         break
      case "Restart"
         put false into bPaused
         xbScreensDown
         -- a game picked from the GAMES list still goes back to it after a restart
         put sListBack into tBack
         if sGameFile is not empty then xbPlayFile sGameFile, sGameName
         put tBack is true into sListBack
         break
      case "Options"
         if sScreensOn is true then Screens.OptionPick the long id of me, pItem
         break
      case "Stop game"
         put false into bPaused
         xbStopGame
         put sGameName && "stopped." & return & "Pick it again to restart." into field "info"
         xbListBackSoon
         break
   end switch
   xbMenuText
end xbMenuPick

-- white on a dark game, black on a light one (raylib examples)
function xbContrast pBack
   if pBack is "white" then return "0,0,0"
   if the number of items of pBack is not 3 then return "255,255,255"
   if item 1 of pBack is not a number or item 2 of pBack is not a number or item 3 of pBack is not a number then return "255,255,255"
   if 0.299 * item 1 of pBack + 0.587 * item 2 of pBack + 0.114 * item 3 of pBack > 140 then return "0,0,0"
   return "255,255,255"
end xbContrast

-- the saved music / effects volume (LIB_CONFIG beside, LIB_SCREENS) when a game starts
command xbApplyVolumes
   local tLib, tErr
   if sScreensOn is not true then exit xbApplyVolumes
   try
      if not ("LIB_CONFIG" is among the lines of the stacksInUse) then
         put xbFindAbove("LIB_CONFIG/livecode/lib_config.livecodescript") into tLib
         if tLib is empty then exit xbApplyVolumes
         start using stack tLib
      end if
      Screens.ApplySaved the long id of me, "audio"
   catch tErr
   end try
end xbApplyVolumes

-- ... > Options > Music / Effects volume (LIB_SCREENS): LIB_AUDIO when it holds the sounds, else the engine's
on Screens.Volumes pMusic, pEffects
   local tErr
   try
      if Audio.Hosted() then
         Audio.SetMaster pMusic, pEffects
      else
         Audio.SetVolumes pMusic, pEffects
      end if
   catch tErr
   end try
end Screens.Volumes

-- the game stopped itself (Escape, Game.Exit, game.loop.stop): keep its last frame
command xbGameEnded
   xbLoadingEnd "end"
   put sGameName && "ended." & return & "Pick it again to restart, or Folder... for models." into field "info"
   xbStopGame
   xbListBackSoon
end xbGameEnded

command xbGameError pErr, pWhen
   local tText
   put pErr into tText
   try
      put DevServer.ErrorText(pErr) into tText
      DevServer.LogError pErr, "game" && sGameName && pWhen
   catch pErr
   end try
   put "Game" && sGameName && "stopped by an error while" && pWhen & ":" & return & tText into field "info"
   xbStopGame
   xbListBackSoon
end xbGameError

-- end the game (if any): stop its timer, tell the engine, free its models, clear the card
command xbStopGame
   local tName, tErr
   set the defaultStack to the short name of me
   if sGameMsg is not empty then cancel sGameMsg
   put empty into sGameMsg
   xbScreensDown
   try
      if sScreensOn is true then Screens.HideGlow
   catch tErr
   end try
   if sNeonTry is not empty then cancel sNeonTry
   put empty into sNeonTry
   xbMenuRemove
   try
      Audio.StopMusic
   catch tErr
   end try
   if sGameOn is true then
      xbLoadingEnd "quit"
      put false into sGameOn
      try
         if Vibe.Playing() then Game.Exit
      catch tErr
      end try
   end if
   put false into sGameOn
   xbOverlayDown
   repeat for each key tName in sGameModels
      if sGameModels[tName] > 0 then xt3d_UnloadModel sGameModels[tName]
   end repeat
   put empty into sGameModels
   put empty into sGameSig
   repeat for each key tName in sGameFills
      if sGameFills[tName] > 0 then xt3d_UnloadModel sGameFills[tName]
   end repeat
   put empty into sGameFills
   put empty into sGameFillSig
   xbMenuTexFree
   try
      if sScreensOn is true and Screens.MenuShown() then Screens.ClearMenu the long id of this card
      -- the library is shared (the Menu Screen Maker in the same session): its next menu shows as usual
      if sScreensOn is true then Screens.MenuPainted false
   catch tErr
   end try
   if the script of this card is not empty then set the script of this card to empty
end xbStopGame

-- an engine mesh as one xt3d model of lines, made again when the mesh changes
function xbGameModel pMesh
   local tM, tSig, tSegs, i, tA, tB
   put Vibe.Mesh(pMesh) into tM
   if tM["count"] is empty or tM["edgeCount"] is empty then return 0
   put tM["count"] & "," & tM["edgeCount"] & "," & tM["radius"] & "," & tM["vx"][1] & "," & tM["vy"][1] & "," & tM["vz"][1] into tSig
   if sGameSig[pMesh] is tSig then return sGameModels[pMesh]
   if sGameModels[pMesh] > 0 then xt3d_UnloadModel sGameModels[pMesh]
   repeat with i = 1 to tM["edgeCount"]
      put tM["ea"][i] into tA
      put tM["eb"][i] into tB
      put tM["vx"][tA] & "," & tM["vy"][tA] & "," & tM["vz"][tA] & "," & \
            tM["vx"][tB] & "," & tM["vy"][tB] & "," & tM["vz"][tB] & return after tSegs
   end repeat
   put xbLinesModel(tSegs) into sGameModels[pMesh]
   put tSig into sGameSig[pMesh]
   return sGameModels[pMesh]
end xbGameModel

-- the engine's hiding switch (0 when the engine has none)
function xbCullMode
   global gCullMode
   if gCullMode is a number then return gCullMode
   return 0
end xbCullMode

-- the last second's timing: "mode m fps f step s scene c draw d objects n solids k" (ms a frame)
function xbGameStats
   return sGameStats
end xbGameStats

-- an engine mesh's closed faces as one filled xt3d model (0 when it has none), made again
-- when the mesh changes. Faces joined by shared edges make a part; a part is filled only when
-- it is closed (every edge has a face on both sides), so open sheets (a floor grid, a single
-- plane) hide nothing, as in the pure xTalk engine.
-- Faces are cut into fans of triangles from their first corner (fine for convex faces).
function xbGameFill pMesh
   local tM, tSig, tUse, tEdgeFaces, tFaceText, tFaceN, tFace, tN, f, k, tA, tB, tKey
   local tSeen, tQueue, tPart, tOpen, g, tNext, tVerts, tMesh, tCount
   put Vibe.Mesh(pMesh) into tM
   if tM["count"] is empty or tM["faces"] is empty then return 0
   put tM["count"] & "," & tM["edgeCount"] & "," & tM["radius"] & "," & tM["vx"][1] & "," & tM["vy"][1] & "," & tM["vz"][1] into tSig
   if sGameFillSig[pMesh] is tSig then return sGameFills[pMesh]
   if sGameFills[pMesh] > 0 then xt3d_UnloadModel sGameFills[pMesh]
   put 0 into sGameFills[pMesh]
   put tSig into sGameFillSig[pMesh]
   if tM["edgesFromFaces"] is false then return 0
   -- every face of 3 or more corners; how many faces run along each edge, and which
   put 0 into f
   repeat for each line tFace in tM["faces"]
      put the number of words of tFace into tN
      if tN < 3 then next repeat
      add 1 to f
      put tFace into tFaceText[f]
      put tN into tFaceN[f]
      repeat with k = 1 to tN
         put word k of tFace into tA
         put word (k mod tN) + 1 of tFace into tB
         put min(tA, tB) & "_" & max(tA, tB) into tKey
         add 1 to tUse[tKey]
         put f & comma after tEdgeFaces[tKey]
      end repeat
   end repeat
   -- parts: faces reached from each other across shared edges
   put 0 into tCount
   repeat with g = 1 to f
      if tSeen[g] is true then next repeat
      put true into tSeen[g]
      put g into tQueue
      put empty into tPart
      put false into tOpen
      repeat until tQueue is empty
         put item 1 of tQueue into tNext
         delete item 1 of tQueue
         put tNext & comma after tPart
         put tFaceText[tNext] into tFace
         put tFaceN[tNext] into tN
         repeat with k = 1 to tN
            put word k of tFace into tA
            put word (k mod tN) + 1 of tFace into tB
            put min(tA, tB) & "_" & max(tA, tB) into tKey
            if tUse[tKey] < 2 then put true into tOpen
            repeat for each item tA in tEdgeFaces[tKey]
               if tSeen[tA] is not true then
                  put true into tSeen[tA]
                  put tA & comma after tQueue
               end if
            end repeat
         end repeat
      end repeat
      if tOpen then next repeat
      -- a closed part: its faces as fans of triangles from their first corner
      repeat for each item tNext in tPart
         put tFaceText[tNext] into tFace
         put word 1 of tFace into tA
         repeat with k = 2 to tFaceN[tNext] - 1
            put word k of tFace into tB
            put tM["vx"][tA] & "," & tM["vy"][tA] & "," & tM["vz"][tA] & return & \
                  tM["vx"][tB] & "," & tM["vy"][tB] & "," & tM["vz"][tB] & return after tVerts
            put word k + 1 of tFace into tB
            put tM["vx"][tB] & "," & tM["vy"][tB] & "," & tM["vz"][tB] & return after tVerts
         end repeat
         add 1 to tCount
      end repeat
   end repeat
   if tCount is 0 then return 0
   delete the last char of tVerts
   put xt3d_MeshFromText(tVerts, "", "") into tMesh
   if tMesh is not a number or tMesh <= 0 then return 0
   put xt3d_LoadModelFromMesh(tMesh) into sGameFills[pMesh]
   return sGameFills[pMesh]
end xbGameFill

-- one frame from Vibe.Frame(): objects come in the engine's camera space (+X right,
-- +Y down, +Z ahead), so the raylib camera sits at 0,0,0, looks along +Z with up -Y,
-- and its field of view matches the engine's projection (focal length / scale)
command xbDrawGame @pFrame
   local tProj, tFov, tLine, tModel, tXf, tCol, tS, tName, tPts, tPt, tPrev, tL, tT, tK
   local tHide, tFill, tBack, tF
   xbMenuGlowPrep         -- the menu's soft glow, in its own pictures (no texture mode may be open then)
   put Vibe.Projection() into tProj
   put 2 * atan((the height of image "view" / 2) * (item 2 of tProj) / (item 1 of tProj)) * 180 / pi into tFov
   xt3d_CameraSet sCamera, 0,0,0, 0,0,1, 0,-1,0, tFov, 0
   put kGameScale into tS
   put pFrame["background"] into tCol
   put tCol into tBack
   -- hiding on (gCullMode 1 2 3): closed solids are filled in the background colour first
   put xbCullMode() >= 1 into tHide
   put 0 into sGameFillCount
   xt3d_BeginTextureMode sBig
   xt3d_ClearBackground item 1 of tCol, item 2 of tCol, item 3 of tCol, 255
   xt3d_BeginMode3D sCamera
   xt3d_SetBackfaceCulling false
   repeat for each line tLine in pFrame["objects"]
      set the itemDel to tab
      put item 1 of tLine into tName
      put xbGameModel(tName) into tModel
      if tModel is not a number or tModel <= 0 then next repeat
      put item 3 of tLine into tCol
      put item 4 of tLine into tXf
      set the itemDel to comma
      if tHide then
         put xbGameFill(tName) into tFill
         if tFill is a number and tFill > 0 then
            -- the fill is pushed a little away from the eye (scaled about the camera, so it
            -- covers the same pixels) and lines lying on its faces stay in front of it
            put tS * 1.003 into tF
            xt3d_ModelSetTransform tFill, \
                  item 1 of tXf * tF, item 4 of tXf * tF, item 7 of tXf * tF, 0, \
                  item 2 of tXf * tF, item 5 of tXf * tF, item 8 of tXf * tF, 0, \
                  item 3 of tXf * tF, item 6 of tXf * tF, item 9 of tXf * tF, 0, \
                  item 10 of tXf * tF, item 11 of tXf * tF, item 12 of tXf * tF, 1
            xt3d_DrawModel tFill, 0,0,0, 1, item 1 of tBack, item 2 of tBack, item 3 of tBack, 255
            add 1 to sGameFillCount
         end if
      end if
      -- raylib matrices list columns: m0..m3 is column 1
      xt3d_ModelSetTransform tModel, \
            item 1 of tXf * tS, item 4 of tXf * tS, item 7 of tXf * tS, 0, \
            item 2 of tXf * tS, item 5 of tXf * tS, item 8 of tXf * tS, 0, \
            item 3 of tXf * tS, item 6 of tXf * tS, item 9 of tXf * tS, 0, \
            item 10 of tXf * tS, item 11 of tXf * tS, item 12 of tXf * tS, 1
      xt3d_DrawModelWiresEx tModel, 0,0,0, 0,1,0, 0, 1,1,1, item 1 of tCol, item 2 of tCol, item 3 of tCol, item 4 of tCol
   end repeat
   set the itemDel to comma
   xt3d_SetBackfaceCulling true
   xt3d_EndMode3D
   -- particles, weapon and HUD: 2D points in card coordinates, a blank line lifts the pen
   put the left of image "view" into tL
   put the top of image "view" into tT
   put kSample into tK
   repeat for each key tName in pFrame["lines2d"]
      put pFrame["colors2d"][tName] into tCol
      put empty into tPrev
      repeat for each line tPt in pFrame["lines2d"][tName]
         if the number of items of tPt < 2 then
            put empty into tPrev
            next repeat
         end if
         if tPrev is not empty then
            xt3d_DrawLineEx (item 1 of tPrev - tL) * tK, (item 2 of tPrev - tT) * tK, \
                  (item 1 of tPt - tL) * tK, (item 2 of tPt - tT) * tK, tK, \
                  item 1 of tCol, item 2 of tCol, item 3 of tCol, 255
         end if
         put tPt into tPrev
      end repeat
   end repeat
   -- a menu screen the game made (the GAMES list): painted here, over the game, in the same picture
   xbPaintMenu tL, tT, tK
   if sViewOnly is not true then xt3d_DrawText sGameFPS & " fps   hiding" && xbCullMode() & "   " & sGameStats, 10 * kSample, (sViewH - 28) * kSample, 16 * kSample, 120,120,120,255
   xt3d_EndTextureMode
   get xbShrink(tBack)
   set the imageData of image "view" to xt3d_RenderTextureImageData(sTarget)
end xbDrawGame

-------------------------------------------------------------------- the neon glow (tube f1-06)
-- One extra pass where the frame is shrunk (sBig -> sTarget): the lines blurred and added back, turned on
-- along a wipe while a level is revealed (LIB_LOADING_SCREEN calls Neon.Reveal), on for good after.
-- Shaders: LIB_SHADERS/shaders neon_bright.fs, blur.fs, neon_reveal.fs. Not found, or gNeonOff: the old picture.

-- the frame shrunk into sTarget; pBack "r,g,b" the game's background. Returns neon or plain.
-- (The Python engine's own xbDrawGame calls this too.)
function xbShrink pBack
   local tW, tH, tK, tSig
   put kSample into tK
   if sNeonReady is not true or gNeonOff is true or sNeonOn is false or sNeonUserOn is false then
      xt3d_BeginTextureMode sTarget
      xt3d_DrawTexturePro sBigTexture, 0,0,sViewW * kSample,-(sViewH * kSample), 0,0,sViewW,sViewH, 0,0, 0, 255,255,255,255
      xt3d_EndTextureMode
      return "plain"
   end if
   put sViewW into tW
   put sViewH into tH
   set the itemDel to comma
   if the number of items of pBack < 3 then put "0,0,0" into pBack
   -- 1. the lit part (background taken away), at the view's size
   xt3d_BeginTextureMode sGlowA
   xt3d_BeginShaderMode sNeonBright
   xt3d_SetShaderValueFloats sNeonBright, sNeonLocs["background"], 3, item 1 of pBack / 255, item 2 of pBack / 255, item 3 of pBack / 255, 0
   if sNeonLocs["lines"] >= 0 then
      if sNeonLines is true then
         xt3d_SetShaderValueFloats sNeonBright, sNeonLocs["lines"], 1, 1, 0, 0, 0
      else
         xt3d_SetShaderValueFloats sNeonBright, sNeonLocs["lines"], 1, 0, 0, 0, 0
      end if
      xt3d_SetShaderValueFloats sNeonBright, sNeonLocs["bigTexel"], 2, 1 / (tW * tK), 1 / (tH * tK), 0, 0
   end if
   xt3d_DrawTexturePro sBigTexture, 0,0,tW * tK,-(tH * tK), 0,0,tW,tH, 0,0, 0, 255,255,255,255
   xt3d_EndShaderMode
   xt3d_EndTextureMode
   -- 2. blurred across, then down
   if sNeonSigma is a number and sNeonSigma > 0 then
      put sNeonSigma * tW / kViewW into tSig
   else
      put kNeonSigma * tW / kViewW into tSig
   end if
   if sMenuPaintedNow is true and sGameOn is true then multiply tSig by kMenuGlow
   xt3d_BeginTextureMode sGlowB
   xt3d_BeginShaderMode sNeonBlur
   xt3d_SetShaderValueFloats sNeonBlur, sNeonLocs["texel"], 2, 1 / tW, 1 / tH, 0, 0
   xt3d_SetShaderValueFloats sNeonBlur, sNeonLocs["dir"], 2, 1, 0, 0, 0
   xt3d_SetShaderValueFloats sNeonBlur, sNeonLocs["sigma"], 1, tSig, 0, 0, 0
   xt3d_DrawTexturePro sGlowATex, 0,0,tW,-tH, 0,0,tW,tH, 0,0, 0, 255,255,255,255
   xt3d_EndShaderMode
   xt3d_EndTextureMode
   xt3d_BeginTextureMode sGlowA
   xt3d_BeginShaderMode sNeonBlur
   xt3d_SetShaderValueFloats sNeonBlur, sNeonLocs["dir"], 2, 0, 1, 0, 0
   xt3d_DrawTexturePro sGlowBTex, 0,0,tW,-tH, 0,0,tW,tH, 0,0, 0, 255,255,255,255
   xt3d_EndShaderMode
   xt3d_EndTextureMode
   -- 3. the frame shrunk as before, the glow added where the wipe has been
   xt3d_BeginTextureMode sTarget
   xt3d_BeginShaderMode sNeonShader
   xt3d_SetShaderValueTexture sNeonShader, sNeonLocs["glow"], sGlowATex
   xt3d_SetShaderValueFloats sNeonShader, sNeonLocs["size"], 2, tW, tH, 0, 0
   xt3d_SetShaderValueFloats sNeonShader, sNeonLocs["spot"], 2, item 1 of sNeonSpot, item 2 of sNeonSpot, 0, 0
   xt3d_SetShaderValueFloats sNeonShader, sNeonLocs["progress"], 1, sNeonProgress, 0, 0, 0
   xt3d_SetShaderValueFloats sNeonShader, sNeonLocs["soft"], 1, kNeonSoft, 0, 0, 0
   if sNeonAmount is a number then
      xt3d_SetShaderValueFloats sNeonShader, sNeonLocs["strength"], 1, sNeonStrength * sNeonAmount / 100, 0, 0, 0
   else
      xt3d_SetShaderValueFloats sNeonShader, sNeonLocs["strength"], 1, sNeonStrength, 0, 0, 0
   end if
   xt3d_SetShaderValueInt sNeonShader, sNeonLocs["wipe"], sNeonWipe
   xt3d_DrawTexturePro sBigTexture, 0,0,tW * tK,-(tH * tK), 0,0,tW,tH, 0,0, 0, 255,255,255,255
   xt3d_EndShaderMode
   xt3d_EndTextureMode
   return "neon"
end xbShrink

-- with the view (xbStartView): the shaders and the glow's render textures. Quietly nothing when the shader
-- files are not there (an installed copy without LIB_SHADERS) or gNeonOff is true.
command xbNeonLoad
   local tDir, tU
   put false into sNeonReady
   put 1 into sNeonProgress
   put 0 into sNeonWipe
   put "0.5,0.5" into sNeonSpot
   put empty into sNeonKey
   if sNeonStrength is not a number then put kNeonStrength into sNeonStrength
   if gNeonOff is true then exit xbNeonLoad
   put xbFindAbove("LIB_SHADERS/shaders/neon_reveal.fs") into tDir
   if tDir is empty then exit xbNeonLoad
   set the itemDel to "/"
   delete item -1 of tDir
   set the itemDel to comma
   if there is not a file (tDir & "/neon_bright.fs") or there is not a file (tDir & "/blur.fs") then exit xbNeonLoad
   put xt3d_LoadShader("", xbNeonFile(tDir, "neon_bright.fs")) into sNeonBright
   put xt3d_LoadShader("", xbNeonFile(tDir, "blur.fs")) into sNeonBlur
   put xt3d_LoadShader("", xbNeonFile(tDir, "neon_reveal.fs")) into sNeonShader
   put empty into sNeonLocs
   put xt3d_GetShaderLocation(sNeonBright, "background") into sNeonLocs["background"]
   put xt3d_GetShaderLocation(sNeonBright, "lines") into sNeonLocs["lines"]
   put xt3d_GetShaderLocation(sNeonBright, "bigTexel") into sNeonLocs["bigTexel"]
   repeat for each item tU in "texel,dir,sigma"
      put xt3d_GetShaderLocation(sNeonBlur, tU) into sNeonLocs[tU]
   end repeat
   repeat for each item tU in "glow,size,spot,progress,soft,strength,wipe"
      put xt3d_GetShaderLocation(sNeonShader, tU) into sNeonLocs[tU]
   end repeat
   -- a shader that did not compile is raylib's default one: it has none of these
   if sNeonLocs["background"] < 0 or sNeonLocs["sigma"] < 0 or sNeonLocs["glow"] < 0 or sNeonLocs["progress"] < 0 then
      -- found but not loaded: say so (raylib's own reason is in its log, kRaylibLog)
      if there is a field "log" then put "neon glow: the shaders in" && tDir && "did not load (see" && kRaylibLog & ")" & return after field "log"
      xt3d_UnloadShader sNeonBright
      xt3d_UnloadShader sNeonBlur
      xt3d_UnloadShader sNeonShader
      exit xbNeonLoad
   end if
   put xt3d_LoadRenderTexture(sViewW, sViewH) into sGlowA
   put xt3d_LoadRenderTexture(sViewW, sViewH) into sGlowB
   put xt3d_RenderTextureGetTexture(sGlowA) into sGlowATex
   put xt3d_RenderTextureGetTexture(sGlowB) into sGlowBTex
   xt3d_SetTextureFilter sGlowATex, 1
   xt3d_SetTextureFilter sGlowBTex, 1
   put true into sNeonReady
end xbNeonLoad

-- a shader file as a path raylib can open: on Windows a \\wsl$\... (or any \\server) path is copied into
-- LiveCode's temporary folder first, as the raylib examples do (xtExResource): LiveCode reads such paths, the DLL may not
function xbNeonFile pDir, pName
   local tLocal
   if the platform is not "Win32" or not (pDir begins with "//") then return pDir & "/" & pName
   put specialFolderPath("temporary") & "/lib_shaders" into tLocal
   if there is not a folder tLocal then create folder tLocal
   put url ("binfile:" & pDir & "/" & pName) into url ("binfile:" & tLocal & "/" & pName)
   return tLocal & "/" & pName
end xbNeonFile

command xbNeonFree
   if sNeonReady is not true then exit xbNeonFree
   put false into sNeonReady
   xt3d_UnloadShader sNeonBright
   xt3d_UnloadShader sNeonBlur
   xt3d_UnloadShader sNeonShader
   xt3d_UnloadRenderTexture sGlowA
   xt3d_UnloadRenderTexture sGlowB
end xbNeonFree

-- LIB_LOADING_SCREEN, every frame of a reveal (dispatched to the game's card, so it comes here): pProgress 0..1,
-- pWipe one of kNeonWipes (empty: as it was), pKey the player's object (the radial and clock wipes start there)
on Neon.Reveal pProgress, pWipe, pKey
   if pProgress is a number then put max(0, min(1, pProgress)) into sNeonProgress
   if sNeonUserWipe is among the items of kNeonWipes then put sNeonUserWipe into pWipe
   if pWipe is among the items of kNeonWipes then put itemOffset(pWipe, kNeonWipes) - 1 into sNeonWipe
   if pKey is not sNeonKey or pProgress <= 0 then
      put pKey into sNeonKey
      put xbNeonSpot(pKey) into sNeonSpot
   end if
end Neon.Reveal

-- a game's own choice: pOn false = no glow (true again = on), pStrength (empty = the standard)
on Neon.Glow pOn, pStrength
   put (pOn is not false) into sNeonOn
   if pStrength is a number then
      put pStrength into sNeonStrength
   else
      put kNeonStrength into sNeonStrength
   end if
end Neon.Glow

-- the user's glow (LIB_SCREENS' glow panel, and its saved settings when a game starts): pOn false beats the
-- game's own; pAmount percent; pSize the blur in view pixels; pLines true = thin lines brighter; pWipe a name
-- of kNeonWipes, else (game) the game's
on Screens.Glow pOn, pAmount, pSize, pLines, pWipe
   put (pOn is not false) into sNeonUserOn
   if pAmount is a number and pAmount >= 0 then
      put pAmount into sNeonAmount
   else
      put 100 into sNeonAmount
   end if
   if pSize is a number and pSize > 0 then
      put pSize into sNeonSigma
   else
      put kNeonSigma into sNeonSigma
   end if
   put (pLines is true) into sNeonLines
   if pWipe is among the items of kNeonWipes then
      put pWipe into sNeonUserWipe
   else
      put empty into sNeonUserWipe
   end if
   if pWipe is among the items of kNeonWipes then put itemOffset(pWipe, kNeonWipes) - 1 into sNeonWipe
end Screens.Glow

-- ... > Options > Glow...: the panel over the 3D view (every row: this is xRay)
on Screens.GlowOpen
   if sScreensOn is not true then pass Screens.GlowOpen
   if sGameOn is true then
      Screens.GlowGame sGameName
   else
      Screens.GlowGame empty
   end if
   Screens.ShowGlow the long id of this card, the long id of me, the rect of image "view", "all"
end Screens.GlowOpen

-- the panel's TRY: a reveal from the player, as at a level change (1.2 s, eased like the loading screen's)
on Screens.GlowTry
   if sNeonTry is not empty then cancel sNeonTry
   Neon.Reveal 0, empty, sNeonKey
   xbNeonTryStep the milliseconds
end Screens.GlowTry

command xbNeonTryStep pStart
   local tU
   put empty into sNeonTry
   put min(1, (the milliseconds - pStart) / 1200) into tU
   Neon.Reveal tU * tU * (3 - 2 * tU), empty, sNeonKey
   if tU < 1 then
      send "xbNeonTryStep pStart" to me in 30 milliseconds
      put the result into sNeonTry
   end if
end xbNeonTryStep

-- the saved glow (LIB_CONFIG) when a game starts
command xbApplyGlow
   local tErr
   put empty into sNeonUserOn
   put empty into sNeonAmount
   put empty into sNeonSigma
   put empty into sNeonLines
   put empty into sNeonUserWipe
   if sScreensOn is not true then exit xbApplyGlow
   try
      Screens.GlowGame sGameName
      Screens.ApplyGlow the long id of me
   catch tErr
   end try
end xbApplyGlow

-- for tests: ready (shaders loaded) on (pass in use), progress, wipe name, spot u v
function Neon.State
   return (sNeonReady is true) & comma & (sNeonReady is true and gNeonOff is not true and sNeonOn is not false and sNeonUserOn is not false) & comma & \
         sNeonProgress & comma & item (sNeonWipe + 1) of kNeonWipes & comma & sNeonSpot
end Neon.State

-- where the player is on the view, "u,v" 0..1 from the top left; the middle when not known or at the camera
-- (first person: the player is the camera)
function xbNeonSpot pKey
   local tXf, tS, tErr
   if pKey is empty or sCamera is empty then return "0.5,0.5"
   try
      put Xform.Object(pKey) into tXf
   catch tErr
      return "0.5,0.5"
   end try
   set the itemDel to comma
   if the number of items of tXf < 12 or item 12 of tXf is not a number or item 12 of tXf <= 1 then return "0.5,0.5"
   put xt3d_GetWorldToScreenEx(item 10 of tXf * kGameScale, item 11 of tXf * kGameScale, item 12 of tXf * kGameScale, \
         sCamera, sViewW, sViewH) into tS
   if item 1 of tS is not a number or item 2 of tS is not a number then return "0.5,0.5"
   return max(0, min(1, item 1 of tS / sViewW)) & comma & max(0, min(1, item 2 of tS / sViewH))
end xbNeonSpot
