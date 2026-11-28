script "textures_tiled_drawing"
-- ===========================================================================================
-- textures_tiled_drawing: our xTalk version of the raylib example "textures_tiled_drawing" (textures/textures_tiled_drawing.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a pattern tiled over the window, scaled and turned (DrawTextureTiled written in xTalk); pick the pattern and the colour on the left.
-- Keys: left click a pattern or a colour, Up/Down scale, Left/Right turn, Space resets. The window can be resized.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_tiled_drawing
--
-- Original example: raylib [textures] example "textures_tiled_drawing"
--   Copyright (c) 2020-2025 Vlad Adrian (@demizdor) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures tiled drawing - Esc in the raylib window ends it"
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

constant kOptW = 220
constant kMargin = 8
constant kColSize = 16

local sTex, sPat, sCols, sColRec, sActivePat, sActiveCol, sScale, sRotation

on xtExSetup
   local i, x, y
   xt3d_SetConfigFlags 4   -- FLAG_WINDOW_RESIZABLE
   xt3d_InitWindow 800, 450, "raylib [textures] example - tiled drawing (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadTexture(xtExResource("patterns.png")) into sTex
   xt3d_SetTextureFilter sTex, 1   -- TEXTURE_FILTER_BILINEAR
   -- the six patterns in the picture: x,y,width,height
   put "3,3,66,66" & cr & "75,3,100,100" & cr & "3,75,66,66" & cr & "7,156,50,50" & cr & "85,106,90,45" & cr & "75,154,100,60" into sPat
   -- BLACK MAROON ORANGE BLUE PURPLE BEIGE LIME RED DARKGRAY SKYBLUE
   put "0,0,0,255|190,33,55,255|255,161,0,255|0,121,241,255|200,122,255,255|211,176,131,255|0,158,47,255|230,41,55,255|80,80,80,255|102,191,255,255" into sCols
   set the itemDelimiter to "|"
   put 0 into x
   put 0 into y
   repeat with i = 1 to 10
      put 2 + kMargin + x, 22 + 256 + kMargin + y, kColSize * 2, kColSize into sColRec[i]
      if i = 5 then
         put 0 into x
         add kColSize + kMargin to y
      else
         add kColSize * 2 + kMargin to x
      end if
   end repeat
   put 1 into sActivePat
   put 1 into sActiveCol
   put 1 into sScale
   put 0 into sRotation
end xtExSetup

on xtExUpdate
   local i, tMX, tMY, tR
   if xt3d_IsMouseButtonPressed(0) then   -- MOUSE_BUTTON_LEFT
      put xt3d_GetMouseX() into tMX
      put xt3d_GetMouseY() into tMY
      repeat with i = 1 to 6
         put line i of sPat into tR
         if xt3d_CheckCollisionPointRec(tMX, tMY, 2 + kMargin + item 1 of tR, 40 + kMargin + item 2 of tR, item 3 of tR, item 4 of tR) then
            put i into sActivePat
            exit repeat
         end if
      end repeat
      repeat with i = 1 to 10
         put sColRec[i] into tR
         if xt3d_CheckCollisionPointRec(tMX, tMY, item 1 of tR, item 2 of tR, item 3 of tR, item 4 of tR) then
            put i into sActiveCol
            exit repeat
         end if
      end repeat
   end if
   if xt3d_IsKeyPressed(265) then add 0.25 to sScale   -- KEY_UP
   if xt3d_IsKeyPressed(264) then subtract 0.25 from sScale   -- KEY_DOWN
   if sScale > 10 then
      put 10 into sScale
   else if sScale <= 0 then
      put 0.25 into sScale
   end if
   if xt3d_IsKeyPressed(263) then subtract 25 from sRotation   -- KEY_LEFT
   if xt3d_IsKeyPressed(262) then add 25 to sRotation   -- KEY_RIGHT
   if xt3d_IsKeyPressed(32) then   -- KEY_SPACE
      put 0 into sRotation
      put 1 into sScale
   end if
end xtExUpdate

on xtExDraw
   local i, tR, tC, tW, tH
   put xt3d_GetScreenWidth() into tW
   put xt3d_GetScreenHeight() into tH
   set the itemDelimiter to "|"
   put item sActiveCol of sCols into tC
   set the itemDelimiter to comma
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   put line sActivePat of sPat into tR
   xtExTiled tR, kOptW + kMargin, kMargin, tW - kOptW - 2 * kMargin, tH - 2 * kMargin, sRotation, sScale, tC
   xt3d_DrawRectangle kMargin, kMargin, kOptW - kMargin, tH - 2 * kMargin, 200,200,200,127   -- ColorAlpha(LIGHTGRAY, 0.5)
   xt3d_DrawText "Select Pattern", 2 + kMargin, 30 + kMargin, 10, 0,0,0,255
   xt3d_DrawTexture sTex, 2 + kMargin, 40 + kMargin, 0,0,0,255
   xt3d_DrawRectangle 2 + kMargin + item 1 of tR, 40 + kMargin + item 2 of tR, item 3 of tR, item 4 of tR, 0,82,172,76   -- ColorAlpha(DARKBLUE, 0.3)
   xt3d_DrawText "Select Color", 2 + kMargin, 10 + 256 + kMargin, 10, 0,0,0,255
   repeat with i = 1 to 10
      put sColRec[i] into tR
      set the itemDelimiter to "|"
      put item i of sCols into tC
      set the itemDelimiter to comma
      xt3d_DrawRectangleRec item 1 of tR, item 2 of tR, item 3 of tR, item 4 of tR, item 1 of tC, item 2 of tC, item 3 of tC, item 4 of tC
      if i = sActiveCol then xt3d_DrawRectangleLinesEx item 1 of tR, item 2 of tR, item 3 of tR, item 4 of tR, 3, 255,255,255,127
   end repeat
   xt3d_DrawText "Scale (UP/DOWN to change)", 2 + kMargin, 80 + 256 + kMargin, 10, 0,0,0,255
   xt3d_DrawText format("%.2fx", sScale), 2 + kMargin, 92 + 256 + kMargin, 20, 0,0,0,255
   xt3d_DrawText "Rotation (LEFT/RIGHT to change)", 2 + kMargin, 122 + 256 + kMargin, 10, 0,0,0,255
   xt3d_DrawText format("%.0f degrees", sRotation), 2 + kMargin, 134 + 256 + kMargin, 20, 0,0,0,255
   xt3d_DrawText "Press [SPACE] to reset", 2 + kMargin, 164 + 256 + kMargin, 10, 0,82,172,255   -- DARKBLUE
   xt3d_DrawText xt3d_GetFPS() && "FPS", 2 + kMargin, 2 + kMargin, 20, 0,0,0,255
end xtExDraw

-- the example's DrawTextureTiled: whole tiles, then the cut ones at the right and bottom edges
-- pSrc = x,y,w,h in the picture; the destination pX,pY,pW,pH; origin 0,0
command xtExTiled pSrc, pX, pY, pW, pH, pRot, pScale, pTint
   local sx, sy, sw, sh, tTW, tTH, dx, dy
   put item 1 of pSrc into sx
   put item 2 of pSrc into sy
   put item 3 of pSrc into sw
   put item 4 of pSrc into sh
   if pScale <= 0 or sw = 0 or sh = 0 or pW <= 0 or pH <= 0 then exit xtExTiled
   put trunc(sw * pScale) into tTW
   put trunc(sh * pScale) into tTH
   if pW < tTW and pH < tTH then
      xtExPro sx, sy, pW / tTW * sw, pH / tTH * sh, pX, pY, pW, pH, pRot, pTint
   else if pW <= tTW then
      put 0 into dy
      repeat while dy + tTH < pH
         xtExPro sx, sy, pW / tTW * sw, sh, pX, pY + dy, pW, tTH, pRot, pTint
         add tTH to dy
      end repeat
      if dy < pH then
         xtExPro sx, sy, pW / tTW * sw, (pH - dy) / tTH * sh, pX, pY + dy, pW, pH - dy, pRot, pTint
      end if
   else if pH <= tTH then
      put 0 into dx
      repeat while dx + tTW < pW
         xtExPro sx, sy, sw, pH / tTH * sh, pX + dx, pY, tTW, pH, pRot, pTint
         add tTW to dx
      end repeat
      if dx < pW then
         xtExPro sx, sy, (pW - dx) / tTW * sw, pH / tTH * sh, pX + dx, pY, pW - dx, pH, pRot, pTint
      end if
   else
      put 0 into dx
      repeat while dx + tTW < pW
         put 0 into dy
         repeat while dy + tTH < pH
            xtExPro sx, sy, sw, sh, pX + dx, pY + dy, tTW, tTH, pRot, pTint
            add tTH to dy
         end repeat
         if dy < pH then xtExPro sx, sy, sw, (pH - dy) / tTH * sh, pX + dx, pY + dy, tTW, pH - dy, pRot, pTint
         add tTW to dx
      end repeat
      if dx < pW then
         put 0 into dy
         repeat while dy + tTH < pH
            xtExPro sx, sy, (pW - dx) / tTW * sw, sh, pX + dx, pY + dy, pW - dx, tTH, pRot, pTint
            add tTH to dy
         end repeat
         if dy < pH then xtExPro sx, sy, (pW - dx) / tTW * sw, (pH - dy) / tTH * sh, pX + dx, pY + dy, pW - dx, pH - dy, pRot, pTint
      end if
   end if
end xtExTiled

command xtExPro pSX, pSY, pSW, pSH, pDX, pDY, pDW, pDH, pRot, pTint
   xt3d_DrawTexturePro sTex, pSX, pSY, pSW, pSH, pDX, pDY, pDW, pDH, 0, 0, pRot, \
         item 1 of pTint, item 2 of pTint, item 3 of pTint, item 4 of pTint
end xtExPro

on xtExFree
   if sTex > 0 then xt3d_UnloadTexture sTex
   put 0 into sTex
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
