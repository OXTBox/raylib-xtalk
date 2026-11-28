script "core_3d_camera_first_person"
-- ===========================================================================================
-- core_3d_camera_first_person: our xTalk version of the raylib example "core_3d_camera_first_person" (core/core_3d_camera_first_person.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib's camera modes in a room of coloured columns: first person, free, third person, orbital; P = orthographic.
-- Keys: mouse looks (the pointer is captured; Esc gives it back), W A S D / arrows move, 1-4 camera mode, P projection, wheel zoom.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_3d_camera_first_person
--
-- Original example: raylib [core] example "core_3d_camera_first_person"
--   Copyright (c) 2015-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core 3d camera first person - Esc in the raylib window ends it"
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

constant kColumns = 20
constant kFree = 1
constant kOrbital = 2
constant kFirstPerson = 3
constant kThirdPerson = 4
constant kKeyW = 87
constant kKeyA = 65
constant kKeyS = 83
constant kKeyD = 68
constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeyDown = 264
constant kKeyUp = 265
constant kKeyP = 80

local sCamera, sMode, sH, sPX, sPZ, sCol

on xtExSetup
   local i
   xt3d_InitWindow 800, 450, "raylib [core] example - 3d camera first person (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(0, 2, 4, 0, 2, 0, 0, 1, 0, 60, 0) into sCamera
   put kFirstPerson into sMode
   repeat with i = 1 to kColumns
      put xt3d_GetRandomValue(1, 12) into sH[i]
      put xt3d_GetRandomValue(-15, 15) into sPX[i]
      put xt3d_GetRandomValue(-15, 15) into sPZ[i]
      put xt3d_GetRandomValue(20, 255), xt3d_GetRandomValue(10, 55), 30, 255 into sCol[i]
   end repeat
   xt3d_DisableCursor
end xtExSetup

-- a new mode keeps the camera, its up set straight again (no roll)
command xtExMode pMode
   local tC
   put pMode into sMode
   put xt3d_CameraGet(sCamera) into tC   -- px,py,pz,tx,ty,tz,ux,uy,uz,fovy,projection
   xt3d_CameraSet sCamera, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC, item 5 of tC, item 6 of tC, \
         0, 1, 0, item 10 of tC, item 11 of tC
end xtExMode

on xtExUpdate
   local tC, tKey, tMove, tSide, tDelta, tR
   repeat with tKey = 1 to 4   -- keys 1 2 3 4: free, first person, third person, orbital
      if xt3d_IsKeyPressed(48 + tKey) then xtExMode item tKey of "1,3,4,2"   -- FREE, FIRST_PERSON, THIRD_PERSON, ORBITAL
   end repeat
   if xt3d_IsKeyPressed(kKeyP) then
      put xt3d_CameraGet(sCamera) into tC
      put kThirdPerson into sMode
      if item 11 of tC is 0 then
         -- orthographic, seen from above at an angle: the C starts at 0,2,-100 and turns the camera round the target
         -- with CameraYaw(-135 degrees) and CameraPitch(-45 degrees); worked out once, it ends at 50, 2 + 100 sin 45, 50
         put 100 * cos(pi / 4) into tR
         xt3d_CameraSet sCamera, tR * cos(pi / 4), 2 + tR, tR * cos(pi / 4), 0, 2, 0, 0, 1, 0, 20, 1
      else
         xt3d_CameraSet sCamera, 0, 2, 10, 0, 2, 0, 0, 1, 0, 60, 0
      end if
   end if
   xt3d_UpdateCamera sCamera, sMode
   -- the C counts a held key as 1: forward minus back, right minus left, 0.1 a frame
   put 0 into tMove
   if xt3d_IsKeyDown(kKeyW) or xt3d_IsKeyDown(kKeyUp) then add 0.1 to tMove
   if xt3d_IsKeyDown(kKeyS) or xt3d_IsKeyDown(kKeyDown) then subtract 0.1 from tMove
   put 0 into tSide
   if xt3d_IsKeyDown(kKeyD) or xt3d_IsKeyDown(kKeyRight) then add 0.1 to tSide
   if xt3d_IsKeyDown(kKeyA) or xt3d_IsKeyDown(kKeyLeft) then subtract 0.1 from tSide
   put xt3d_GetMouseDelta() into tDelta
   xt3d_UpdateCameraPro sCamera, tMove, tSide, 0, item 1 of tDelta * 0.05, item 2 of tDelta * 0.05, 0, \
         xt3d_GetMouseWheelMove() * 2
end xtExUpdate

on xtExDraw
   local i, tC, tCam
   put xt3d_CameraGet(sCamera) into tCam
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawPlane 0, 0, 0, 32, 32, 200,200,200,255   -- LIGHTGRAY ground
   xt3d_DrawCube -16, 2.5, 0, 1, 5, 32, 0,121,241,255   -- BLUE wall
   xt3d_DrawCube 16, 2.5, 0, 1, 5, 32, 0,158,47,255     -- LIME wall
   xt3d_DrawCube 0, 2.5, 16, 32, 5, 1, 255,203,0,255    -- GOLD wall
   repeat with i = 1 to kColumns
      put sCol[i] into tC
      xt3d_DrawCube sPX[i], sH[i] / 2, sPZ[i], 2, sH[i], 2, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
      xt3d_DrawCubeWires sPX[i], sH[i] / 2, sPZ[i], 2, sH[i], 2, 190,33,55,255   -- MAROON
   end repeat
   if sMode is kThirdPerson then
      xt3d_DrawCube item 4 of tCam, item 5 of tCam, item 6 of tCam, 0.5, 0.5, 0.5, 200,122,255,255   -- PURPLE
      xt3d_DrawCubeWires item 4 of tCam, item 5 of tCam, item 6 of tCam, 0.5, 0.5, 0.5, 112,31,126,255   -- DARKPURPLE
   end if
   xt3d_EndMode3D
   xt3d_DrawRectangle 5, 5, 330, 100, 102,191,255,127   -- Fade(SKYBLUE, 0.5)
   xt3d_DrawRectangleLines 5, 5, 330, 100, 0,121,241,255
   xt3d_DrawText "Camera controls:", 15, 15, 10, 0,0,0,255
   xt3d_DrawText "- Move keys: W, A, S, D, Space, Left-Ctrl", 15, 30, 10, 0,0,0,255
   xt3d_DrawText "- Look around: arrow keys or mouse", 15, 45, 10, 0,0,0,255
   xt3d_DrawText "- Camera mode keys: 1, 2, 3, 4", 15, 60, 10, 0,0,0,255
   xt3d_DrawText "- Zoom keys: num-plus, num-minus or mouse scroll", 15, 75, 10, 0,0,0,255
   xt3d_DrawText "- Camera projection key: P", 15, 90, 10, 0,0,0,255
   xt3d_DrawRectangle 600, 5, 195, 100, 102,191,255,127
   xt3d_DrawRectangleLines 600, 5, 195, 100, 0,121,241,255
   xt3d_DrawText "Camera status:", 610, 15, 10, 0,0,0,255
   xt3d_DrawText "- Mode: " & item sMode of "FREE,ORBITAL,FIRST_PERSON,THIRD_PERSON", 610, 30, 10, 0,0,0,255
   if item 11 of tCam is 0 then
      xt3d_DrawText "- Projection: PERSPECTIVE", 610, 45, 10, 0,0,0,255
   else
      xt3d_DrawText "- Projection: ORTHOGRAPHIC", 610, 45, 10, 0,0,0,255
   end if
   xt3d_DrawText format("- Position: (%06.3f, %06.3f, %06.3f)", item 1 of tCam, item 2 of tCam, item 3 of tCam), 610, 60, 10, 0,0,0,255
   xt3d_DrawText format("- Target: (%06.3f, %06.3f, %06.3f)", item 4 of tCam, item 5 of tCam, item 6 of tCam), 610, 75, 10, 0,0,0,255
   xt3d_DrawText format("- Up: (%06.3f, %06.3f, %06.3f)", item 7 of tCam, item 8 of tCam, item 9 of tCam), 610, 90, 10, 0,0,0,255
end xtExDraw

on xtExFree
   xt3d_EnableCursor
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCamera
end xtExFree
