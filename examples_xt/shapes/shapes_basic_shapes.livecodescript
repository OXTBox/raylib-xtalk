script "shapes_basic_shapes"
-- ===========================================================================================
-- shapes_basic_shapes: our xTalk version of the raylib example "shapes_basic_shapes" (shapes/shapes_basic_shapes.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: raylib's 2D shapes: circles, ellipses, rectangles, gradients, triangles, turning polygons, a line.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
--
-- Original example: raylib [shapes] example "shapes_basic_shapes"
--   Copyright (c) 2014-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to Ramon Santamaria and the raylib
--   contributors: raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes basic shapes - Esc in the raylib window ends it"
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

local sRotation

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - basic shapes (xTalk)"
   xt3d_ClearWindowState 128
   put 0 into sRotation
end xtExSetup

on xtExUpdate
   add 0.2 to sRotation
end xtExUpdate

-- screen 800 wide: 800/5 = 160, 800/4*2 = 400, 800/4*3 = 600
on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "some basic shapes available on raylib", 20, 20, 20, 80,80,80,255   -- DARKGRAY

   -- circle shapes and lines
   xt3d_DrawCircle 160, 120, 35, 0,82,172,255                            -- DARKBLUE
   xt3d_DrawCircleGradient 160, 220, 60, 0,228,48,255, 102,191,255,255   -- GREEN to SKYBLUE
   xt3d_DrawCircleLines 160, 340, 80, 0,82,172,255                       -- DARKBLUE
   xt3d_DrawEllipse 160, 120, 25, 20, 253,249,0,255                      -- YELLOW
   xt3d_DrawEllipseLines 160, 120, 30, 25, 253,249,0,255                 -- YELLOW

   -- rectangle shapes and lines
   xt3d_DrawRectangle 400 - 60, 100, 120, 60, 230,41,55,255                          -- RED
   xt3d_DrawRectangleGradientH 400 - 90, 170, 180, 130, 190,33,55,255, 255,203,0,255  -- MAROON to GOLD
   xt3d_DrawRectangleLines 400 - 40, 320, 80, 60, 255,161,0,255                       -- ORANGE

   -- triangle shapes and lines
   xt3d_DrawTriangle 600, 80, 600 - 60, 150, 600 + 60, 150, 135,60,190,255        -- VIOLET
   xt3d_DrawTriangleLines 600, 160, 600 - 20, 230, 600 + 20, 230, 0,82,172,255    -- DARKBLUE

   -- polygon shapes and lines
   xt3d_DrawPoly 600, 330, 6, 80, sRotation, 127,106,79,255             -- BROWN
   xt3d_DrawPolyLines 600, 330, 6, 90, sRotation, 127,106,79,255        -- BROWN
   xt3d_DrawPolyLinesEx 600, 330, 6, 85, sRotation, 6, 211,176,131,255  -- BEIGE

   xt3d_DrawLine 18, 42, 800 - 18, 42, 0,0,0,255   -- BLACK
end xtExDraw

on xtExFree
end xtExFree
