script "core_input_actions"
-- ===========================================================================================
-- core_input_actions: our xTalk version of the raylib example "core_input_actions" (core/core_input_actions.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: actions instead of keys: up/down/left/right/fire mapped to keys and gamepad buttons, two sets to swap.
-- Keys: WASD moves, Space puts the square back in the middle; Tab swaps to the arrow keys and back.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_input_actions
--
-- Original example: raylib [core] example "core_input_actions"
--   Copyright (c) 2025 Jett (@JettMonstersGoBoom), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core input actions - Esc in the raylib window ends it"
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

constant kKeyTab = 258

local sSet, sKeyA, sButtonA, sX, sY, sReleased
-- sKeyA[action] / sButtonA[action]: action = up, down, left, right, fire

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [core] example - input actions (xTalk)"
   xt3d_ClearWindowState 128
   put 0 into sSet
   xtExSetActions 0
   put 400 into sX
   put 200 into sY
end xtExSetup

-- the two sets: 0 = WASD and the left pad, 1 = arrow keys and the right buttons
command xtExSetActions pSet
   local tKeys, tButtons, tLine
   if pSet is 0 then
      put "up 87 1,down 83 3,left 65 4,right 68 2,fire 32 7" into tKeys   -- KEY_W/S/A/D/SPACE, LEFT_FACE_*, RIGHT_FACE_DOWN
   else
      put "up 265 5,down 264 7,left 263 8,right 262 6,fire 32 3" into tKeys   -- arrows/SPACE, RIGHT_FACE_*, LEFT_FACE_DOWN
   end if
   repeat for each item tLine in tKeys
      put word 2 of tLine into sKeyA[word 1 of tLine]
      put word 3 of tLine into sButtonA[word 1 of tLine]
   end repeat
end xtExSetActions

function xtExActionDown pAction
   return xt3d_IsKeyDown(sKeyA[pAction]) or xt3d_IsGamepadButtonDown(0, sButtonA[pAction])
end xtExActionDown

function xtExActionPressed pAction
   return xt3d_IsKeyPressed(sKeyA[pAction]) or xt3d_IsGamepadButtonPressed(0, sButtonA[pAction])
end xtExActionPressed

function xtExActionReleased pAction
   return xt3d_IsKeyReleased(sKeyA[pAction]) or xt3d_IsGamepadButtonReleased(0, sButtonA[pAction])
end xtExActionReleased

on xtExUpdate
   if xtExActionDown("up") then subtract 2 from sY
   if xtExActionDown("down") then add 2 to sY
   if xtExActionDown("left") then subtract 2 from sX
   if xtExActionDown("right") then add 2 to sX
   if xtExActionPressed("fire") then
      put (800 - 40) / 2 into sX
      put (450 - 40) / 2 into sY
   end if
   put xtExActionReleased("fire") into sReleased
   if xt3d_IsKeyPressed(kKeyTab) then
      put 1 - sSet into sSet
      xtExSetActions sSet
   end if
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 130,130,130,255   -- GRAY
   if sReleased then
      xt3d_DrawRectangleV sX, sY, 40, 40, 0,121,241,255   -- BLUE
   else
      xt3d_DrawRectangleV sX, sY, 40, 40, 230,41,55,255   -- RED
   end if
   if sSet is 0 then
      xt3d_DrawText "Current input set: WASD (default)", 10, 10, 20, 255,255,255,255   -- WHITE
   else
      xt3d_DrawText "Current input set: Arrow keys", 10, 10, 20, 255,255,255,255
   end if
   xt3d_DrawText "Use TAB key to toggles Actions keyset", 10, 50, 20, 0,228,48,255   -- GREEN
end xtExDraw

on xtExFree
end xtExFree
