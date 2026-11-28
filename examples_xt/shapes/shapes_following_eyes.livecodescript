script "shapes_following_eyes"
-- ===========================================================================================
-- shapes_following_eyes: our xTalk version of the raylib example "shapes_following_eyes" (shapes/shapes_following_eyes.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: two eyes whose irises follow the mouse, kept inside the white of the eye.
-- Keys: move the mouse.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_following_eyes
--
-- Original example: raylib [shapes] example "shapes_following_eyes"
--   Copyright (c) 2013-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes following eyes - Esc in the raylib window ends it"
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

constant kSclera = 80
constant kIris = 24

local sLeftX, sRightX, sEyeY, sIrisLX, sIrisLY, sIrisRX, sIrisRY

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - following eyes (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_GetScreenWidth() / 2 - 100 into sLeftX
   put xt3d_GetScreenWidth() / 2 + 100 into sRightX
   put xt3d_GetScreenHeight() / 2 into sEyeY
end xtExSetup

on xtExUpdate
   local tMX, tMY
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY
   put xtExIris(tMX, tMY, sLeftX) into sIrisLX
   put item 2 of sIrisLX into sIrisLY
   put item 1 of sIrisLX into sIrisLX
   put xtExIris(tMX, tMY, sRightX) into sIrisRX
   put item 2 of sIrisRX into sIrisRY
   put item 1 of sIrisRX into sIrisRX
end xtExUpdate

-- where an iris goes: at the mouse, or on the edge it may reach, towards the mouse
function xtExIris pMX, pMY, pEyeX
   local tAngle, tReach
   put kSclera - kIris into tReach
   if xt3d_CheckCollisionPointCircle(pMX, pMY, pEyeX, sEyeY, tReach) then return pMX, pMY
   put atan2(pMY - sEyeY, pMX - pEyeX) into tAngle
   return pEyeX + tReach * cos(tAngle), sEyeY + tReach * sin(tAngle)
end xtExIris

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawCircleV sLeftX, sEyeY, kSclera, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawCircleV sIrisLX, sIrisLY, kIris, 127,106,79,255   -- BROWN
   xt3d_DrawCircleV sIrisLX, sIrisLY, 10, 0,0,0,255   -- BLACK
   xt3d_DrawCircleV sRightX, sEyeY, kSclera, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawCircleV sIrisRX, sIrisRY, kIris, 0,117,44,255   -- DARKGREEN
   xt3d_DrawCircleV sIrisRX, sIrisRY, 10, 0,0,0,255   -- BLACK
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
end xtExFree
