script "textures_fog_of_war"
-- ===========================================================================================
-- textures_fog_of_war: our xTalk version of the raylib example "textures_fog_of_war" (textures/textures_fog_of_war.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: fog of war: a 25 x 15 tile map, black where never seen, dimmed where seen before, clear around the player. The fog is a 25 x 15 pixel texture stretched over the map with smoothing, so its edges are soft.
-- Keys: arrow keys move.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_fog_of_war
--
-- Original example: raylib [textures] example "textures_fog_of_war"
--   Copyright (c) 2018-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures fog of war - Esc in the raylib window ends it"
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

constant kTile = 32
constant kPlayer = 16
constant kSees = 2
constant kTX = 25
constant kTY = 15
constant kKeyRight = 262
constant kKeyLeft = 263
constant kKeyDown = 264
constant kKeyUp = 265

local sIdA, sFogA, sPX, sPY, sTileX, sTileY, sRT, sTex   -- sFogA[x,y]: 0 never seen, 1 seen now, 2 seen before

on xtExSetup
   local x, y
   xt3d_InitWindow 800, 450, "raylib [textures] example - fog of war (xTalk)"
   xt3d_ClearWindowState 128
   repeat with y = 0 to kTY - 1
      repeat with x = 0 to kTX - 1
         put xt3d_GetRandomValue(0, 1) into sIdA[x, y]
         put 0 into sFogA[x, y]
      end repeat
   end repeat
   put 180 into sPX
   put 130 into sPY
   put xt3d_LoadRenderTexture(kTX, kTY) into sRT
   put xt3d_RenderTextureGetTexture(sRT) into sTex
   xt3d_SetTextureFilter sTex, 1   -- TEXTURE_FILTER_BILINEAR
   xt3d_SetTextureWrap sTex, 1     -- TEXTURE_WRAP_CLAMP
end xtExSetup

on xtExUpdate
   local x, y
   if xt3d_IsKeyDown(kKeyRight) then add 5 to sPX
   if xt3d_IsKeyDown(kKeyLeft) then subtract 5 from sPX
   if xt3d_IsKeyDown(kKeyDown) then add 5 to sPY
   if xt3d_IsKeyDown(kKeyUp) then subtract 5 from sPY
   put max(0, min(kTX * kTile - kPlayer, sPX)) into sPX
   put max(0, min(kTY * kTile - kPlayer, sPY)) into sPY
   repeat with y = 0 to kTY - 1
      repeat with x = 0 to kTX - 1
         if sFogA[x, y] is 1 then put 2 into sFogA[x, y]
      end repeat
   end repeat
   put trunc((sPX + kTile / 2) / kTile) into sTileX
   put trunc((sPY + kTile / 2) / kTile) into sTileY
   repeat with y = sTileY - kSees to sTileY + kSees - 1
      repeat with x = sTileX - kSees to sTileX + kSees - 1
         if x >= 0 and x < kTX and y >= 0 and y < kTY then put 1 into sFogA[x, y]
      end repeat
   end repeat
   -- the fog, one pixel a tile
   xt3d_BeginTextureMode sRT
   xt3d_ClearBackground 0,0,0,0   -- BLANK
   repeat with y = 0 to kTY - 1
      repeat with x = 0 to kTX - 1
         if sFogA[x, y] is 0 then
            xt3d_DrawRectangle x, y, 1, 1, 0,0,0,255
         else if sFogA[x, y] is 2 then
            xt3d_DrawRectangle x, y, 1, 1, 0,0,0,204   -- Fade(BLACK, 0.8)
         end if
      end repeat
   end repeat
   xt3d_EndTextureMode
end xtExUpdate

on xtExDraw
   local x, y
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   repeat with y = 0 to kTY - 1
      repeat with x = 0 to kTX - 1
         if sIdA[x, y] is 0 then
            xt3d_DrawRectangle x * kTile, y * kTile, kTile, kTile, 0,121,241,255   -- BLUE
         else
            xt3d_DrawRectangle x * kTile, y * kTile, kTile, kTile, 0,121,241,229   -- Fade(BLUE, 0.9)
         end if
         xt3d_DrawRectangleLines x * kTile, y * kTile, kTile, kTile, 0,82,172,127   -- Fade(DARKBLUE, 0.5)
      end repeat
   end repeat
   xt3d_DrawRectangleV sPX, sPY, kPlayer, kPlayer, 230,41,55,255   -- RED
   xt3d_DrawTexturePro sTex, 0, 0, kTX, -kTY, 0, 0, kTX * kTile, kTY * kTile, 0, 0, 0, 255,255,255,255
   xt3d_DrawText format("Current tile: [%i,%i]", sTileX, sTileY), 10, 10, 20, 245,245,245,255
   xt3d_DrawText "ARROW KEYS to move", 10, 450 - 25, 20, 245,245,245,255
end xtExDraw

on xtExFree
   if sRT > 0 then xt3d_UnloadRenderTexture sRT
   put 0 into sRT
end xtExFree
