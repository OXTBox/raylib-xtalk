script "shapes_penrose_tile"
-- ===========================================================================================
-- shapes_penrose_tile: our xTalk version of the raylib example "shapes_penrose_tile" (shapes/shapes_penrose_tile.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a Penrose tiling grown by an L-system (rewriting rules) and drawn by a turtle, a few strokes a frame.
-- Keys: Up/Down more or fewer generations (0 to 4).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_penrose_tile
--
-- Original example: raylib [shapes] example "shapes_penrose_tile"
--   Copyright (c) 2025 David Buzatto (@davidbuzatto), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes penrose tile - Esc in the raylib window ends it"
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

constant kMaxLen = 9999   -- the C's string holds 10000 characters: longer productions are cut there too
constant kKeyUp = 265
constant kKeyDown = 264

local sGen, sProduction, sLength, sSteps

on xtExSetup
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [shapes] example - penrose tile (xTalk)"
   xt3d_ClearWindowState 128
   put 1 into sGen
   xtExBuild
end xtExSetup

-- the start string, rewritten sGen times (W X Y Z replaced by their rules, F dropped)
command xtExBuild
   local i, tNew, tChar
   put "[X]++[X]++[X]++[X]++[X]" into sProduction
   put 460 * sGen / 4 into sLength
   put 0 into sSteps
   repeat sGen times
      put empty into tNew
      repeat for each char tChar in sProduction
         switch tChar
            case "W"
               put "YF++ZF4-XF[-YF4-WF]++" after tNew
               break
            case "X"
               put "+YF--ZF[3-WF--XF]+" after tNew
               break
            case "Y"
               put "-WF++XF[+++YF++ZF]-" after tNew
               break
            case "Z"
               put "--YF++++WF[+ZF++++XF]--XF" after tNew
               break
            case "F"
               break
            default
               put tChar after tNew
         end switch
         if length(tNew) > kMaxLen then exit repeat
      end repeat
      put char 1 to kMaxLen of tNew into sProduction
      put sLength * 0.5 into sLength
   end repeat
end xtExBuild

on xtExUpdate
   if xt3d_IsKeyPressed(kKeyUp) then
      if sGen < 4 then
         add 1 to sGen
         xtExBuild
      end if
   else if xt3d_IsKeyPressed(kKeyDown) then
      if sGen > 0 then
         subtract 1 from sGen
         if sGen > 0 then xtExBuild
      end if
   end if
end xtExUpdate

on xtExDraw
   local i, tChar, tX, tY, tAngle, tRepeat, tStack, tRad, tNX, tNY
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if sGen > 0 then
      put min(sSteps + 12, length(sProduction)) into sSteps   -- 12 more strokes every frame
      put 0 into tX
      put 0 into tY
      put -90 into tAngle
      put 1 into tRepeat
      put empty into tStack   -- the turtle's saved places, a line each "x,y,angle"
      repeat with i = 1 to sSteps
         put char i of sProduction into tChar
         if tChar is "F" then
            repeat tRepeat times
               put tAngle * pi / 180 into tRad
               put tX + sLength * cos(tRad) into tNX
               put tY + sLength * sin(tRad) into tNY
               xt3d_DrawLineEx tX + 400, tY + 225, tNX + 400, tNY + 225, 2, 0,0,0,51   -- Fade(BLACK, 0.2)
               put tNX into tX
               put tNY into tY
            end repeat
            put 1 into tRepeat
         else if tChar is "+" then
            add 36 * tRepeat to tAngle
            put 1 into tRepeat
         else if tChar is "-" then
            subtract 36 * tRepeat from tAngle
            put 1 into tRepeat
         else if tChar is "[" then
            put tX, tY, tAngle & cr before tStack
         else if tChar is "]" then
            put item 1 of line 1 of tStack into tX
            put item 2 of line 1 of tStack into tY
            put item 3 of line 1 of tStack into tAngle
            delete line 1 of tStack
         else if tChar is a number then
            put tChar into tRepeat
         end if
      end repeat
   end if
   xt3d_DrawText "penrose l-system", 10, 10, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "press up or down to change generations", 10, 30, 20, 80,80,80,255
   xt3d_DrawText format("generations: %d", sGen), 10, 50, 20, 80,80,80,255
end xtExDraw

on xtExFree
end xtExFree
