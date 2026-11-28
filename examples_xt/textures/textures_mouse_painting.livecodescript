script "textures_mouse_painting"
-- ===========================================================================================
-- textures_mouse_painting: our xTalk version of the raylib example "textures_mouse_painting" (textures/textures_mouse_painting.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: painting with the mouse into a render texture: 23 colours, brush size on the wheel, save to a PNG.
-- Keys: left drag paints, right drag erases, wheel = brush size, Left/Right = colour, C clears, S (or SAVE!) saves.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_mouse_painting
--
-- Original example: raylib [textures] example "textures_mouse_painting"
--   Copyright (c) 2019-2025 Chris Dill (@MysteriousSpace) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures mouse painting - Esc in the raylib window ends it"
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

constant kColors = 23
constant kLeft = 0    -- MOUSE_BUTTON_LEFT
constant kRight = 1   -- MOUSE_BUTTON_RIGHT
constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeyC = 67
constant kKeyS = 83
constant kGestureDrag = 8

local sColorA, sSelected, sPrev, sHover, sBrush, sErasing, sSaveHover, sSaveShown, sSaveCount
local sTarget, sTexture, sMX, sMY

on xtExSetup
   local i, tList
   xt3d_InitWindow 800, 450, "raylib [textures] example - mouse painting (xTalk)"
   xt3d_ClearWindowState 128
   -- RAYWHITE YELLOW GOLD ORANGE PINK RED MAROON GREEN LIME DARKGREEN SKYBLUE BLUE DARKBLUE PURPLE VIOLET
   -- DARKPURPLE BEIGE BROWN DARKBROWN LIGHTGRAY GRAY DARKGRAY BLACK
   put "245,245,245|253,249,0|255,203,0|255,161,0|255,109,194|230,41,55|190,33,55|0,228,48|0,158,47|" & \
         "0,117,44|102,191,255|0,121,241|0,82,172|200,122,255|135,60,190|112,31,126|211,176,131|" & \
         "127,106,79|76,63,47|200,200,200|130,130,130|80,80,80|0,0,0" into tList
   set the itemDelimiter to "|"
   repeat with i = 0 to kColors - 1
      put item i + 1 of tList & ",255" into sColorA[i]
   end repeat
   set the itemDelimiter to ","
   put 0 into sSelected
   put 0 into sPrev
   put 20 into sBrush
   put false into sErasing
   put false into sSaveShown
   put 0 into sSaveCount
   put xt3d_LoadRenderTexture(800, 450) into sTarget
   put xt3d_RenderTextureGetTexture(sTarget) into sTexture
   xtExClearCanvas
end xtExSetup

command xtExClearCanvas
   xt3d_BeginTextureMode sTarget
   xt3d_ClearBackground 245,245,245,255   -- colour 0, RAYWHITE
   xt3d_EndTextureMode
end xtExClearCanvas

-- a dab of colour pC at the mouse, into the picture (not over the colour bar)
command xtExDab pC
   if sMY <= 50 then exit xtExDab
   xt3d_BeginTextureMode sTarget
   xt3d_DrawCircle trunc(sMX), trunc(sMY), sBrush, item 1 of pC, item 2 of pC, item 3 of pC, item 4 of pC
   xt3d_EndTextureMode
end xtExDab

on xtExUpdate
   local i
   put xt3d_GetMouseX() into sMX
   put xt3d_GetMouseY() into sMY
   if xt3d_IsKeyPressed(kKeyRight) then
      add 1 to sSelected
   else if xt3d_IsKeyPressed(kKeyLeft) then
      subtract 1 from sSelected
   end if
   put max(0, min(kColors - 1, sSelected)) into sSelected

   put -1 into sHover   -- the colour squares: 30 x 30 at x = 10 + 32*i, y = 10
   repeat with i = 0 to kColors - 1
      if xt3d_CheckCollisionPointRec(sMX, sMY, 10 + 32 * i, 10, 30, 30) then
         put i into sHover
         exit repeat
      end if
   end repeat
   if sHover >= 0 and xt3d_IsMouseButtonPressed(kLeft) then
      put sHover into sSelected
      put sSelected into sPrev
   end if

   put max(2, min(50, sBrush + xt3d_GetMouseWheelMove() * 5)) into sBrush
   if xt3d_IsKeyPressed(kKeyC) then xtExClearCanvas
   if xt3d_IsMouseButtonDown(kLeft) or xt3d_IsGestureDetected(kGestureDrag) then xtExDab sColorA[sSelected]

   if xt3d_IsMouseButtonDown(kRight) then   -- the eraser: paints colour 0
      if not sErasing then
         put sSelected into sPrev
         put 0 into sSelected
      end if
      put true into sErasing
      xtExDab sColorA[0]
   else if xt3d_IsMouseButtonReleased(kRight) and sErasing then
      put sPrev into sSelected
      put false into sErasing
   end if

   put xt3d_CheckCollisionPointRec(sMX, sMY, 750, 10, 40, 30) into sSaveHover
   if (sSaveHover and xt3d_IsMouseButtonReleased(kLeft)) or xt3d_IsKeyPressed(kKeyS) then
      -- saved beside this stack's file, right way up
      get xt3d_RenderTextureExport(sTarget, xtExFolder() & "my_amazing_texture_painting.png")
      put true into sSaveShown
   end if
   if sSaveShown then
      add 1 to sSaveCount
      if sSaveCount > 240 then
         put false into sSaveShown
         put 0 into sSaveCount
      end if
   end if
end xtExUpdate

function xtExFolder
   local tPath
   put the effective filename of me into tPath
   set the itemDelimiter to "/"
   delete item -1 of tPath
   if tPath is empty then return empty
   return tPath & "/"
end xtExFolder

on xtExDraw
   local i, tC, tFrame
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawTextureRec sTexture, 0, 0, 800, -450, 0, 0, 255,255,255,255   -- the picture, upright
   if sMY > 50 then
      if xt3d_IsMouseButtonDown(kRight) then
         xt3d_DrawCircleLines trunc(sMX), trunc(sMY), sBrush, 130,130,130,255   -- GRAY
      else
         put sColorA[sSelected] into tC
         xt3d_DrawCircle xt3d_GetMouseX(), xt3d_GetMouseY(), sBrush, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
      end if
   end if
   xt3d_DrawRectangle 0, 0, xt3d_GetScreenWidth(), 50, 245,245,245,255
   xt3d_DrawLine 0, 50, xt3d_GetScreenWidth(), 50, 200,200,200,255   -- LIGHTGRAY
   repeat with i = 0 to kColors - 1
      put sColorA[i] into tC
      xt3d_DrawRectangleRec 10 + 32 * i, 10, 30, 30, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
   end repeat
   xt3d_DrawRectangleLines 10, 10, 30, 30, 200,200,200,255
   if sHover >= 0 then xt3d_DrawRectangleRec 10 + 32 * sHover, 10, 30, 30, 255,255,255,153   -- Fade(WHITE, 0.6)
   xt3d_DrawRectangleLinesEx 10 + 32 * sSelected - 2, 8, 34, 34, 2, 0,0,0,255   -- BLACK
   if sSaveHover then
      xt3d_DrawRectangleLinesEx 750, 10, 40, 30, 2, 230,41,55,255   -- RED
      xt3d_DrawText "SAVE!", 755, 20, 10, 230,41,55,255
   else
      xt3d_DrawRectangleLinesEx 750, 10, 40, 30, 2, 0,0,0,255
      xt3d_DrawText "SAVE!", 755, 20, 10, 0,0,0,255
   end if
   if sSaveShown then
      xt3d_DrawRectangle 0, 0, xt3d_GetScreenWidth(), xt3d_GetScreenHeight(), 245,245,245,204   -- Fade(RAYWHITE, 0.8)
      xt3d_DrawRectangle 0, 150, xt3d_GetScreenWidth(), 80, 0,0,0,255
      xt3d_DrawText "IMAGE SAVED!", 150, 180, 20, 245,245,245,255
   end if
end xtExDraw

on xtExFree
   if sTarget > 0 then xt3d_UnloadRenderTexture sTarget
   put 0 into sTarget
end xtExFree
