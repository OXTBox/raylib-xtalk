script "textures_cellular_automata"
-- ===========================================================================================
-- textures_cellular_automata: our xTalk version of the raylib example "textures_cellular_automata" (textures/textures_cellular_automata.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a one-dimensional cellular automaton (Wolfram's elementary rules) growing down the screen, four lines a frame; each new line is made in script and sent to the texture as bytes (UpdateTextureRec).
-- Keys: click a preset rule (top left) or a rule bit (top right) to change the rule.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_cellular_automata
--
-- Original example: raylib [textures] example "textures_cellular_automata"
--   Copyright (c) 2025 Jordi Santonja (@JordSant), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures cellular automata - Esc in the raylib window ends it"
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

constant kImageW = 800
constant kImageH = 400
constant kRuleX = 585
constant kRuleY = 10
constant kRuleSpacing = 15
constant kRuleGroupSpacing = 50
constant kRuleSize = 14
constant kRuleInner = 10
constant kPresetW = 42
constant kPresetH = 22
constant kLinesPerFrame = 4

local sTexture, sRule, sLine, sPresets, sPrev, sBlack, sWhite, sClear, sMouseCell

-- the picture starts again: all RAYWHITE but the top centre pixel, BLACK
on resetImage
   local tTop
   put sClear into tTop
   xt3d_UpdateTexture sTexture, tTop
   xt3d_UpdateTextureRec sTexture, kImageW div 2, 0, 1, 1, sBlack
   -- the state of the line above, one char a cell (1 = black)
   put empty into sPrev
   repeat kImageW times
      put "0" after sPrev
   end repeat
   put "1" into char kImageW div 2 + 1 of sPrev
   put 1 into sLine
end resetImage

on xtExSetup
   local tImage
   xt3d_InitWindow 800, 450, "raylib [textures] example - cellular automata (xTalk)"
   -- the texture that shows the automaton; raylib's C keeps an Image and reads and draws its pixels one
   -- by one (four bridge calls a pixel here); the cells live in script instead and each new line goes up as bytes
   put xt3d_GenImageColor(kImageW, kImageH, 245,245,245,255) into tImage   -- RAYWHITE
   put xt3d_LoadTextureFromImage(tImage) into sTexture
   put xt3d_LoadImageColors(tImage) into sClear   -- a whole white picture as bytes, to start again with
   xt3d_UnloadImage tImage
   put numToByte(0) & numToByte(0) & numToByte(0) & numToByte(255) into sBlack   -- BLACK, r,g,b,a
   put numToByte(245) & numToByte(245) & numToByte(245) & numToByte(255) into sWhite   -- RAYWHITE
   put "18,30,60,86,102,124,126,150,182,225" into sPresets   -- some interesting rules
   put 30 into sRule   -- the starting rule
   resetImage
end xtExSetup

-- the next line from the line above: each cell looks at the three above it (left 4, centre 2, right 1) and
-- the rule's bit of that number says black or white; the two edge cells are never computed (always white)
function computeLine pLine
   local tBit, tNext, tBytes, tV
   repeat with b = 0 to 7
      put ((sRule bitAnd (2 ^ b)) > 0) into tBit[b]
   end repeat
   put "0" into tNext
   put sWhite into tBytes
   repeat with i = 2 to kImageW - 1
      put 4 * char i - 1 of sPrev + 2 * char i of sPrev + char i + 1 of sPrev into tV
      if tBit[tV] then
         put "1" after tNext
         put sBlack after tBytes
      else
         put "0" after tNext
         put sWhite after tBytes
      end if
   end repeat
   put "0" after tNext
   put sWhite after tBytes
   put tNext into sPrev
   return tBytes
end computeLine

on xtExUpdate
   local tMouse, tMX, tMY, tCX, tCY, tBytes, tCount
   put xt3d_GetMousePosition() into tMouse
   put item 1 of tMouse into tMX
   put item 2 of tMouse into tMY
   put -1 into sMouseCell   -- -1 outside every button; 0-7 rule cells; 8 and up the presets
   repeat with i = 0 to 7
      put kRuleX - kRuleGroupSpacing * i + kRuleSpacing into tCX
      put kRuleY + kRuleSpacing into tCY
      if tMX >= tCX and tMX <= tCX + kRuleSize and tMY >= tCY and tMY <= tCY + kRuleSize then
         put i into sMouseCell
         exit repeat
      end if
   end repeat
   if sMouseCell < 0 then
      repeat with i = 0 to the number of items of sPresets - 1
         put 4 + (kPresetW + 2) * (i div 2) into tCX
         put 2 + (kPresetH + 2) * (i mod 2) into tCY
         if tMX >= tCX and tMX <= tCX + kPresetW and tMY >= tCY and tMY <= tCY + kPresetH then
            put i + 8 into sMouseCell
            exit repeat
         end if
      end repeat
   end if
   if xt3d_IsMouseButtonPressed(0) and sMouseCell >= 0 then   -- MOUSE_BUTTON_LEFT
      -- the rule changes by a preset or by flipping one bit
      if sMouseCell < 8 then
         put sRule bitXor (2 ^ sMouseCell) into sRule
      else
         put item sMouseCell - 7 of sPresets into sRule
      end if
      resetImage
   end if
   -- the next lines, sent to the texture together (4 lines, 800 pixels, 4 bytes a pixel)
   if sLine < kImageH then
      put 0 into tCount
      repeat with i = 0 to kLinesPerFrame - 1
         if sLine + i >= kImageH then exit repeat
         put computeLine(sLine + i) after tBytes
         add 1 to tCount
      end repeat
      xt3d_UpdateTextureRec sTexture, 0, sLine, kImageW, tCount, tBytes
      add kLinesPerFrame to sLine
   end if
end xtExUpdate

on xtExDraw
   local tX
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_DrawTexture sTexture, 0, 450 - kImageH, 255,255,255,255
   -- the presets
   repeat with i = 0 to the number of items of sPresets - 1
      xt3d_DrawText item i + 1 of sPresets, 8 + (kPresetW + 2) * (i div 2), 4 + (kPresetH + 2) * (i mod 2), 20, 130,130,130,255   -- GRAY
      xt3d_DrawRectangleLines 4 + (kPresetW + 2) * (i div 2), 2 + (kPresetH + 2) * (i mod 2), kPresetW, kPresetH, 0,121,241,255   -- BLUE
      if sMouseCell = i + 8 then
         xt3d_DrawRectangleLinesEx 2 + (kPresetW + 2) * (i div 2), (kPresetH + 2) * (i mod 2), kPresetW + 4, kPresetH + 4, 3, 230,41,55,255   -- RED
      end if
   end repeat
   -- the rule bits
   repeat with i = 0 to 7
      put kRuleX - kRuleGroupSpacing * i into tX
      -- the three input cells
      repeat with j = 0 to 2
         xt3d_DrawRectangleLines tX + kRuleSpacing * j, kRuleY, kRuleSize, kRuleSize, 130,130,130,255   -- GRAY
         if (i bitAnd (4 div (2 ^ j))) > 0 then
            xt3d_DrawRectangle tX + 2 + kRuleSpacing * j, kRuleY + 2, kRuleInner, kRuleInner, 0,0,0,255   -- BLACK
         end if
      end repeat
      -- the output cell
      xt3d_DrawRectangleLines tX + kRuleSpacing, kRuleY + kRuleSpacing, kRuleSize, kRuleSize, 0,121,241,255   -- BLUE
      if (sRule bitAnd (2 ^ i)) > 0 then
         xt3d_DrawRectangle tX + 2 + kRuleSpacing, kRuleY + 2 + kRuleSpacing, kRuleInner, kRuleInner, 0,0,0,255
      end if
      if sMouseCell = i then
         xt3d_DrawRectangleLinesEx tX + kRuleSpacing - 2, kRuleY + kRuleSpacing - 2, kRuleSize + 4, kRuleSize + 4, 3, 230,41,55,255   -- RED
      end if
   end repeat
   xt3d_DrawText "RULE: " & sRule, kRuleX + kRuleSpacing * 4, kRuleY + 1, 30, 130,130,130,255   -- GRAY
end xtExDraw

on xtExFree
   if sTexture > 0 then xt3d_UnloadTexture sTexture
   put 0 into sTexture
end xtExFree
