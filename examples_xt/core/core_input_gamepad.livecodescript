script "core_input_gamepad"
-- ===========================================================================================
-- core_input_gamepad: our xTalk version of the raylib example "core_input_gamepad" (core/core_input_gamepad.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a gamepad drawn live: sticks, triggers, d-pad and buttons light up as they are used; an Xbox or PlayStation picture when the pad's name says so, a plain pad otherwise; every axis listed, and a VIBRATE button.
-- Keys: Left/Right pick the gamepad (0, 1, 2...); click VIBRATE to shake it; the gamepad's own sticks and buttons. Needs a real gamepad plugged in (without one it says NOT DETECTED over the Xbox picture).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_input_gamepad
--
-- Original example: raylib [core] example "core_input_gamepad"
--   Copyright (c) 2013-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core input gamepad - Esc in the raylib window ends it"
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

constant kStickDead = 0.1      -- leftStickDeadzoneX/Y, rightStickDeadzoneX/Y
constant kTriggerDead = -0.9   -- left/rightTriggerDeadzone
constant kKeyLeft = 263
constant kKeyRight = 262

local sPs3Pad, sXboxPad, sPad, sVibrate

on xtExSetup
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [core] example - input gamepad (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadTexture(xtExResource("ps3.png")) into sPs3Pad
   put xt3d_LoadTexture(xtExResource("xbox.png")) into sXboxPad
   put 0 into sPad   -- which gamepad to show
   put "0,0,0,0" into sVibrate
end xtExSetup

on xtExUpdate
   local tMouse
   if xt3d_IsKeyPressed(kKeyLeft) and sPad > 0 then subtract 1 from sPad
   if xt3d_IsKeyPressed(kKeyRight) then add 1 to sPad
   put xt3d_GetMousePosition() into tMouse
   put 10, 70 + 20 * xt3d_GetGamepadAxisCount(sPad) + 20, 75, 24 into sVibrate
   if xt3d_IsMouseButtonPressed(0) then
      if xt3d_CheckCollisionPointRec(item 1 of tMouse, item 2 of tMouse, item 1 of sVibrate, item 2 of sVibrate, \
            item 3 of sVibrate, item 4 of sVibrate) then xt3d_SetGamepadVibration sPad, 1.0, 1.0, 1.0
   end if
end xtExUpdate

-- GAMEPAD_BUTTON_ numbers: 1 left face up, 2 right, 3 down, 4 left; 5 right face up, 6 right, 7 down, 8 left;
-- 9 left trigger 1, 11 right trigger 1; 13 middle left, 14 middle, 15 middle right; 16 left thumb, 17 right thumb
function xtPadDown pButton
   return xt3d_IsGamepadButtonDown(sPad, pButton)
end xtPadDown

on xtExDraw
   local tName, tLow, tLX, tLY, tRX, tRY, tLT, tRT, tLeftCol, tRightCol, i, tPressed
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   if not xt3d_IsGamepadAvailable(sPad) then
      xt3d_DrawText format("GP%d: NOT DETECTED", sPad), 10, 10, 10, 130,130,130,255   -- GRAY
      xt3d_DrawTexture sXboxPad, 0, 0, 200,200,200,255   -- LIGHTGRAY
      exit xtExDraw
   end if
   put xt3d_GetGamepadName(sPad) into tName
   xt3d_DrawText format("GP%d: %s", sPad, tName), 10, 10, 10, 0,0,0,255   -- BLACK

   -- the axes, with the dead zones
   put xt3d_GetGamepadAxisMovement(sPad, 0) into tLX
   put xt3d_GetGamepadAxisMovement(sPad, 1) into tLY
   put xt3d_GetGamepadAxisMovement(sPad, 2) into tRX
   put xt3d_GetGamepadAxisMovement(sPad, 3) into tRY
   put xt3d_GetGamepadAxisMovement(sPad, 4) into tLT
   put xt3d_GetGamepadAxisMovement(sPad, 5) into tRT
   if abs(tLX) < kStickDead then put 0 into tLX
   if abs(tLY) < kStickDead then put 0 into tLY
   if abs(tRX) < kStickDead then put 0 into tRX
   if abs(tRY) < kStickDead then put 0 into tRY
   if tLT < kTriggerDead then put -1 into tLT
   if tRT < kTriggerDead then put -1 into tRT

   put "0,0,0,255" into tLeftCol   -- BLACK, RED while the stick is pressed in
   if xtPadDown(16) then put "230,41,55,255" into tLeftCol
   put "0,0,0,255" into tRightCol
   if xtPadDown(17) then put "230,41,55,255" into tRightCol

   put toLower(tName) into tLow
   if tLow contains "xbox" or tLow contains "x-box" then
      xt3d_DrawTexture sXboxPad, 0, 0, 80,80,80,255   -- DARKGRAY
      if xtPadDown(14) then xt3d_DrawCircle 394, 89, 19, 230,41,55,255   -- xbox home
      if xtPadDown(15) then xt3d_DrawCircle 436, 150, 9, 230,41,55,255
      if xtPadDown(13) then xt3d_DrawCircle 352, 150, 9, 230,41,55,255
      if xtPadDown(8) then xt3d_DrawCircle 501, 151, 15, 0,121,241,255   -- BLUE
      if xtPadDown(7) then xt3d_DrawCircle 536, 187, 15, 0,158,47,255   -- LIME
      if xtPadDown(6) then xt3d_DrawCircle 572, 151, 15, 190,33,55,255   -- MAROON
      if xtPadDown(5) then xt3d_DrawCircle 536, 115, 15, 255,203,0,255   -- GOLD
      -- d-pad
      xt3d_DrawRectangle 317, 202, 19, 71, 0,0,0,255
      xt3d_DrawRectangle 293, 228, 69, 19, 0,0,0,255
      if xtPadDown(1) then xt3d_DrawRectangle 317, 202, 19, 26, 230,41,55,255
      if xtPadDown(3) then xt3d_DrawRectangle 317, 202 + 45, 19, 26, 230,41,55,255
      if xtPadDown(4) then xt3d_DrawRectangle 292, 228, 25, 19, 230,41,55,255
      if xtPadDown(2) then xt3d_DrawRectangle 292 + 44, 228, 26, 19, 230,41,55,255
      -- back buttons
      if xtPadDown(9) then xt3d_DrawCircle 259, 61, 20, 230,41,55,255
      if xtPadDown(11) then xt3d_DrawCircle 536, 61, 20, 230,41,55,255
      -- sticks
      xt3d_DrawCircle 259, 152, 39, 0,0,0,255
      xt3d_DrawCircle 259, 152, 34, 200,200,200,255
      xt3d_DrawCircle 259 + trunc(tLX * 20), 152 + trunc(tLY * 20), 25, item 1 of tLeftCol, item 2 of tLeftCol, item 3 of tLeftCol, 255
      xt3d_DrawCircle 461, 237, 38, 0,0,0,255
      xt3d_DrawCircle 461, 237, 33, 200,200,200,255
      xt3d_DrawCircle 461 + trunc(tRX * 20), 237 + trunc(tRY * 20), 25, item 1 of tRightCol, item 2 of tRightCol, item 3 of tRightCol, 255
      -- triggers
      xt3d_DrawRectangle 170, 30, 15, 70, 130,130,130,255   -- GRAY
      xt3d_DrawRectangle 604, 30, 15, 70, 130,130,130,255
      xt3d_DrawRectangle 170, 30, 15, trunc(((1 + tLT) / 2) * 70), 230,41,55,255
      xt3d_DrawRectangle 604, 30, 15, trunc(((1 + tRT) / 2) * 70), 230,41,55,255
   else if tLow contains "playstation" or tLow contains "sony" then
      xt3d_DrawTexture sPs3Pad, 0, 0, 80,80,80,255
      if xtPadDown(14) then xt3d_DrawCircle 396, 222, 13, 230,41,55,255   -- ps
      if xtPadDown(13) then xt3d_DrawRectangle 328, 170, 32, 13, 230,41,55,255
      if xtPadDown(15) then xt3d_DrawTriangle 436, 168, 436, 185, 464, 177, 230,41,55,255
      if xtPadDown(5) then xt3d_DrawCircle 557, 144, 13, 0,158,47,255   -- LIME
      if xtPadDown(6) then xt3d_DrawCircle 586, 173, 13, 230,41,55,255
      if xtPadDown(7) then xt3d_DrawCircle 557, 203, 13, 135,60,190,255   -- VIOLET
      if xtPadDown(8) then xt3d_DrawCircle 527, 173, 13, 255,109,194,255   -- PINK
      xt3d_DrawRectangle 225, 132, 24, 84, 0,0,0,255
      xt3d_DrawRectangle 195, 161, 84, 25, 0,0,0,255
      if xtPadDown(1) then xt3d_DrawRectangle 225, 132, 24, 29, 230,41,55,255
      if xtPadDown(3) then xt3d_DrawRectangle 225, 132 + 54, 24, 30, 230,41,55,255
      if xtPadDown(4) then xt3d_DrawRectangle 195, 161, 30, 25, 230,41,55,255
      if xtPadDown(2) then xt3d_DrawRectangle 195 + 54, 161, 30, 25, 230,41,55,255
      if xtPadDown(9) then xt3d_DrawCircle 239, 82, 20, 230,41,55,255
      if xtPadDown(11) then xt3d_DrawCircle 557, 82, 20, 230,41,55,255
      xt3d_DrawCircle 319, 255, 35, 0,0,0,255
      xt3d_DrawCircle 319, 255, 31, 200,200,200,255
      xt3d_DrawCircle 319 + trunc(tLX * 20), 255 + trunc(tLY * 20), 25, item 1 of tLeftCol, item 2 of tLeftCol, item 3 of tLeftCol, 255
      xt3d_DrawCircle 475, 255, 35, 0,0,0,255
      xt3d_DrawCircle 475, 255, 31, 200,200,200,255
      xt3d_DrawCircle 475 + trunc(tRX * 20), 255 + trunc(tRY * 20), 25, item 1 of tRightCol, item 2 of tRightCol, item 3 of tRightCol, 255
      xt3d_DrawRectangle 169, 48, 15, 70, 130,130,130,255
      xt3d_DrawRectangle 611, 48, 15, 70, 130,130,130,255
      xt3d_DrawRectangle 169, 48, 15, trunc(((1 + tLT) / 2) * 70), 230,41,55,255
      xt3d_DrawRectangle 611, 48, 15, trunc(((1 + tRT) / 2) * 70), 230,41,55,255
   else
      -- any other pad: a plain one drawn with shapes
      xt3d_DrawRectangleRounded 175, 110, 460, 220, 0.3, 16, 80,80,80,255
      xt3d_DrawCircle 365, 170, 12, 245,245,245,255
      xt3d_DrawCircle 405, 170, 12, 245,245,245,255
      xt3d_DrawCircle 445, 170, 12, 245,245,245,255
      xt3d_DrawCircle 516, 191, 17, 245,245,245,255
      xt3d_DrawCircle 551, 227, 17, 245,245,245,255
      xt3d_DrawCircle 587, 191, 17, 245,245,245,255
      xt3d_DrawCircle 551, 155, 17, 245,245,245,255
      if xtPadDown(13) then xt3d_DrawCircle 365, 170, 10, 230,41,55,255
      if xtPadDown(14) then xt3d_DrawCircle 405, 170, 10, 0,228,48,255   -- GREEN
      if xtPadDown(15) then xt3d_DrawCircle 445, 170, 10, 0,121,241,255
      if xtPadDown(8) then xt3d_DrawCircle 516, 191, 15, 255,203,0,255
      if xtPadDown(7) then xt3d_DrawCircle 551, 227, 15, 0,121,241,255
      if xtPadDown(6) then xt3d_DrawCircle 587, 191, 15, 0,228,48,255
      if xtPadDown(5) then xt3d_DrawCircle 551, 155, 15, 230,41,55,255
      xt3d_DrawRectangle 245, 145, 28, 88, 245,245,245,255
      xt3d_DrawRectangle 215, 174, 88, 29, 245,245,245,255
      xt3d_DrawRectangle 247, 147, 24, 84, 0,0,0,255
      xt3d_DrawRectangle 217, 176, 84, 25, 0,0,0,255
      if xtPadDown(1) then xt3d_DrawRectangle 247, 147, 24, 29, 230,41,55,255
      if xtPadDown(3) then xt3d_DrawRectangle 247, 147 + 54, 24, 30, 230,41,55,255
      if xtPadDown(4) then xt3d_DrawRectangle 217, 176, 30, 25, 230,41,55,255
      if xtPadDown(2) then xt3d_DrawRectangle 217 + 54, 176, 30, 25, 230,41,55,255
      xt3d_DrawRectangleRounded 215, 98, 100, 10, 0.5, 16, 80,80,80,255
      xt3d_DrawRectangleRounded 495, 98, 100, 10, 0.5, 16, 80,80,80,255
      if xtPadDown(9) then xt3d_DrawRectangleRounded 215, 98, 100, 10, 0.5, 16, 230,41,55,255
      if xtPadDown(11) then xt3d_DrawRectangleRounded 495, 98, 100, 10, 0.5, 16, 230,41,55,255
      xt3d_DrawCircle 345, 260, 40, 0,0,0,255
      xt3d_DrawCircle 345, 260, 35, 200,200,200,255
      xt3d_DrawCircle 345 + trunc(tLX * 20), 260 + trunc(tLY * 20), 25, item 1 of tLeftCol, item 2 of tLeftCol, item 3 of tLeftCol, 255
      xt3d_DrawCircle 465, 260, 40, 0,0,0,255
      xt3d_DrawCircle 465, 260, 35, 200,200,200,255
      xt3d_DrawCircle 465 + trunc(tRX * 20), 260 + trunc(tRY * 20), 25, item 1 of tRightCol, item 2 of tRightCol, item 3 of tRightCol, 255
      xt3d_DrawRectangle 151, 110, 15, 70, 130,130,130,255
      xt3d_DrawRectangle 644, 110, 15, 70, 130,130,130,255
      xt3d_DrawRectangle 151, 110, 15, trunc(((1 + tLT) / 2) * 70), 230,41,55,255
      xt3d_DrawRectangle 644, 110, 15, trunc(((1 + tRT) / 2) * 70), 230,41,55,255
   end if

   xt3d_DrawText format("DETECTED AXIS [%i]:", xt3d_GetGamepadAxisCount(sPad)), 10, 50, 10, 190,33,55,255   -- MAROON
   repeat with i = 0 to xt3d_GetGamepadAxisCount(sPad) - 1
      xt3d_DrawText format("AXIS %i: %.02f", i, xt3d_GetGamepadAxisMovement(sPad, i)), 20, 70 + 20 * i, 10, 80,80,80,255
   end repeat

   -- the vibrate button
   xt3d_DrawRectangle item 1 of sVibrate, item 2 of sVibrate, item 3 of sVibrate, item 4 of sVibrate, 102,191,255,255   -- SKYBLUE
   xt3d_DrawText "VIBRATE", trunc(item 1 of sVibrate + 14), trunc(item 2 of sVibrate + 1), 10, 80,80,80,255

   put xt3d_GetGamepadButtonPressed() into tPressed
   if tPressed is not 0 then
      xt3d_DrawText format("DETECTED BUTTON: %i", tPressed), 10, 430, 10, 230,41,55,255
   else
      xt3d_DrawText "DETECTED BUTTON: NONE", 10, 430, 10, 130,130,130,255
   end if
end xtExDraw

on xtExFree
   if sPs3Pad > 0 then xt3d_UnloadTexture sPs3Pad
   if sXboxPad > 0 then xt3d_UnloadTexture sXboxPad
   put 0 into sPs3Pad
   put 0 into sXboxPad
end xtExFree

-------------------------------------------------------------------------- its files

-- a file of this example, as a path raylib can open: first resources/ beside it (the shader files, zlib like
-- raylib), else raylib's own examples folder in LIB_BIN (its pictures and models: some are CC-BY-NC or of unknown
-- licence, so they are not copied into this public repository). On Windows, when the file sits on \\wsl$\...
-- (or any \\server path), it is copied once into LiveCode's temporary folder first: LiveCode reads such paths,
-- the raylib DLL may not.
function xtExResource pRel
   local tFolder, tPath, tLocal, tCat
   put the effective filename of me into tFolder
   set the itemDelimiter to "/"
   delete item -1 of tFolder
   put item -1 of tFolder into tCat   -- core, shapes, shaders...
   put tFolder & "/resources/" & pRel into tPath
   if there is not a file tPath then
      -- a downloaded copy: raylib's own "examples" folder put in examples_xt/raylib_examples (see examples_xt/README)
      put item 1 to -2 of tFolder & "/raylib_examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if there is not a file tPath then
      -- examples_xt/<category> -> xt3D_Raylib_Livecode_Bridge -> projects/LIB_BIN/raylib/6.5-dev-master/examples
      put item 1 to -4 of tFolder & "/LIB_BIN/raylib/6.5-dev-master/examples/" & tCat & "/resources/" & pRel into tPath
   end if
   if the platform is not "Win32" or not (tPath begins with "//") then return tPath
   put specialFolderPath("temporary") & "/xt3d_examples/" & pRel into tLocal
   if there is not a file tLocal then
      xtExMakeFolders item 1 to -2 of tLocal
      put url ("binfile:" & tPath) into url ("binfile:" & tLocal)
   end if
   return tLocal
end xtExResource

command xtExMakeFolders pFolder
   local i, tSoFar
   set the itemDelimiter to "/"
   repeat with i = 1 to the number of items of pFolder
      put item 1 to i of pFolder into tSoFar
      if tSoFar is not empty and tSoFar is not "C:" and there is not a folder tSoFar then create folder tSoFar
   end repeat
end xtExMakeFolders
