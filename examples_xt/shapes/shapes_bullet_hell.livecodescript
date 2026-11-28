script "shapes_bullet_hell"
-- ===========================================================================================
-- shapes_bullet_hell: our xTalk version of the raylib example "shapes_bullet_hell" (shapes/shapes_bullet_hell.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: rings of bullets fired from a spinning magic circle, drawn as one small texture each (or as circles).
-- Keys: Right/Left or D/A rows, Up/Down or W/S speed, Z/X spawn wait, hold Space to twist, Enter draw method, C clear.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_bullet_hell
--
-- Original example: raylib [shapes] example "shapes_bullet_hell"
--   Copyright (c) 2025 Zero (@zerohorsepower), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes bullet hell - Esc in the raylib window ends it"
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

constant kRadius = 10
constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeyDown = 264
constant kKeyUp = 265
constant kKeyW = 87
constant kKeyA = 65
constant kKeyS = 83
constant kKeyD = 68
constant kKeyZ = 90
constant kKeyX = 88
constant kKeyC = 67
constant kKeyEnter = 257
constant kKeySpace = 32

local sCount, sBX, sBY, sVX, sVY, sBlue   -- the live bullets 1..sCount (the C keeps dead ones in its array
                                           -- until C; here they are dropped at once, the same on screen)
local sSpeed, sRows, sBase, sTurn, sWait, sTimer, sMagic, sRT, sTex, sTextures

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - bullet hell (xTalk)"
   xt3d_ClearWindowState 128
   put 0 into sCount
   put 3 into sSpeed
   put 6 into sRows
   put 0 into sBase
   put 5 into sTurn
   put 2 into sWait
   put sWait into sTimer
   put 0 into sMagic
   put true into sTextures
   -- one bullet, drawn once into a 24 x 24 texture (white: tinted red or blue when drawn)
   put xt3d_LoadRenderTexture(24, 24) into sRT
   put xt3d_RenderTextureGetTexture(sRT) into sTex
   xt3d_BeginTextureMode sRT
   xt3d_DrawCircle 12, 12, kRadius, 255,255,255,255
   xt3d_DrawCircleLines 12, 12, kRadius, 0,0,0,255
   xt3d_EndTextureMode
end xtExSetup

on xtExUpdate
   local tRow, tDir, i, j, tPerRow
   subtract 1 from sTimer
   if sTimer < 0 then
      put sWait into sTimer
      put 360 / sRows into tPerRow
      repeat with tRow = 0 to sRows - 1
         add 1 to sCount
         put 400 into sBX[sCount]
         put 225 into sBY[sCount]
         put (tRow mod 2 is 1) into sBlue[sCount]
         put (sBase + tPerRow * tRow) * pi / 180 into tDir
         put sSpeed * cos(tDir) into sVX[sCount]
         put sSpeed * sin(tDir) into sVY[sCount]
      end repeat
      add sTurn to sBase
   end if
   put 0 into j   -- move, and keep only the bullets still near the screen
   repeat with i = 1 to sCount
      add sVX[i] to sBX[i]
      add sVY[i] to sBY[i]
      if sBX[i] < -kRadius * 2 or sBX[i] > 800 + kRadius * 2 or sBY[i] < -kRadius * 2 or sBY[i] > 450 + kRadius * 2 then
         next repeat
      end if
      add 1 to j
      if j is not i then
         put sBX[i] into sBX[j]
         put sBY[i] into sBY[j]
         put sVX[i] into sVX[j]
         put sVY[i] into sVY[j]
         put sBlue[i] into sBlue[j]
      end if
   end repeat
   put j into sCount
   if (xt3d_IsKeyPressed(kKeyRight) or xt3d_IsKeyPressed(kKeyD)) and sRows < 359 then add 1 to sRows
   if (xt3d_IsKeyPressed(kKeyLeft) or xt3d_IsKeyPressed(kKeyA)) and sRows > 1 then subtract 1 from sRows
   if xt3d_IsKeyPressed(kKeyUp) or xt3d_IsKeyPressed(kKeyW) then add 0.25 to sSpeed
   if (xt3d_IsKeyPressed(kKeyDown) or xt3d_IsKeyPressed(kKeyS)) and sSpeed > 0.5 then subtract 0.25 from sSpeed
   if xt3d_IsKeyPressed(kKeyZ) and sWait > 1 then subtract 1 from sWait
   if xt3d_IsKeyPressed(kKeyX) then add 1 to sWait
   if xt3d_IsKeyPressed(kKeyEnter) then put not sTextures into sTextures
   if xt3d_IsKeyDown(kKeySpace) then put (sTurn + 1) mod 360 into sTurn
   if xt3d_IsKeyPressed(kKeyC) then put 0 into sCount
end xtExUpdate

on xtExDraw
   local i
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   add 1 to sMagic
   xt3d_DrawRectanglePro 400, 225, 120, 120, 60, 60, sMagic, 200,122,255,255   -- PURPLE
   xt3d_DrawRectanglePro 400, 225, 120, 120, 60, 60, sMagic + 45, 200,122,255,255
   xt3d_DrawCircleLines 400, 225, 70, 0,0,0,255
   xt3d_DrawCircleLines 400, 225, 50, 0,0,0,255
   xt3d_DrawCircleLines 400, 225, 30, 0,0,0,255
   repeat with i = 1 to sCount
      if sTextures then
         if sBlue[i] then
            xt3d_DrawTexture sTex, trunc(sBX[i] - 12), trunc(sBY[i] - 12), 0,121,241,255   -- BLUE
         else
            xt3d_DrawTexture sTex, trunc(sBX[i] - 12), trunc(sBY[i] - 12), 230,41,55,255   -- RED
         end if
      else
         if sBlue[i] then
            xt3d_DrawCircleV sBX[i], sBY[i], kRadius, 0,121,241,255
         else
            xt3d_DrawCircleV sBX[i], sBY[i], kRadius, 230,41,55,255
         end if
         xt3d_DrawCircleLinesV sBX[i], sBY[i], kRadius, 0,0,0,255
      end if
   end repeat
   xt3d_DrawRectangle 10, 10, 280, 150, 0,0,0,200
   xt3d_DrawText "Controls:", 20, 20, 10, 200,200,200,255   -- LIGHTGRAY
   xt3d_DrawText "- Right/Left or A/D: Change rows number", 40, 40, 10, 200,200,200,255
   xt3d_DrawText "- Up/Down or W/S: Change bullet speed", 40, 60, 10, 200,200,200,255
   xt3d_DrawText "- Z or X: Change spawn cooldown", 40, 80, 10, 200,200,200,255
   xt3d_DrawText "- Space (Hold): Change the angle increment", 40, 100, 10, 200,200,200,255
   xt3d_DrawText "- Enter: Switch draw method (Performance)", 40, 120, 10, 200,200,200,255
   xt3d_DrawText "- C: Clear bullets", 40, 140, 10, 200,200,200,255
   xt3d_DrawRectangle 610, 10, 170, 30, 0,0,0,200
   if sTextures then
      xt3d_DrawText "Draw method: DrawTexture(*)", 620, 20, 10, 0,228,48,255   -- GREEN
   else
      xt3d_DrawText "Draw method: DrawCircle(*)", 620, 20, 10, 230,41,55,255   -- RED
   end if
   xt3d_DrawRectangle 135, 410, 530, 30, 0,0,0,200
   xt3d_DrawText format("[ FPS: %d, Bullets: %d, Rows: %d, Bullet speed: %.2f, Angle increment per frame: %d, Cooldown: %.0f ]", \
         xt3d_GetFPS(), sCount, sRows, sSpeed, sTurn, sWait), 155, 420, 10, 0,228,48,255
end xtExDraw

on xtExFree
   if sRT > 0 then xt3d_UnloadRenderTexture sRT
   put 0 into sRT
end xtExFree
