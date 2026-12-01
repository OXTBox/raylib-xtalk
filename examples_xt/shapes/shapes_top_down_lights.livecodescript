script "shapes_top_down_lights"
-- ===========================================================================================
-- shapes_top_down_lights: our xTalk version of the raylib example "shapes_top_down_lights" (shapes/shapes_top_down_lights.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: lights seen from above on a checked floor: each light's circle of light is cut tBY the shadows of 20 boxes (shadow shapes cast away from the light, merged with custom blend modes into one mask).
-- Keys: drag with the left button: move light 1; right click: a new light (up to 16); F1: show the shadow shapes.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_top_down_lights
--
-- Original example: raylib [shapes] example "shapes_top_down_lights"
--   Copyright (c) 2022-2025 Jeffery Myers (@JeffM2501), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes top down lights - Esc in the raylib window ends it"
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

constant kMaxBoxes = 20
constant kMaxShadows = 60   -- kMaxBoxes * 3
constant kMaxLights = 16
-- custom blend factors (OpenGL numbers, as raylib's example defines them)
constant kSrcAlpha = 770   -- 0x0302
constant kMin = 32775      -- 0x8007
constant kMax = 32776      -- 0x8008
constant kBlendAlpha = 0
constant kBlendCustom = 6

local sBoxes, sTexBackground, sLightMask, sLights, sNextLight, sShowLines

on xtExSetup
   local tImage
   xt3d_InitWindow 800, 450, "raylib [shapes] example - top down lights (xTalk)"
   xt3d_ClearWindowState 128
   xtExSetupBoxes
   -- a checkerboard ground texture
   put xt3d_GenImageChecked(64, 64, 32, 32, 76,63,47,255, 80,80,80,255) into tImage   -- DARKBROWN, DARKGRAY
   put xt3d_LoadTextureFromImage(tImage) into sTexBackground
   xt3d_UnloadImage tImage
   -- one mask that holds all the blended lights
   put xt3d_LoadRenderTexture(800, 450) into sLightMask
   put empty into sLights
   xtExSetupLight 0, 600, 400, 300
   put 1 into sNextLight
   put false into sShowLines
end xtExSetup

-- boxes: one line each, x,y,width,height
command xtExSetupBoxes
   local i
   put "150,80,40,40" & return & "1200,700,40,40" & return & "200,600,40,40" & return & \
         "1000,50,40,40" & return & "500,350,40,40" into sBoxes
   repeat with i = 6 to kMaxBoxes
      put return & xt3d_GetRandomValue(0, 800) & "," & xt3d_GetRandomValue(0, 450) & "," & \
            xt3d_GetRandomValue(10, 100) & "," & xt3d_GetRandomValue(10, 100) after sBoxes
   end repeat
end xtExSetupBoxes

command xtExSetupLight pSlot, pX, pY, pRadius
   put true into sLights[pSlot]["active"]
   put false into sLights[pSlot]["valid"]   -- the light must prove it is valid
   put xt3d_LoadRenderTexture(800, 450) into sLights[pSlot]["mask"]
   put pRadius into sLights[pSlot]["radius"]
   put empty into sLights[pSlot]["shadows"]
   xtExMoveLight pSlot, pX, pY
   -- force the render texture to have something in it
   xtExDrawLightMask pSlot
end xtExSetupLight

-- move a light and mark it dirty, so its mask is updated next frame
command xtExMoveLight pSlot, pX, pY
   local tR
   put sLights[pSlot]["radius"] into tR
   put true into sLights[pSlot]["dirty"]
   put pX into sLights[pSlot]["x"]
   put pY into sLights[pSlot]["y"]
   put (pX - tR), (pY - tR), (tR * 2), (tR * 2) into sLights[pSlot]["bounds"]   -- cached bounds
end xtExMoveLight

-- a shadow shape for an edge: the edge projected back tBY twice the light radius, a quad (4 points, 8 numbers)
command xtExShadowForEdge pSlot, sx, sy, ex, ey
   local tLong, tLX, tLY, tSP, tEP
   if the number of lines of sLights[pSlot]["shadows"] >= kMaxShadows then exit xtExShadowForEdge
   put sLights[pSlot]["radius"] * 2 into tLong
   put sLights[pSlot]["x"] into tLX
   put sLights[pSlot]["y"] into tLY
   put xtExProject(sx, sy, tLX, tLY, tLong) into tSP
   put xtExProject(ex, ey, tLX, tLY, tLong) into tEP
   xtExAddShadow pSlot, sx, sy, ex, ey, item 1 of tEP, item 2 of tEP, item 1 of tSP, item 2 of tSP
end xtExShadowForEdge

-- p + normalize(p - light) * pExt (raymath's Vector2Normalize leaves a zero vector alone)
function xtExProject px, py, lx, ly, pExt
   local dx, dy, tLen
   put px - lx into dx
   put py - ly into dy
   put sqrt(dx * dx + dy * dy) into tLen
   if tLen > 0 then
      put dx / tLen into dx
      put dy / tLen into dy
   end if
   return (px + dx * pExt), (py + dy * pExt)
end xtExProject

command xtExAddShadow pSlot, x0, y0, x1, y1, x2, y2, x3, y3
   if sLights[pSlot]["shadows"] is not empty then put return after sLights[pSlot]["shadows"]
   put x0, y0, x1, y1, x2, y2, x3, y3 after sLights[pSlot]["shadows"]
end xtExAddShadow

-- does a light need its mask updated? (raylib's UpdateLight)
function xtExUpdateLight pSlot
   local tBox, tBX, tBY, tBW, tBH, tLX, tLY, tB
   if not sLights[pSlot]["active"] or not sLights[pSlot]["dirty"] then return false
   put false into sLights[pSlot]["dirty"]
   put empty into sLights[pSlot]["shadows"]
   put false into sLights[pSlot]["valid"]
   put sLights[pSlot]["x"] into tLX
   put sLights[pSlot]["y"] into tLY
   put sLights[pSlot]["bounds"] into tB
   repeat for each line tBox in sBoxes
      put item 1 of tBox into tBX
      put item 2 of tBox into tBY
      put item 3 of tBox into tBW
      put item 4 of tBox into tBH
      -- in a box: not valid
      if xt3d_CheckCollisionPointRec(tLX, tLY, tBX, tBY, tBW, tBH) then return false
      -- a box outside the light's bounds is skipped
      if not xt3d_CheckCollisionRecs(item 1 of tB, item 2 of tB, item 3 of tB, item 4 of tB, tBX, tBY, tBW, tBH) then next repeat
      -- the edges on the light's side cast shadow shapes
      if tLY > tBY then xtExShadowForEdge pSlot, tBX, tBY, tBX + tBW, tBY   -- top
      if tLX < tBX + tBW then xtExShadowForEdge pSlot, tBX + tBW, tBY, tBX + tBW, tBY + tBH   -- right
      if tLY < tBY + tBH then xtExShadowForEdge pSlot, tBX + tBW, tBY + tBH, tBX, tBY + tBH   -- bottom
      if tLX > tBX then xtExShadowForEdge pSlot, tBX, tBY + tBH, tBX, tBY   -- left
      -- the box itself
      xtExAddShadow pSlot, tBX, tBY, tBX, tBY + tBH, tBX + tBW, tBY + tBH, tBX + tBW, tBY
   end repeat
   put true into sLights[pSlot]["valid"]
   xtExDrawLightMask pSlot
   return true
end xtExUpdateLight

-- the light and its shadows into the light's mask
command xtExDrawLightMask pSlot
   xt3d_BeginTextureMode sLights[pSlot]["mask"]
   xt3d_ClearBackground 255,255,255,255
   -- only set the alpha of the destination
   xt3d_rlSetBlendFactors kSrcAlpha, kSrcAlpha, kMin
   xt3d_rlSetBlendMode kBlendCustom
   -- valid: the light's circle into the alpha mask
   if sLights[pSlot]["valid"] then
      xt3d_DrawCircleGradient sLights[pSlot]["x"], sLights[pSlot]["y"], sLights[pSlot]["radius"], 255,255,255,0, 255,255,255,255
   end if
   xt3d_rlDrawRenderBatchActive
   -- cut the shadows out of the light tBY forcing the alpha to the maximum
   xt3d_rlSetBlendMode kBlendAlpha
   xt3d_rlSetBlendFactors kSrcAlpha, kSrcAlpha, kMax
   xt3d_rlSetBlendMode kBlendCustom
   xtExDrawFans sLights[pSlot]["shadows"], "255,255,255,255"
   xt3d_rlDrawRenderBatchActive
   xt3d_rlSetBlendMode kBlendAlpha
   xt3d_EndTextureMode
end xtExDrawLightMask

-- raylib's DrawTriangleFan(points, 4, colour) for every line of 4 points, all in one rlgl list:
-- as raylib does it, a quad (centre, i, i+1, i+1) for each pair of neighbouring points
command xtExDrawFans pShadows, pColour
   local tS, tList
   if pShadows is empty then exit xtExDrawFans
   repeat for each line tS in pShadows
      put item 1 to 6 of tS, item 5 to 6 of tS, item 1 to 2 of tS, item 5 to 8 of tS, item 7 to 8 of tS, "" after tList
   end repeat
   delete the last char of tList
   xt3d_rlBegin 7   -- RL_QUADS
   xt3d_rlColor4ub item 1 of pColour, item 2 of pColour, item 3 of pColour, item 4 of pColour
   xt3d_rlVertexList 2, tList
   xt3d_rlEnd
end xtExDrawFans

on xtExUpdate
   local i, tDirty
   -- drag light 1
   if xt3d_IsMouseButtonDown(0) then xtExMoveLight 0, xt3d_GetMouseX(), xt3d_GetMouseY()   -- MOUSE_BUTTON_LEFT
   -- a new light
   if xt3d_IsMouseButtonPressed(1) and sNextLight < kMaxLights then   -- MOUSE_BUTTON_RIGHT
      xtExSetupLight sNextLight, xt3d_GetMouseX(), xt3d_GetMouseY(), 200
      add 1 to sNextLight
   end if
   if xt3d_IsKeyPressed(290) then put not sShowLines into sShowLines   -- KEY_F1
   -- update the lights; any dirty one means the whole mask is made again
   put false into tDirty
   repeat with i = 0 to sNextLight - 1
      if xtExUpdateLight(i) then put true into tDirty
   end repeat
   if tDirty then
      xt3d_BeginTextureMode sLightMask
      xt3d_ClearBackground 0,0,0,255   -- BLACK
      xt3d_rlSetBlendFactors kSrcAlpha, kSrcAlpha, kMin
      xt3d_rlSetBlendMode kBlendCustom
      -- merge in every light's mask
      repeat with i = 0 to sNextLight - 1
         if sLights[i]["active"] then
            xt3d_DrawTextureRec xt3d_RenderTextureGetTexture(sLights[i]["mask"]), 0, 0, 800, -450, 0, 0, 255,255,255,255
         end if
      end repeat
      xt3d_rlDrawRenderBatchActive
      xt3d_rlSetBlendMode kBlendAlpha
      xt3d_EndTextureMode
   end if
end xtExUpdate

on xtExDraw
   local i, tBox, tB, tAlpha, tCol
   xt3d_ClearBackground 0,0,0,255   -- BLACK
   -- the tiled floor
   xt3d_DrawTextureRec sTexBackground, 0, 0, 800, 450, 0, 0, 255,255,255,255
   -- the shadows of every light over it
   put 255 into tAlpha   -- ColorAlpha(WHITE, 0.75 or 1)
   if sShowLines then put 191 into tAlpha
   xt3d_DrawTextureRec xt3d_RenderTextureGetTexture(sLightMask), 0, 0, 800, -450, 0, 0, 255,255,255,tAlpha
   -- the lights
   repeat with i = 0 to sNextLight - 1
      put "255,255,255,255" into tCol
      if i = 0 then put "253,249,0,255" into tCol   -- YELLOW
      xt3d_DrawCircle trunc(sLights[i]["x"]), trunc(sLights[i]["y"]), 10, item 1 of tCol, item 2 of tCol, item 3 of tCol, item 4 of tCol
   end repeat
   if sShowLines then
      xtExDrawFans sLights[0]["shadows"], "112,31,126,255"   -- DARKPURPLE
      put sLights[0]["bounds"] into tB
      repeat for each line tBox in sBoxes
         if xt3d_CheckCollisionRecs(item 1 of tBox, item 2 of tBox, item 3 of tBox, item 4 of tBox, item 1 of tB, item 2 of tB, item 3 of tB, item 4 of tB) then
            xt3d_DrawRectangle item 1 of tBox, item 2 of tBox, item 3 of tBox, item 4 of tBox, 200,122,255,255   -- PURPLE
         end if
         xt3d_DrawRectangleLines trunc(item 1 of tBox), trunc(item 2 of tBox), trunc(item 3 of tBox), trunc(item 4 of tBox), 0,82,172,255   -- DARKBLUE
      end repeat
      xt3d_DrawText "(F1) Hide Shadow Volumes", 10, 50, 10, 0,228,48,255   -- GREEN
   else
      xt3d_DrawText "(F1) Show Shadow Volumes", 10, 50, 10, 0,228,48,255
   end if
   xt3d_DrawFPS 800 - 80, 10
   xt3d_DrawText "Drag to move light #1", 10, 10, 10, 0,117,44,255   -- DARKGREEN
   xt3d_DrawText "Right click to add new light", 10, 30, 10, 0,117,44,255
end xtExDraw

on xtExFree
   local i
   if sTexBackground > 0 then xt3d_UnloadTexture sTexBackground
   if sLightMask > 0 then xt3d_UnloadRenderTexture sLightMask
   repeat with i = 0 to sNextLight - 1
      if sLights[i]["mask"] > 0 then xt3d_UnloadRenderTexture sLights[i]["mask"]
   end repeat
   put 0 into sTexBackground
   put 0 into sLightMask
   put empty into sLights
   put 0 into sNextLight
end xtExFree
