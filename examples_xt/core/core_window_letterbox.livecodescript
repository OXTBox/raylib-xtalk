script "core_window_letterbox"
-- ===========================================================================================
-- core_window_letterbox: our xTalk version of the raylib example "core_window_letterbox" (core/core_window_letterbox.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a 640 x 480 game picture scaled to fit a window you can resize, with black bars, and the mouse in game pixels.
-- Keys: Space new colours; drag the raylib window's edge to resize it.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_window_letterbox
--
-- Original example: raylib [core] example "core_window_letterbox"
--   Copyright (c) 2019-2025 Anata (@anatagawa) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core window letterbox - Esc in the raylib window ends it"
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

constant kGW = 640
constant kGH = 480
constant kKeySpace = 32

local sTarget, sTex, sColA

on xtExSetup
   -- FLAG_WINDOW_RESIZABLE; the C also asks for VSYNC, left out here: LiveCode's send timer paces the frames
   xt3d_SetConfigFlags 4
   xt3d_InitWindow 800, 450, "raylib [core] example - window letterbox (xTalk)"
   xt3d_ClearWindowState 128
   xt3d_SetWindowMinSize 320, 240
   put xt3d_LoadRenderTexture(kGW, kGH) into sTarget
   put xt3d_RenderTextureGetTexture(sTarget) into sTex
   xt3d_SetTextureFilter sTex, 1   -- TEXTURE_FILTER_BILINEAR
   xtExColours
end xtExSetup

command xtExColours
   local i
   repeat with i = 0 to 9
      put xt3d_GetRandomValue(100, 250), xt3d_GetRandomValue(50, 150), xt3d_GetRandomValue(10, 100), 255 into sColA[i]
   end repeat
end xtExColours

on xtExUpdate
   local tScale, tMX, tMY, tVX, tVY, i, tC
   put min(xt3d_GetScreenWidth() / kGW, xt3d_GetScreenHeight() / kGH) into tScale
   if xt3d_IsKeyPressed(kKeySpace) then xtExColours
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY
   -- the mouse in game pixels, kept inside the game picture (Vector2Clamp)
   put max(0, min(kGW, (tMX - (xt3d_GetScreenWidth() - kGW * tScale) * 0.5) / tScale)) into tVX
   put max(0, min(kGH, (tMY - (xt3d_GetScreenHeight() - kGH * tScale) * 0.5) / tScale)) into tVY
   xt3d_BeginTextureMode sTarget
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with i = 0 to 9
      put sColA[i] into tC
      xt3d_DrawRectangle 0, (kGH div 10) * i, kGW, kGH div 10, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
   end repeat
   xt3d_DrawText "If executed inside a window," & return & "you can resize the window," & return & \
         "and see the screen scaling!", 10, 25, 20, 255,255,255,255
   xt3d_DrawText format("Default Mouse: [%i , %i]", trunc(tMX), trunc(tMY)), 350, 25, 20, 0,228,48,255   -- GREEN
   xt3d_DrawText format("Virtual Mouse: [%i , %i]", trunc(tVX), trunc(tVY)), 350, 55, 20, 253,249,0,255   -- YELLOW
   xt3d_EndTextureMode
end xtExUpdate

on xtExDraw
   local tScale, tW, tH
   put min(xt3d_GetScreenWidth() / kGW, xt3d_GetScreenHeight() / kGH) into tScale
   put kGW * tScale into tW
   put kGH * tScale into tH
   xt3d_ClearBackground 0,0,0,255   -- BLACK bars
   xt3d_DrawTexturePro sTex, 0, 0, kGW, -kGH, (xt3d_GetScreenWidth() - tW) * 0.5, (xt3d_GetScreenHeight() - tH) * 0.5, \
         tW, tH, 0, 0, 0, 255,255,255,255
end xtExDraw

on xtExFree
   if sTarget > 0 then xt3d_UnloadRenderTexture sTarget
   put 0 into sTarget
end xtExFree
