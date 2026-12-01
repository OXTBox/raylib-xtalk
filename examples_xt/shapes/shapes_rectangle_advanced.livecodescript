script "shapes_rectangle_advanced"
-- ===========================================================================================
-- shapes_rectangle_advanced: our xTalk version of the raylib example "shapes_rectangle_advanced" (shapes/shapes_rectangle_advanced.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: five rectangles with a different rounding on the left and right ends and a colour fading across, built from rlgl triangles (corner fans + the middle) as raylib's DrawRectangleRoundedGradientH.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_rectangle_advanced
--
-- Original example: raylib [shapes] example "shapes_rectangle_advanced"
--   Copyright (c) 2024-2025 Everton Jr. (@evertonse) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes rectangle advanced - Esc in the raylib window ends it"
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

local sP      -- sP[k] = point k of raylib's diagram (P0..P11), "x,y"
local sCache  -- sCache[the rectangle's numbers] = its drawing: one line a colour, "r,g,b,a|x,y x,y ..."
local sOut    -- the drawing being built

on xtExSetup
   put empty into sCache
   xt3d_InitWindow 800, 450, "raylib [shapes] example - rectangle advanced (xTalk)"
   xt3d_ClearWindowState 128
end xtExSetup

on xtExUpdate
end xtExUpdate

on xtExDraw
   local w, h, x, y
   put xt3d_GetScreenWidth() / 2 into w
   put xt3d_GetScreenHeight() / 6 into h
   put xt3d_GetScreenWidth() / 2 - w / 2 into x
   put xt3d_GetScreenHeight() / 2 - 5 * (h / 2) into y
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xtRoundedGradientH x, y, w, h, 0.8, 0.8, 36, "0,121,241,255", "230,41,55,255"     -- BLUE, RED
   add h + 1 to y
   xtRoundedGradientH x, y, w, h, 0.5, 1, 36, "230,41,55,255", "255,109,194,255"     -- RED, PINK
   add h + 1 to y
   xtRoundedGradientH x, y, w, h, 1, 0.5, 36, "230,41,55,255", "0,121,241,255"       -- RED, BLUE
   add h + 1 to y
   xtRoundedGradientH x, y, w, h, 0, 1, 36, "0,121,241,255", "0,0,0,255"             -- BLUE, BLACK
   add h + 1 to y
   xtRoundedGradientH x, y, w, h, 1, 0, 36, "0,121,241,255", "255,109,194,255"       -- BLUE, PINK
end xtExDraw

-- the shape never changes, so it is worked out once: a colour starts a new line, vertices go after it
command xtColour c
   if sOut is not empty then put cr after sOut
   put c & "|" after sOut
end xtColour

command xtVert x, y
   put x & "," & y & " " after sOut
end xtVert

-- draw a worked-out shape: one rlColor4ub + one rlVertexList a line (a whole corner fan in one call)
command xtDrawCached pDrawing
   local tLine, c
   set the itemDelimiter to "|"
   xt3d_rlBegin 4   -- RL_TRIANGLES
   repeat for each line tLine in pDrawing
      put item 1 of tLine into c
      set the itemDelimiter to ","
      xt3d_rlColor4ub item 1 of c, item 2 of c, item 3 of c, item 4 of c
      set the itemDelimiter to "|"
      xt3d_rlVertexList 2, item 2 of tLine
   end repeat
   xt3d_rlEnd
end xtDrawCached

function xtP k
   return sP[k]
end xtP

-- raylib's DrawRectangleRoundedGradientH (its triangle path)
command xtRoundedGradientH rx, ry, rw, rh, pLeft, pRight, pSegs, pL, pR
   local tSize, rl, rr, tStep, k, tCol, tRad, a, i, cx, cy, tKey
   put rx & "," & ry & "," & rw & "," & rh & "," & pLeft & "," & pRight & "," & pSegs & "," & pL & "," & pR into tKey
   if sCache[tKey] is not empty then
      xtDrawCached sCache[tKey]
      exit xtRoundedGradientH
   end if
   if (pLeft <= 0 and pRight <= 0) or rw < 1 or rh < 1 then
      xt3d_DrawRectangleGradientEx rx, ry, rw, rh, item 1 of pL, item 2 of pL, item 3 of pL, item 4 of pL, \
            item 1 of pL, item 2 of pL, item 3 of pL, item 4 of pL, item 1 of pR, item 2 of pR, item 3 of pR, item 4 of pR, \
            item 1 of pR, item 2 of pR, item 3 of pR, item 4 of pR
      exit xtRoundedGradientH
   end if
   put min(pLeft, 1) into pLeft
   put min(pRight, 1) into pRight
   put min(rw, rh) into tSize
   put max(0, tSize * pLeft / 2) into rl
   put max(0, tSize * pRight / 2) into rr
   if rr <= 0 and rl <= 0 then exit xtRoundedGradientH
   put 90 / pSegs into tStep
   put (rx + rl) & "," & ry into sP[0]
   put (rx + rw - rr) & "," & ry into sP[1]
   put (rx + rw) & "," & (ry + rr) into sP[2]
   put (rx + rw) & "," & (ry + rh - rr) into sP[3]
   put (rx + rw - rr) & "," & (ry + rh) into sP[4]
   put (rx + rl) & "," & (ry + rh) into sP[5]
   put rx & "," & (ry + rh - rl) into sP[6]
   put rx & "," & (ry + rl) into sP[7]
   put (rx + rl) & "," & (ry + rl) into sP[8]
   put (rx + rw - rr) & "," & (ry + rr) into sP[9]
   put (rx + rw - rr) & "," & (ry + rh - rr) into sP[10]
   put (rx + rl) & "," & (ry + rh - rl) into sP[11]
   put empty into sOut
   -- the four corners: fans around P8, P9, P10, P11 starting at 180, 270, 0, 90 degrees
   repeat with k = 0 to 3
      if k = 0 or k = 3 then
         put pL into tCol
         put rl into tRad
      else
         put pR into tCol
         put rr into tRad
      end if
      put item (k + 1) of "180,270,0,90" into a
      put item 1 of xtP(8 + k) into cx
      put item 2 of xtP(8 + k) into cy
      xtColour tCol
      repeat with i = 1 to pSegs
         xtVert cx, cy
         xtVert cx + cos((a + tStep) * pi / 180) * tRad, cy + sin((a + tStep) * pi / 180) * tRad
         xtVert cx + cos(a * pi / 180) * tRad, cy + sin(a * pi / 180) * tRad
         add tStep to a
      end repeat
   end repeat
   -- the five middle pieces: top, right, bottom, left, centre (two triangles each), colours as raylib's
   xtColour pL
   xtV 0
   xtV 8
   xtColour pR
   xtV 9
   xtV 1
   xtColour pL
   xtV 0
   xtColour pR
   xtV 9

   xtColour pR
   xtV 9
   xtV 10
   xtV 3
   xtV 2
   xtV 9
   xtV 3

   xtColour pL
   xtV 11
   xtV 5
   xtColour pR
   xtV 4
   xtV 10
   xtColour pL
   xtV 11
   xtColour pR
   xtV 4

   xtColour pL
   xtV 7
   xtV 6
   xtV 11
   xtV 8
   xtV 7
   xtV 11

   xtColour pL
   xtV 8
   xtV 11
   xtColour pR
   xtV 10
   xtV 9
   xtColour pL
   xtV 8
   xtColour pR
   xtV 10
   put sOut into sCache[tKey]
   xtDrawCached sOut
end xtRoundedGradientH

command xtV k
   xtVert item 1 of xtP(k), item 2 of xtP(k)
end xtV

on xtExFree
end xtExFree
