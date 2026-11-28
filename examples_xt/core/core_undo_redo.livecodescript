script "core_undo_redo"
-- ===========================================================================================
-- core_undo_redo: our xTalk version of the raylib example "core_undo_redo" (core/core_undo_redo.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a ring buffer of 26 undo states: move and recolour a square, step back and forward through its history.
-- Keys: arrows = move, Space = new colour, Ctrl+Z = undo, Ctrl+Y = redo.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_undo_redo
--
-- Original example: raylib [core] example "core_undo_redo"
--   Copyright (c) 2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core undo redo - Esc in the raylib window ends it"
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

constant kMaxStates = 26, kCell = 24, kCellsX = 30, kCellsY = 13
constant kGridX = 40, kGridY = 60, kInfoX = 110, kInfoY = 400
local sPlayer   -- x,y,r,g,b (the C compares the whole struct: here the whole line)
local sStates   -- sStates[0..25], a ring like the C's array
local sCurrent, sFirst, sLast, sFrames

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - undo redo (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put 0 into sCurrent
   put 0 into sFirst
   put 0 into sLast
   put 0 into sFrames
   put "10,10,230,41,55" into sPlayer   -- cell 10,10, RED
   repeat with i = 0 to kMaxStates - 1
      put sPlayer into sStates[i]
   end repeat
end xtExSetup

on xtExUpdate
   local tX, tY, tNext
   put item 1 of sPlayer into tX
   put item 2 of sPlayer into tY
   if xt3d_IsKeyPressed(262) then   -- KEY_RIGHT
      add 1 to tX
   else if xt3d_IsKeyPressed(263) then   -- KEY_LEFT
      subtract 1 from tX
   else if xt3d_IsKeyPressed(265) then   -- KEY_UP
      subtract 1 from tY
   else if xt3d_IsKeyPressed(264) then   -- KEY_DOWN
      add 1 to tY
   end if
   put max(0, min(kCellsX - 1, tX)) into item 1 of sPlayer
   put max(0, min(kCellsY - 1, tY)) into item 2 of sPlayer

   if xt3d_IsKeyPressed(32) then   -- KEY_SPACE
      put xt3d_GetRandomValue(20, 255) into item 3 of sPlayer
      put xt3d_GetRandomValue(20, 220) into item 4 of sPlayer
      put xt3d_GetRandomValue(20, 240) into item 5 of sPlayer
   end if

   -- every 2 frames: a changed player is a new state
   add 1 to sFrames
   if sFrames >= 2 then
      if sStates[sCurrent] is not sPlayer then
         add 1 to sCurrent
         if sCurrent >= kMaxStates then put 0 into sCurrent
         if sCurrent = sFirst then add 1 to sFirst
         if sFirst >= kMaxStates then put 0 into sFirst
         put sPlayer into sStates[sCurrent]
         put sCurrent into sLast
      end if
      put 0 into sFrames
   end if

   if xt3d_IsKeyDown(341) and xt3d_IsKeyPressed(90) then   -- KEY_LEFT_CONTROL + Z: undo
      if sCurrent <> sFirst then
         subtract 1 from sCurrent
         if sCurrent < 0 then put kMaxStates - 1 into sCurrent
         put sStates[sCurrent] into sPlayer
      end if
   end if

   if xt3d_IsKeyDown(341) and xt3d_IsKeyPressed(89) then   -- KEY_LEFT_CONTROL + Y: redo
      if sCurrent <> sLast then
         put sCurrent + 1 into tNext
         if tNext >= kMaxStates then put 0 into tNext
         if tNext <> sFirst then
            put tNext into sCurrent
            put sStates[sCurrent] into sPlayer
         end if
      end if
   end if
end xtExUpdate

-- a grid cell of an earlier state, light grey
on xtExTrail pFrom, pTo
   repeat with i = pFrom to pTo
      xt3d_DrawRectangle kGridX + item 1 of sStates[i] * kCell, kGridY + item 2 of sStates[i] * kCell, \
            kCell, kCell, 200,200,200,255   -- LIGHTGRAY
   end repeat
end xtExTrail

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawText "[ARROWS] MOVE PLAYER - [SPACE] CHANGE PLAYER COLOR", 40, 20, 20, 80,80,80,255   -- DARKGRAY

   -- the trail of earlier states (the C's three cases)
   if sLast > sFirst then
      xtExTrail sFirst, sCurrent - 1
   else if sFirst > sLast then
      if sCurrent < kMaxStates and sCurrent > sLast then
         xtExTrail sFirst, sCurrent - 1
      else
         xtExTrail sFirst, kMaxStates - 1
         xtExTrail 0, sCurrent - 1
      end if
   end if

   repeat with y = 0 to kCellsY
      xt3d_DrawLine kGridX, kGridY + y * kCell, kGridX + kCellsX * kCell, kGridY + y * kCell, 130,130,130,255   -- GRAY
   end repeat
   repeat with x = 0 to kCellsX
      xt3d_DrawLine kGridX + x * kCell, kGridY, kGridX + x * kCell, kGridY + kCellsY * kCell, 130,130,130,255
   end repeat

   xt3d_DrawRectangle kGridX + item 1 of sPlayer * kCell, kGridY + item 2 of sPlayer * kCell, kCell + 1, kCell + 1, \
         item 3 of sPlayer, item 4 of sPlayer, item 5 of sPlayer, 255

   xt3d_DrawText "UNDO STATES:", kInfoX - 85, kInfoY + 9, 10, 80,80,80,255
   xtExDrawUndoBuffer 24
end xtExDraw

-- slots pFrom..pTo of the undo bar in one colour with an outline
on xtExSlots pFrom, pTo, pSize, pFill, pLine
   repeat with i = pFrom to pTo
      xt3d_DrawRectangle kInfoX + pSize * i, kInfoY, pSize, pSize, item 1 of pFill, item 2 of pFill, item 3 of pFill, 255
      xt3d_DrawRectangleLines kInfoX + pSize * i, kInfoY, pSize, pSize, item 1 of pLine, item 2 of pLine, item 3 of pLine, 255
   end repeat
end xtExSlots

on xtExDrawUndoBuffer pSize
   xt3d_DrawRectangle kInfoX + 8 + pSize * sCurrent, kInfoY - 10, 8, 8, 230,41,55,255   -- RED: current
   xt3d_DrawRectangleLines kInfoX + 2 + pSize * sFirst, kInfoY + 27, 8, 8, 0,0,0,255   -- first
   xt3d_DrawRectangle kInfoX + 14 + pSize * sLast, kInfoY + 27, 8, 8, 0,0,0,255   -- last

   xtExSlots 0, kMaxStates - 1, pSize, "200,200,200", "130,130,130"   -- LIGHTGRAY / GRAY
   if sFirst <= sLast then   -- states kept: SKYBLUE / BLUE
      xtExSlots sFirst, sLast, pSize, "102,191,255", "0,121,241"
   else
      xtExSlots sFirst, kMaxStates - 1, pSize, "102,191,255", "0,121,241"
      xtExSlots 0, sLast, pSize, "102,191,255", "0,121,241"
   end if
   if sFirst < sCurrent then   -- states behind the current one: GREEN / LIME
      xtExSlots sFirst, sCurrent - 1, pSize, "0,228,48", "0,158,47"
   else if sCurrent < sFirst then
      xtExSlots sFirst, kMaxStates - 1, pSize, "0,228,48", "0,158,47"
      xtExSlots 0, sCurrent - 1, pSize, "0,228,48", "0,158,47"
   end if
   xtExSlots sCurrent, sCurrent, pSize, "255,203,0", "255,161,0"   -- GOLD / ORANGE
end xtExDrawUndoBuffer

on xtExFree
end xtExFree
