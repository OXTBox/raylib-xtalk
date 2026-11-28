script "shapes_drag_puzzle"
-- ===========================================================================================
-- shapes_drag_puzzle: our xTalk version of the raylib example "shapes_drag_puzzle" (shapes/shapes_drag_puzzle.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: drag a square, a circle and a triangle into their outlines; an outline turns green when its shape fits.
-- Keys: drag with the left mouse button.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_drag_puzzle
--
-- Original example: raylib [shapes] example "shapes_drag_puzzle"
--   Copyright (c) 2026 Gabriel Piangers (@gabriel-piangers), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes drag puzzle - Esc in the raylib window ends it"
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

local sRecX, sRecY, sRecUp, sCircX, sCircY, sCircUp, sTri, sTriUp, sOffX, sOffY   -- sTri = x1,y1,x2,y2,x3,y3
local sRecIn, sCircIn, sTriIn

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [shapes] example - drag puzzle (xTalk)"
   xt3d_ClearWindowState 128
   put 400 - 250 into sRecX   -- the square: 100 x 100; its place: 340,115 110 x 110
   put 225 + 50 into sRecY
   put 400 into sCircX        -- the circle: radius 50; its place: 205,170 radius 55
   put 225 + 100 into sCircY
   put "600,282,550,369,650,369" into sTri   -- the triangle; its place: 600,115 540,222 660,222
   put false into sRecUp
   put false into sCircUp
   put false into sTriUp
end xtExSetup

on xtExUpdate
   local tMX, tMY, tCol, tD2X, tD2Y, tD3X, tD3Y, tArea
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY
   if xt3d_IsMouseButtonPressed(kLeft) then   -- pick up the first one under the mouse
      if xt3d_CheckCollisionPointRec(tMX, tMY, sRecX, sRecY, 100, 100) then
         put true into sRecUp
         put sRecX - tMX into sOffX
         put sRecY - tMY into sOffY
      else if xt3d_CheckCollisionPointCircle(tMX, tMY, sCircX, sCircY, 50) then
         put true into sCircUp
         put sCircX - tMX into sOffX
         put sCircY - tMY into sOffY
      else if xt3d_CheckCollisionPointTriangle(tMX, tMY, item 1 of sTri, item 2 of sTri, item 3 of sTri, item 4 of sTri, \
            item 5 of sTri, item 6 of sTri) then
         put true into sTriUp
         put item 1 of sTri - tMX into sOffX   -- the first corner is the handle
         put item 2 of sTri - tMY into sOffY
      end if
   end if
   if xt3d_IsMouseButtonReleased(kLeft) then
      if sRecUp then
         put false into sRecUp
      else if sCircUp then
         put false into sCircUp
      else if sTriUp then
         put false into sTriUp
      end if
   end if
   if sRecUp then
      put tMX + sOffX into sRecX
      put tMY + sOffY into sRecY
   end if
   put xt3d_GetCollisionRec(340, 115, 110, 110, sRecX, sRecY, 100, 100) into tCol
   put item 3 of tCol = 100 and item 4 of tCol = 100 into sRecIn
   if sCircUp then
      put tMX + sOffX into sCircX
      put tMY + sOffY into sCircY
   end if
   put sqrt((sCircX - 205) ^ 2 + (sCircY - 170) ^ 2) < 55 - 50 into sCircIn
   if sTriUp then
      put item 3 of sTri - item 1 of sTri into tD2X
      put item 4 of sTri - item 2 of sTri into tD2Y
      put item 5 of sTri - item 1 of sTri into tD3X
      put item 6 of sTri - item 2 of sTri into tD3Y
      put tMX + sOffX into item 1 of sTri
      put tMY + sOffY into item 2 of sTri
      put item 1 of sTri + tD2X into item 3 of sTri
      put item 2 of sTri + tD2Y into item 4 of sTri
      put item 1 of sTri + tD3X into item 5 of sTri
      put item 2 of sTri + tD3Y into item 6 of sTri
   end if
   put "600,115,540,222,660,222" into tArea
   -- (the C tests v1, v2 and v2 again, not v3: kept as it is)
   put xtExInTri(item 1 of sTri, item 2 of sTri, tArea) and xtExInTri(item 3 of sTri, item 4 of sTri, tArea) \
         and xtExInTri(item 3 of sTri, item 4 of sTri, tArea) into sTriIn
end xtExUpdate

function xtExInTri pX, pY, pT
   return xt3d_CheckCollisionPointTriangle(pX, pY, item 1 of pT, item 2 of pT, item 3 of pT, item 4 of pT, item 5 of pT, item 6 of pT)
end xtExInTri

-- green when it fits, red when not
function xtExFit pIn
   if pIn then return "0,228,48,255"
   return "230,41,55,255"
end xtExFit

on xtExDraw
   local tC
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   put xtExFit(sRecIn) into tC
   xt3d_DrawRectangleLinesEx 340, 115, 110, 110, 2, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
   put xtExFit(sCircIn) into tC
   xt3d_DrawCircleLinesEx 205, 170, 55, 2, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
   put xtExFit(sTriIn) into tC
   xt3d_DrawTriangleLinesEx 600, 115, 540, 222, 660, 222, 2, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
   -- the one being dragged is drawn last, on top
   if not sTriUp then xtExDrawTri
   if not sCircUp then xt3d_DrawCircleV sCircX, sCircY, 50, 0,121,241,255   -- BLUE
   if not sRecUp then xt3d_DrawRectangleRec sRecX, sRecY, 100, 100, 255,161,0,255   -- ORANGE
   if sTriUp then xtExDrawTri
   if sCircUp then xt3d_DrawCircleV sCircX, sCircY, 50, 0,121,241,255
   if sRecUp then xt3d_DrawRectangleRec sRecX, sRecY, 100, 100, 255,161,0,255
   xt3d_DrawText "Use mouse to drag and drop the objects into the right spot!", 10, 10, 20, 130,130,130,255   -- GRAY
end xtExDraw

command xtExDrawTri
   xt3d_DrawTriangle item 1 of sTri, item 2 of sTri, item 3 of sTri, item 4 of sTri, item 5 of sTri, item 6 of sTri, \
         135,60,190,255   -- VIOLET
end xtExDrawTri

on xtExFree
end xtExFree
