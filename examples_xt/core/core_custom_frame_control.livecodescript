script "core_custom_frame_control"
-- ===========================================================================================
-- core_custom_frame_control: our xTalk version of the raylib example "core_custom_frame_control" (core/core_custom_frame_control.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a red ball crossing at 200 pixels a second whatever the frame rate: the script times its own frames (delta time from GetTime) and chooses when the next one comes.
-- Keys: Space pauses the ball; Up / Down change the target frame rate by 20 (0 = as fast as it goes). raylib's C needs raylib built with SUPPORT_CUSTOM_FRAME_CONTROL, then calls SwapScreenBuffer, PollInputEvents and WaitTime itself. The bridge's raylib is the usual build: its EndDrawing already swaps and polls (a second SwapScreenBuffer would show an old picture, a second PollInputEvents would lose key presses), and WaitTime would hold LiveCode. So here the waiting is LiveCode's own send timer: the frame below works out how many milliseconds to wait, the same sums as the C.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_custom_frame_control
--
-- Original example: raylib [core] example "core_custom_frame_control"
--   Copyright (c) 2021-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core custom frame control - Esc in the raylib window ends it"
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

-- (this example has its own xtExFrame: in its part below)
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

constant kKeySpace = 32
constant kKeyUp = 265
constant kKeyDown = 264

local sPrevious, sDelta, sCounter, sPosition, sPause, sTargetFps, sUpdateDraw

-- custom frame control: no SetTargetFPS (EndDrawing does not wait); this frame chooses the wait itself
on xtExFrame
   local tNow, tWaitMS
   if sRunning is not true then exit xtExFrame
   if xt3d_WindowShouldClose() then
      xtExStop
      exit xtExFrame
   end if
   -- the time since the last frame began: update + draw + the wait (raylib's deltaTime)
   put xt3d_GetTime() into tNow
   put tNow - sPrevious into sDelta
   put tNow into sPrevious
   xtExUpdate
   xt3d_BeginDrawing
   xtExDraw
   xt3d_EndDrawing   -- swaps the buffers and polls the input, as SwapScreenBuffer + PollInputEvents do in the C
   put xt3d_GetTime() - tNow into sUpdateDraw
   put 0 into tWaitMS
   if sTargetFps > 0 then put max(0, round((1 / sTargetFps - sUpdateDraw) * 1000)) into tWaitMS   -- WaitTime
   send "xtExFrame" to me in tWaitMS milliseconds
end xtExFrame

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - custom frame control (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_GetTime() into sPrevious
   put 0 into sDelta
   put 0 into sCounter
   put 0 into sPosition
   put false into sPause
   put 60 into sTargetFps
   put 0 into sUpdateDraw
end xtExSetup

on xtExUpdate
   if xt3d_IsKeyPressed(kKeySpace) then put not sPause into sPause
   if xt3d_IsKeyPressed(kKeyUp) then
      add 20 to sTargetFps
   else if xt3d_IsKeyPressed(kKeyDown) then
      subtract 20 from sTargetFps
   end if
   if sTargetFps < 0 then put 0 into sTargetFps
   if not sPause then
      add 200 * sDelta to sPosition   -- 200 pixels a second
      if sPosition >= xt3d_GetScreenWidth() then put 0 into sPosition
      add sDelta to sCounter   -- seconds
   end if
end xtExUpdate

on xtExDraw
   local tW, tH, i
   put xt3d_GetScreenWidth() into tW
   put xt3d_GetScreenHeight() into tH
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with i = 0 to tW div 200 - 1
      xt3d_DrawRectangle 200 * i, 0, 1, tH, 102,191,255,255   -- SKYBLUE
   end repeat
   xt3d_DrawCircle trunc(sPosition), tH div 2 - 25, 50, 230,41,55,255   -- RED
   xt3d_DrawText format("%03.0f ms", sCounter * 1000), trunc(sPosition) - 40, tH div 2 - 100, 20, 190,33,55,255   -- MAROON
   xt3d_DrawText format("PosX: %03.0f", sPosition), trunc(sPosition) - 50, tH div 2 + 40, 20, 0,0,0,255
   xt3d_DrawText "Circle is moving at a constant 200 pixels/sec," & return & "independently of the frame rate.", 10, 10, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "PRESS SPACE to PAUSE MOVEMENT", 10, tH - 60, 20, 130,130,130,255   -- GRAY
   xt3d_DrawText "PRESS UP | DOWN to CHANGE TARGET FPS", 10, tH - 30, 20, 130,130,130,255
   xt3d_DrawText format("TARGET FPS: %d", sTargetFps), tW - 220, 10, 20, 0,158,47,255   -- LIME
   if sDelta is not 0 then
      xt3d_DrawText format("CURRENT FPS: %d", trunc(1 / sDelta)), tW - 220, 40, 20, 0,228,48,255   -- GREEN
   end if
end xtExDraw

on xtExFree
end xtExFree
