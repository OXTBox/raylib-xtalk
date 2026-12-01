script "textures_screen_buffer"
-- ===========================================================================================
-- textures_screen_buffer: our xTalk version of the raylib example "textures_screen_buffer" (textures/textures_screen_buffer.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a fire made pixel by pixel: a buffer of colour numbers (0-255) where every warm pixel rises a row, drifts and cools; each frame the buffer becomes palette colours, as bytes, and goes up into one texture (UpdateTexture).
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_screen_buffer
--
-- Original example: raylib [textures] example "textures_screen_buffer"
--   Copyright (c) 2025 Agnis Aldiņš (@nezvers), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures screen buffer - Esc in the raylib window ends it"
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

constant kMaxColors = 256
constant kScale = 2

local sTexScreen, sW, sH, sPal, sRoot, sRow, sTop, sBlackRow

on xtExSetup
   local tImage, tT, tC
   xt3d_InitWindow 800, 450, "raylib [textures] example - screen buffer (xTalk)"
   put 800 div kScale into sW
   put 450 div kScale into sH
   -- the screen image (black) and its texture
   put xt3d_GenImageColor(sW, sH, 0,0,0,255) into tImage   -- BLACK
   put xt3d_LoadTextureFromImage(tImage) into sTexScreen
   xt3d_UnloadImage tImage
   -- the flame palette: hue, saturation and value grow with the colour number; each kept as its 4 bytes
   repeat with i = 0 to kMaxColors - 1
      put i / (kMaxColors - 1) into tT
      put xt3d_ColorFromHSV(250 + 150 * tT * tT, tT, tT) into tC
      put numToByte(item 1 of tC) & numToByte(item 2 of tC) & numToByte(item 3 of tC) & numToByte(item 4 of tC) into sPal[i]
   end repeat
   repeat sW times
      put sPal[0] after sBlackRow
   end repeat
   -- the flame root (the bottom row)
   repeat with x = 0 to sW - 1
      put 0 into sRoot[x]
   end repeat
   -- the colour-number buffer, one array a row (sRow[y][x]); only pixels above 0 are kept: raylib's C walks
   -- all 400 x 225 of them every frame, too many steps for a script, and most are 0 (black)
   put empty into sRow
   put sH - 1 into sTop   -- no row above this one holds anything
end xtExSetup

on xtExUpdate
   local tFlame, tR, tC, tMoveX, tNewX, tDecay, tNewTop, tBytes, tRow, tKeys, tNext
   -- the flame root grows (GetRandomValue(0, 2): xTalk's random here, not a bridge call a pixel)
   repeat with x = 2 to sW - 1
      put sRoot[x] + random(3) - 1 into tFlame
      if tFlame > 255 then put 255 into tFlame
      put tFlame into sRoot[x]
   end repeat
   -- the root becomes the buffer's bottom row
   put empty into tR
   repeat with x = 0 to sW - 1
      if sRoot[x] > 0 then put sRoot[x] into tR[x]
   end repeat
   put tR into sRow[sH - 1]
   -- the top row is cleared: nothing can rise above it
   delete variable sRow[0]
   -- every warm pixel moves a row up, drifts -1, 0 or +1 and cools by 0 to 3 (rows above sTop are empty);
   -- top row first, so a pixel that moved is not moved again
   put sH - 1 into tNewTop
   repeat with y = max(1, sTop) to sH - 1
      put sRow[y] into tR
      delete variable sRow[y]
      repeat for each key x in tR
         put random(3) - 2 into tMoveX
         put x + tMoveX into tNewX
         if tNewX > 0 and tNewX < sW then
            put tR[x] into tC
            put random(4) - 1 into tDecay
            if tDecay < tC then
               subtract tDecay from tC
               put tC into sRow[y - 1][tNewX]
               if y - 1 < tNewTop then
                  put y - 1 into tNewTop
               end if
            else
               delete variable sRow[y - 1][tNewX]   -- cooled to 0 (black)
            end if
         end if
      end repeat
   end repeat
   put tNewTop into sTop
   -- the screen from the buffer: each colour number becomes its palette colour, 4 bytes, rows from the top.
   -- raylib's C draws every pixel into an image (ImageDrawPixel) and sends image.data; here the bytes are made
   -- straight away: a run of black pixels is cut from a ready-made black row
   put sBlackRow into tBytes   -- row 0 is never drawn (black)
   repeat with y = 1 to sH - 1
      if y < sTop or sRow[y] is not an array then
         put sBlackRow after tBytes
         next repeat
      end if
      put sRow[y] into tR
      put the keys of tR into tKeys
      sort lines of tKeys numeric
      put 0 into tNext
      put empty into tRow
      repeat for each line x in tKeys
         if x > tNext then put byte 1 to (x - tNext) * 4 of sBlackRow after tRow
         put sPal[tR[x]] after tRow
         put x + 1 into tNext
      end repeat
      if tNext < sW then put byte 1 to (sW - tNext) * 4 of sBlackRow after tRow
      put tRow after tBytes
   end repeat
   xt3d_UpdateTexture sTexScreen, tBytes
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawTextureEx sTexScreen, 0, 0, 0, 2, 255,255,255,255
end xtExDraw

on xtExFree
   if sTexScreen > 0 then xt3d_UnloadTexture sTexScreen
   put 0 into sTexScreen
   put empty into sRow
   put empty into sRoot
end xtExFree
