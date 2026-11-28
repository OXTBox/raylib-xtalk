script "core_viewport_scaling"
-- ===========================================================================================
-- core_viewport_scaling: our xTalk version of the raylib example "core_viewport_scaling" (core/core_viewport_scaling.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a small game picture scaled into a resizable window six ways (keep aspect, height or width; whole or any scale).
-- Keys: click the < > buttons (resolution, scaling type), resize the window, mouse = the green circle.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py core_viewport_scaling
--
-- Original example: raylib [core] example "core_viewport_scaling"
--   Copyright (c) 2025 Agnis Aldiņš (@nezvers), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib core viewport scaling - Esc in the raylib window ends it"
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

constant kTypes = "KEEP_ASPECT_INTEGER,KEEP_HEIGHT_INTEGER,KEEP_WIDTH_INTEGER,KEEP_ASPECT,KEEP_HEIGHT,KEEP_WIDTH"
constant kResolutions = "64x64,256x240,320x180,3840x2160"
local sScreenW, sScreenH, sGameW, sGameH, sResIndex, sType   -- sType 0..5, sResIndex 0..3
local sSrc, sDst   -- x,y,w,h (the source height is negative: render textures are upside down)
local sTarget, sTex

on xtExSetup
   xt3d_SetConfigFlags 4   -- FLAG_WINDOW_RESIZABLE
   xt3d_InitWindow 800, 450, "raylib [core] example - viewport scaling (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put 0 into sResIndex
   put 64 into sGameW
   put 64 into sGameH
   put 0 into sType
   put 0 into sTarget
   xtExResize
end xtExSetup

-- the C's six Keep... functions in one: sSrc and sDst for this window, game size and type
on xtExResize
   local tRatio, tSW, tSH
   put xt3d_GetScreenWidth() into sScreenW
   put xt3d_GetScreenHeight() into sScreenH
   switch sType
      case 0   -- KEEP_ASPECT_INTEGER: the biggest whole scale that fits
         put min(sScreenW div sGameW, sScreenH div sGameH) into tRatio
         put 0, sGameH, sGameW, -sGameH into sSrc
         put trunc((sScreenW - sGameW * tRatio) * 0.5), trunc((sScreenH - sGameH * tRatio) * 0.5), \
               trunc(sGameW * tRatio), trunc(sGameH * tRatio) into sDst
         break
      case 1   -- KEEP_HEIGHT_INTEGER
      case 4   -- KEEP_HEIGHT (in C the two differ only in int/float casts that give the same numbers)
         put sScreenH / sGameH into tRatio
         put trunc(sScreenW / tRatio) into tSW
         put 0, 0, tSW, -sGameH into sSrc
         put trunc((sScreenW - tSW * tRatio) * 0.5), trunc((sScreenH - sGameH * tRatio) * 0.5), \
               trunc(tSW * tRatio), trunc(sGameH * tRatio) into sDst
         break
      case 2   -- KEEP_WIDTH_INTEGER
      case 5   -- KEEP_WIDTH
         put sScreenW / sGameW into tRatio
         put trunc(sScreenH / tRatio) into tSH
         put 0, 0, sGameW, -tSH into sSrc
         put trunc((sScreenW - sGameW * tRatio) * 0.5), trunc((sScreenH - tSH * tRatio) * 0.5), \
               trunc(sGameW * tRatio), trunc(tSH * tRatio) into sDst
         break
      case 3   -- KEEP_ASPECT: any scale that fits
         put min(sScreenW / sGameW, sScreenH / sGameH) into tRatio
         put 0, sGameH, sGameW, -sGameH into sSrc
         put trunc((sScreenW - sGameW * tRatio) * 0.5), trunc((sScreenH - sGameH * tRatio) * 0.5), \
               trunc(sGameW * tRatio), trunc(sGameH * tRatio) into sDst
         break
   end switch
   if sTarget > 0 then xt3d_UnloadRenderTexture sTarget
   put xt3d_LoadRenderTexture(item 3 of sSrc, -item 4 of sSrc) into sTarget
   put xt3d_RenderTextureGetTexture(sTarget) into sTex
end xtExResize

function xtExHit pMX, pMY, pX, pY
   return pMX >= pX and pMX < pX + 10 and pMY >= pY and pMY < pY + 10   -- CheckCollisionPointRec, 10 x 10 buttons
end xtExHit

on xtExNewResolution pStep
   local tRes
   put (sResIndex + pStep + 4) mod 4 into sResIndex
   put item sResIndex + 1 of kResolutions into tRes
   set the itemDelimiter to "x"
   put item 1 of tRes into sGameW
   put item 2 of tRes into sGameH
   xtExResize
end xtExNewResolution

on xtExUpdate
   local tMX, tMY, tPressed
   if xt3d_IsWindowResized() then xtExResize
   put xt3d_GetMouseX() into tMX
   put xt3d_GetMouseY() into tMY
   put xt3d_IsMouseButtonPressed(0) into tPressed   -- MOUSE_BUTTON_LEFT
   if tPressed then
      if xtExHit(tMX, tMY, 200, 30) then xtExNewResolution -1
      if xtExHit(tMX, tMY, 215, 30) then xtExNewResolution 1
      if xtExHit(tMX, tMY, 200, 45) then
         put (sType + 5) mod 6 into sType
         xtExResize
      end if
      if xtExHit(tMX, tMY, 215, 45) then
         put (sType + 1) mod 6 into sType
         xtExResize
      end if
   end if
end xtExUpdate

on xtExDraw
   local tMX, tMY, tScaleX, tScaleY
   xt3d_BeginTextureMode sTarget
   xt3d_ClearBackground 255,255,255,255   -- WHITE
   -- Screen2RenderTexturePosition (the C scales y by the x ratio too). A game bigger than the window at a whole
   -- scale (3840x2160, KEEP_ASPECT_INTEGER) gets scale 0: no picture, the C's circle lands nowhere, no circle here
   if item 3 of sDst > 0 then
      put (xt3d_GetMouseX() - item 1 of sDst) * (item 3 of sSrc / item 3 of sDst) into tMX
      put (xt3d_GetMouseY() - item 2 of sDst) * (item 3 of sSrc / item 3 of sDst) into tMY
      xt3d_DrawCircleV tMX, tMY, 20, 0,158,47,255   -- LIME
   end if
   xt3d_EndTextureMode

   xt3d_ClearBackground 0,0,0,255   -- BLACK
   xt3d_DrawTexturePro sTex, item 1 of sSrc, item 2 of sSrc, item 3 of sSrc, item 4 of sSrc, \
         item 1 of sDst, item 2 of sDst, item 3 of sDst, item 4 of sDst, 0, 0, 0, 255,255,255,255

   xt3d_DrawRectangleRec 5, 5, 330, 105, 200,200,200,178   -- Fade(LIGHTGRAY, 0.7)
   xt3d_DrawRectangleLinesEx 5, 5, 330, 105, 1, 0,121,241,255   -- BLUE
   xt3d_DrawText "Window Resolution:" && sScreenW && "x" && sScreenH, 15, 15, 10, 0,0,0,255
   xt3d_DrawText "Game Resolution:" && sGameW && "x" && sGameH, 15, 30, 10, 0,0,0,255
   xt3d_DrawText "Type:" && item sType + 1 of kTypes, 15, 45, 10, 0,0,0,255
   put item 3 of sDst / item 3 of sSrc into tScaleX
   put -item 4 of sDst / item 4 of sSrc into tScaleY
   if tScaleX < 0.001 or tScaleY < 0.001 then
      xt3d_DrawText "Scale ratio: INVALID", 15, 60, 10, 0,0,0,255
   else
      xt3d_DrawText format("Scale ratio: %.2f x %.2f", tScaleX, tScaleY), 15, 60, 10, 0,0,0,255
   end if
   xt3d_DrawText format("Source size: %.2f x %.2f", item 3 of sSrc, -item 4 of sSrc), 15, 75, 10, 0,0,0,255
   xt3d_DrawText format("Destination size: %.2f x %.2f", item 3 of sDst, item 4 of sDst), 15, 90, 10, 0,0,0,255

   repeat for each item tXY in "200 45,215 45,200 30,215 30"
      xt3d_DrawRectangleRec word 1 of tXY, word 2 of tXY, 10, 10, 102,191,255,255   -- SKYBLUE
   end repeat
   xt3d_DrawText "<", 203, 46, 10, 0,0,0,255
   xt3d_DrawText ">", 218, 46, 10, 0,0,0,255
   xt3d_DrawText "<", 203, 31, 10, 0,0,0,255
   xt3d_DrawText ">", 218, 31, 10, 0,0,0,255
end xtExDraw

on xtExFree
   if sTarget > 0 then xt3d_UnloadRenderTexture sTarget
end xtExFree
