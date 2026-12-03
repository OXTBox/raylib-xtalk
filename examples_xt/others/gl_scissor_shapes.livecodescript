script "gl_scissor_shapes"
-- ===========================================================================================
-- gl_scissor_shapes: our xTalk version of the raylib example "gl_scissor_shapes" (others/gl_scissor_shapes.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: drawing clipped to any shape, not only a rectangle: a circle (moving up and down) and a hexagon are drawn into the window's stencil buffer, then a full-window rectangle of colour shows only inside each.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py gl_scissor_shapes
--
-- Original example: raylib [others] example "gl_scissor_shapes"
--   Copyright (c) 2026 David Buzatto (@davidbuzatto), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib others gl scissor shapes - Esc in the raylib window ends it"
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

-- raylib's BeginScissorMode clips to a rectangle (glScissor). The C clips to a shape with the stencil buffer, handing
-- a draw function to its BeginScissorModeShape. A script cannot be handed to C, so the bridge splits it into three
-- calls and the mask is drawn in xTalk between the first two:
--   xt3d_BeginStencilMask   what is drawn next only marks the shape (nothing shows)
--   xt3d_BeginStencilClip   what is drawn next shows only inside the shape
--   xt3d_EndStencilClip     back to normal
-- The stencil buffer belongs to the window: drawing into a render texture (an image) is not clipped.
constant kRadius = 100

local sCircleX, sCircleY, sHexX, sHexY

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [others] example - scissor shapes (xTalk)"
   xt3d_ClearWindowState 128
   put 800 / 2 - 120 into sCircleX
   put 450 / 2 into sCircleY
   put 800 / 2 + 120 into sHexX
   put 450 / 2 into sHexY
end xtExSetup

on xtExUpdate
   put 450 / 2 + sin(xt3d_GetTime()) * 40 into sCircleY
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   -- the circle mask, then blue through it
   xt3d_BeginStencilMask
   xt3d_DrawCircleV sCircleX, sCircleY, kRadius, 255,255,255,255   -- WHITE (any colour: only its shape counts)
   xt3d_BeginStencilClip
   xt3d_DrawRectangle 0, 0, 800, 450, 0,121,241,255   -- BLUE
   xt3d_EndStencilClip
   -- the hexagon mask, then orange through it
   xt3d_BeginStencilMask
   xt3d_DrawPoly sHexX, sHexY, 6, kRadius, 0, 255,255,255,255   -- WHITE
   xt3d_BeginStencilClip
   xt3d_DrawRectangle 0, 0, 800, 450, 255,161,0,255   -- ORANGE
   xt3d_EndStencilClip
   xt3d_DrawText "BeginScissorMode() only clips to a rectangle (glScissor)", 10, 10, 10, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "This clips to arbitrary shapes instead, using the stencil buffer", 10, 25, 10, 80,80,80,255   -- DARKGRAY
end xtExDraw

on xtExFree
end xtExFree
