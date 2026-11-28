script "shapes_simple_particles"
-- ===========================================================================================
-- shapes_simple_particles: our xTalk version of the raylib example "shapes_simple_particles" (shapes/shapes_simple_particles.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: particles of water (falling), smoke (rising, growing, fading) or fire (flickering, shrinking, reddening).
-- Keys: Up/Down emission rate, Left/Right water / smoke / fire, hold the left mouse button to move the emitter.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_simple_particles
--
-- Original example: raylib [shapes] example "shapes_simple_particles"
--   Copyright (c) 2025 Jordi Santonja (@JordSant), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes simple particles - Esc in the raylib window ends it"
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

constant kLeft = 0
constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeyDown = 264
constant kKeyUp = 265
constant kMax = 3000

local sRate, sType, sEmX, sEmY, sN   -- the living particles 1..sN
local sPX, sPY, sVX, sVY, sRad, sCol, sLife, sKind

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - simple particles (xTalk)"
   xt3d_ClearWindowState 128
   put -2 into sRate   -- below 0: one every -rate frames on average; 0 or more: rate + 1 a frame
   put 1 into sType    -- 1 water, 2 smoke, 3 fire
   put 400 into sEmX
   put 225 into sEmY
   put 0 into sN
end xtExSetup

command xtExEmit
   local tSpeed, tDir
   if sN >= kMax then exit xtExEmit
   add 1 to sN
   put sEmX into sPX[sN]
   put sEmY into sPY[sN]
   put 0 into sLife[sN]
   put sType into sKind[sN]
   put (random(10) - 1) / 5 into tSpeed   -- rand() % 10 / 5
   switch sType
      case 1
         put 5 into sRad[sN]
         put "0,121,241,255" into sCol[sN]   -- BLUE
         break
      case 2
         put 7 into sRad[sN]
         put "130,130,130,255" into sCol[sN]   -- GRAY
         break
      case 3
         put 10 into sRad[sN]
         put "253,249,0,255" into sCol[sN]   -- YELLOW
         put tSpeed / 10 into tSpeed
         break
   end switch
   put (random(360) - 1) * pi / 180 into tDir
   put tSpeed * cos(tDir) into sVX[sN]
   put tSpeed * sin(tDir) into sVY[sN]
end xtExEmit

on xtExUpdate
   local i, j, tAlive, tC
   if sRate < 0 then
      if random(-sRate) is 1 then
         xtExEmit
      end if
   else
      repeat sRate + 1 times
         xtExEmit
      end repeat
   end if
   put 0 into j   -- move each one; keep the living, in order (the C's ring buffer does the same)
   repeat with i = 1 to sN
      add 1 / 60 to sLife[i]
      put true into tAlive
      put sCol[i] into tC
      switch sKind[i]
         case 1   -- water falls
            add sVX[i] to sPX[i]
            add 0.2 to sVY[i]
            add sVY[i] to sPY[i]
            break
         case 2   -- smoke rises, grows, fades
            add sVX[i] to sPX[i]
            subtract 0.05 from sVY[i]
            add sVY[i] to sPY[i]
            add 0.5 to sRad[i]
            subtract 4 from item 4 of tC
            if item 4 of tC < 4 then put false into tAlive
            break
         case 3   -- fire flickers, rises, shrinks, turns red
            add sVX[i] + cos(sLife[i] * 215) to sPX[i]
            subtract 0.05 from sVY[i]
            add sVY[i] to sPY[i]
            subtract 0.15 from sRad[i]
            subtract 3 from item 2 of tC
            if sRad[i] <= 0.02 then put false into tAlive
            break
      end switch
      if sPX[i] < -sRad[i] or sPX[i] > 800 + sRad[i] or sPY[i] < -sRad[i] or sPY[i] > 450 + sRad[i] then put false into tAlive
      if not tAlive then next repeat
      add 1 to j
      put sPX[i] into sPX[j]
      put sPY[i] into sPY[j]
      put sVX[i] into sVX[j]
      put sVY[i] into sVY[j]
      put sRad[i] into sRad[j]
      put tC into sCol[j]
      put sLife[i] into sLife[j]
      put sKind[i] into sKind[j]
   end repeat
   put j into sN
   if xt3d_IsKeyPressed(kKeyUp) then add 1 to sRate
   if xt3d_IsKeyPressed(kKeyDown) then subtract 1 from sRate
   if xt3d_IsKeyPressed(kKeyRight) then put sType mod 3 + 1 into sType
   if xt3d_IsKeyPressed(kKeyLeft) then put (sType + 1) mod 3 + 1 into sType
   if xt3d_IsMouseButtonDown(kLeft) then
      put xt3d_GetMouseX() into sEmX
      put xt3d_GetMouseY() into sEmY
   end if
end xtExUpdate

on xtExDraw
   local i, tC
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with i = 1 to sN
      put sCol[i] into tC
      xt3d_DrawCircleV sPX[i], sPY[i], sRad[i], item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
   end repeat
   xt3d_DrawRectangle 5, 5, 315, 75, 102,191,255,127   -- Fade(SKYBLUE, 0.5)
   xt3d_DrawRectangleLines 5, 5, 315, 75, 0,121,241,255   -- BLUE
   xt3d_DrawText "CONTROLS:", 15, 15, 10, 0,0,0,255
   xt3d_DrawText "UP/DOWN: Change Particle Emission Rate", 15, 35, 10, 0,0,0,255
   xt3d_DrawText "LEFT/RIGHT: Change Particle Type (Water, Smoke, Fire)", 15, 55, 10, 0,0,0,255
   if sRate < 0 then
      xt3d_DrawText format("Particles every %d frames | Type: %s", -sRate, item sType of "WATER,SMOKE,FIRE"), 15, 95, 10, 80,80,80,255
   else
      xt3d_DrawText format("%d Particles per frame | Type: %s", sRate + 1, item sType of "WATER,SMOKE,FIRE"), 15, 95, 10, 80,80,80,255
   end if
   xt3d_DrawFPS 800 - 80, 10
end xtExDraw

on xtExFree
end xtExFree
