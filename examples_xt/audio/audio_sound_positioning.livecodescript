script "audio_sound_positioning"
-- ===========================================================================================
-- audio_sound_positioning: our xTalk version of the raylib example "audio_sound_positioning" (audio/audio_sound_positioning.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a coin sound coming from a red ball circling you: louder when near, panned left/right by where it is (worked out in xTalk from the camera).
-- Keys: mouse looks round and WASD moves (raylib's free camera; the pointer is captured, Esc gives it back).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py audio_sound_positioning
--
-- Original example: raylib [audio] example "audio_sound_positioning"
--   Copyright (c) 2025 Le Juez Victor (@Bigfoot71), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib audio sound positioning - Esc in the raylib window ends it"
   set the rect of me to 200,32,700,92
   xtExStart
end openStack

on closeStack
   xtExStop
end closeStack

on closeStackRequest
   xtExStop
   set the destroyStack of me to true
   close stack (the mainStack of me)
end closeStackRequest

on xtExStart
   if sRunning is true then exit xtExStart
   if not xtExBridgeReady() then exit xtExStart
   xtExSetup
   put true into sRunning
   xtExFrame
end xtExStart

on xtExStop
   xtExCancelPending
   if sRunning is not true then exit xtExStop
   put false into sRunning
   xtExFree
   xt3d_CloseWindow
end xtExStop

on xtExFrame
   if sRunning is not true then exit xtExFrame
   if xt3d_WindowShouldClose() then
      xtExStop
      exit xtExFrame
   end if
   xtExUpdate
   xt3d_BeginDrawing
   xtExDraw
   xt3d_EndDrawing
   send "xtExFrame" to me in kFrameMS milliseconds
end xtExFrame

-- the xt3d extension is there, and no other raylib window is open
function xtExBridgeReady
   local tErr
   xtExLoadXt3d
   try
      get xt3d_Version()
   catch tErr
      answer "The xt3d extension is not loaded." & return & \
            "Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test, then open this stack again."
      return false
   end try
   if xt3d_IsWindowReady() then
      answer "An xt3d window is already open (the test bench view or another example)." & return & \
            "Stop it first, then type  xtExStart  in the Message Box."
      return false
   end if
   return true
end xtExBridgeReady

-- in a standalone, load xt3d from where build.bat installs it (the IDE's Extension Builder does it otherwise)
command xtExLoadXt3d
   local tErr
   if the environment is "development" then exit xtExLoadXt3d
   if the loadedExtensions contains "org.xtalk.raylibxtalk" or the loadedExtensions contains "org.xtalk.xtbridge" then exit xtExLoadXt3d
   try
      set the revLibraryMapping["xt3d"] to "C:/xt3d/extension/code/x86_64-win32/xt3d.dll"
      load extension from file "C:/xt3d/extension/module.2.lcm" with resource path "C:/xt3d/extension"
   catch tErr
   end try
end xtExLoadXt3d

-- cancel this stack's queued frames, so nothing keeps running after it stops
command xtExCancelPending
   local tLine, tLong
   put the long name of me into tLong
   repeat for each line tLine in the pendingMessages
      if item 4 to -1 of tLine contains tLong then cancel item 1 of tLine
   end repeat
end xtExCancelPending

-------------------------------------------------------------------------- this example

constant kFree = 1

local sCamera, sSound, sAt

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [audio] example - sound positioning (xTalk)"
   xt3d_ClearWindowState 128
   xt3d_InitAudioDevice
   put xt3d_LoadSound(xtExResource("coin.wav")) into sSound
   put xt3d_CameraCreate(0, 5, 5, 0, 0, 0, 0, 1, 0, 60, 0) into sCamera
   xt3d_DisableCursor
end xtExSetup

on xtExUpdate
   local tTh
   xt3d_UpdateCamera sCamera, kFree
   put xt3d_GetTime() into tTh
   put 5 * cos(tTh), 0, 5 * sin(tTh) into sAt
   xtExSoundPosition sAt, 1
   if not xt3d_IsSoundPlaying(sSound) then xt3d_PlaySound sSound
end xtExUpdate

-- the example's SetSoundPosition: volume falls with distance (and behind you), pan = how far to the right
command xtExSoundPosition pAt, pMaxDist
   local tC, tDir, tDist, tAtt, tFwd, tRight, tDot
   put xt3d_CameraGet(sCamera) into tC   -- px,py,pz,tx,ty,tz,ux,uy,uz,...
   put xtExSub(pAt, item 1 to 3 of tC) into tDir
   put xtExLen(tDir) into tDist
   put max(0, min(1, 1 / (1 + tDist / pMaxDist))) into tAtt
   put xtExNorm(tDir) into tDir
   put xtExNorm(xtExSub(item 4 to 6 of tC, item 1 to 3 of tC)) into tFwd
   put xtExNorm(xtExCross(tFwd, item 7 to 9 of tC)) into tRight
   put xtExDot(tFwd, tDir) into tDot
   if tDot < 0 then multiply tAtt by 1 + tDot * 0.5
   xt3d_SetSoundVolume sSound, tAtt
   xt3d_SetSoundPan sSound, xtExDot(tDir, tRight)
end xtExSoundPosition

function xtExSub pA, pB
   return (item 1 of pA - item 1 of pB), (item 2 of pA - item 2 of pB), (item 3 of pA - item 3 of pB)
end xtExSub

function xtExDot pA, pB
   return item 1 of pA * item 1 of pB + item 2 of pA * item 2 of pB + item 3 of pA * item 3 of pB
end xtExDot

function xtExLen pA
   return sqrt(xtExDot(pA, pA))
end xtExLen

function xtExNorm pA
   local tL
   put xtExLen(pA) into tL
   if tL = 0 then return pA
   return item 1 of pA / tL, item 2 of pA / tL, item 3 of pA / tL
end xtExNorm

function xtExCross pA, pB
   return (item 2 of pA * item 3 of pB - item 3 of pA * item 2 of pB), \
         (item 3 of pA * item 1 of pB - item 1 of pA * item 3 of pB), \
         (item 1 of pA * item 2 of pB - item 2 of pA * item 1 of pB)
end xtExCross

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawGrid 10, 2
   xt3d_DrawSphere item 1 of sAt, item 2 of sAt, item 3 of sAt, 0.5, 230,41,55,255   -- RED
   xt3d_EndMode3D
end xtExDraw

on xtExFree
   xt3d_EnableCursor
   if sSound > 0 then
      xt3d_UnloadSound sSound
      xt3d_CloseAudioDevice
   end if
   if sCamera > 0 then xt3d_CameraFree sCamera
   put empty into sSound
   put 0 into sCamera
end xtExFree

-------------------------------------------------------------------------- its files

-- a file of this example, as a path raylib can open: first resources/ beside it (the shader files, zlib like
-- raylib), else raylib's own examples folder in LIB_BIN (its pictures and models: some are CC-BY-NC or of unknown
-- licence, so they are not copied into this public repository). On Windows, when the file sits on \\wsl$\...
-- (or any \\server path), it is copied once into LiveCode's temporary folder first: LiveCode reads such paths,
-- the raylib DLL may not.
function xtExResource pRel
   local tFolder, tPath, tLocal, tCat
   put the effective filename of me into tFolder
   set the itemDelimiter to "/"
   delete item -1 of tFolder
   put item -1 of tFolder into tCat   -- core, shapes, shaders...
   put tFolder & "/resources/" & pRel into tPath
   if there is not a file tPath then
      -- a downloaded copy: raylib's own "examples" folder put in examples_xt/raylib_examples (see examples_xt/README)
      put item 1 to -2 of tFolder & "/raylib_examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if there is not a file tPath then
      -- examples_xt/<category> -> xt3D_Raylib_Livecode_Bridge -> projects/LIB_BIN/raylib/6.5-dev-master/examples
      put item 1 to -4 of tFolder & "/LIB_BIN/raylib/6.5-dev-master/examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if the platform is not "Win32" or not (tPath begins with "//") then return tPath
   put specialFolderPath("temporary") & "/xt3d_examples/" & pRel into tLocal
   if there is not a file tLocal then
      xtExMakeFolders item 1 to -2 of tLocal
      put url ("binfile:" & tPath) into url ("binfile:" & tLocal)
   end if
   return tLocal
end xtExResource

command xtExMakeFolders pFolder
   local i, tSoFar
   set the itemDelimiter to "/"
   repeat with i = 1 to the number of items of pFolder
      put item 1 to i of pFolder into tSoFar
      if tSoFar is not empty and tSoFar is not "C:" and there is not a folder tSoFar then create folder tSoFar
   end repeat
end xtExMakeFolders
