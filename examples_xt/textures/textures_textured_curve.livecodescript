script "textures_textured_curve"
-- ===========================================================================================
-- textures_textured_curve: our xTalk version of the raylib example "textures_textured_curve" (textures/textures_textured_curve.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a road texture laid along a Bezier curve, one textured quad per segment built with rlgl; drag the four points to bend it.
-- Keys: mouse drags the red / green ends and their tangent points; Space shows the base curve; + / - road width; Left / Right fewer or more segments.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_textured_curve
--
-- Original example: raylib [textures] example "textures_textured_curve"
--   Copyright (c) 2022-2025 Jeffery Myers (@JeffM2501) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures textured curve - Esc in the raylib window ends it"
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

local sRoad, sRoadId, sRoadH, sShow, sWidth, sSegs, sPts, sSel

on xtExSetup
   xt3d_SetConfigFlags 64 + 32   -- FLAG_VSYNC_HINT | FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [textures] example - textured curve (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_LoadTexture(xtExResource("road.png")) into sRoad
   xt3d_SetTextureFilter sRoad, 1   -- TEXTURE_FILTER_BILINEAR
   put item 1 of xt3d_TextureInfo(sRoad) into sRoadId
   put max(1, item 3 of xt3d_TextureInfo(sRoad)) into sRoadH   -- 0 when the picture is not there: it divides below
   put false into sShow
   put 50 into sWidth
   put 24 into sSegs
   put "80,100" into sPts["start"]
   put "100,300" into sPts["startTangent"]
   put "700,350" into sPts["end"]
   put "600,100" into sPts["endTangent"]
   put empty into sSel
end xtExSetup

function xtOver pName, pMouse
   return xt3d_CheckCollisionPointCircle(item 1 of pMouse, item 2 of pMouse, item 1 of sPts[pName], item 2 of sPts[pName], 6)
end xtOver

on xtExUpdate
   local tMouse, tDelta, tName
   if xt3d_IsKeyPressed(32) then put not sShow into sShow   -- KEY_SPACE
   if xt3d_IsKeyPressed(61) then add 2 to sWidth            -- KEY_EQUAL
   if xt3d_IsKeyPressed(45) then subtract 2 from sWidth     -- KEY_MINUS
   put max(2, sWidth) into sWidth
   if xt3d_IsKeyPressed(263) then subtract 2 from sSegs     -- KEY_LEFT
   if xt3d_IsKeyPressed(262) then add 2 to sSegs            -- KEY_RIGHT
   put max(2, sSegs) into sSegs
   if not xt3d_IsMouseButtonDown(0) then put empty into sSel
   if sSel is not empty then
      put xt3d_GetMouseDelta() into tDelta
      put item 1 of sPts[sSel] + item 1 of tDelta & "," & item 2 of sPts[sSel] + item 2 of tDelta into sPts[sSel]
   end if
   -- the point under the mouse is the one a held button moves (as raylib's example: chosen on hover)
   put xt3d_GetMousePosition() into tMouse
   repeat for each item tName in "start,startTangent,end,endTangent"
      if xtOver(tName, tMouse) then
         put tName into sSel
         exit repeat
      end if
   end repeat
end xtExUpdate

-- raylib's DrawTexturedCurve: the cubic Bezier in segments, a textured quad each, widened along the normal
command xtTexturedCurve
   local tStep, px, py, ptx, pty, pv, tSet, i, t, a, b, c, d, cx, cy, dx, dy, tLen, nx, ny, v, s0, s1, s2, s3
   put sPts["start"] into s0
   put sPts["startTangent"] into s1
   put sPts["endTangent"] into s2
   put sPts["end"] into s3
   put 1 / sSegs into tStep
   put item 1 of s0 into px
   put item 2 of s0 into py
   put 0 into ptx
   put 0 into pty
   put 0 into pv
   put false into tSet
   repeat with i = 1 to sSegs
      put tStep * i into t
      put (1 - t) ^ 3 into a
      put 3 * (1 - t) ^ 2 * t into b
      put 3 * (1 - t) * t ^ 2 into c
      put t ^ 3 into d
      put a * item 1 of s0 + b * item 1 of s1 + c * item 1 of s2 + d * item 1 of s3 into cx
      put a * item 2 of s0 + b * item 2 of s1 + c * item 2 of s2 + d * item 2 of s3 into cy
      put cx - px into dx
      put cy - py into dy
      put sqrt(dx * dx + dy * dy) into tLen
      if tLen > 0 then
         put -dy / tLen into nx
         put dx / tLen into ny
      else
         put 0 into nx
         put 0 into ny
      end if
      put pv + tLen / (sRoadH * 2) into v
      if not tSet then
         put nx into ptx
         put ny into pty
         put true into tSet
      end if
      xt3d_rlSetTexture sRoadId
      xt3d_rlBegin 7   -- RL_QUADS
      xt3d_rlColor4ub 255, 255, 255, 255
      xt3d_rlNormal3f 0, 0, 1
      xt3d_rlTexCoord2f 0, pv
      xt3d_rlVertex2f px - ptx * sWidth, py - pty * sWidth
      xt3d_rlTexCoord2f 1, pv
      xt3d_rlVertex2f px + ptx * sWidth, py + pty * sWidth
      xt3d_rlTexCoord2f 1, v
      xt3d_rlVertex2f cx + nx * sWidth, cy + ny * sWidth
      xt3d_rlTexCoord2f 0, v
      xt3d_rlVertex2f cx - nx * sWidth, cy - ny * sWidth
      xt3d_rlEnd
      put cx into px
      put cy into py
      put nx into ptx
      put ny into pty
      put v into pv
   end repeat
end xtTexturedCurve

-- a point's dot, with a yellow ring under the mouse
command xtHandle pName, pMouse, r, g, b
   if xtOver(pName, pMouse) then xt3d_DrawCircleV item 1 of sPts[pName], item 2 of sPts[pName], 7, 253,249,0,255   -- YELLOW
   xt3d_DrawCircleV item 1 of sPts[pName], item 2 of sPts[pName], 5, r, g, b, 255
end xtHandle

on xtExDraw
   local tMouse, s0, s1, s2, s3
   put sPts["start"] into s0
   put sPts["startTangent"] into s1
   put sPts["endTangent"] into s2
   put sPts["end"] into s3
   put xt3d_GetMousePosition() into tMouse
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xtTexturedCurve
   xt3d_rlSetTexture 0
   if sShow then
      xt3d_DrawSplineSegmentBezierCubic item 1 of s0, item 2 of s0, item 1 of s1, item 2 of s1, \
            item 1 of s2, item 2 of s2, item 1 of s3, item 2 of s3, 2, 0,121,241,255   -- BLUE
   end if
   xt3d_DrawLineV item 1 of s0, item 2 of s0, item 1 of s1, item 2 of s1, 102,191,255,255   -- SKYBLUE
   xt3d_DrawLineV item 1 of s1, item 2 of s1, item 1 of s2, item 2 of s2, 200,200,200,102   -- Fade(LIGHTGRAY, 0.4)
   xt3d_DrawLineV item 1 of s3, item 2 of s3, item 1 of s2, item 2 of s2, 200,122,255,255   -- PURPLE
   xtHandle "start", tMouse, 230, 41, 55            -- RED
   xtHandle "startTangent", tMouse, 190, 33, 55     -- MAROON
   xtHandle "end", tMouse, 0, 228, 48               -- GREEN
   xtHandle "endTangent", tMouse, 0, 117, 44        -- DARKGREEN
   xt3d_DrawText "Drag points to move curve, press SPACE to show/hide base curve", 10, 10, 10, 80,80,80,255
   xt3d_DrawText format("Curve width: %2.0f (Use + and - to adjust)", sWidth), 10, 30, 10, 80,80,80,255
   xt3d_DrawText "Curve segments:" && sSegs && "(Use LEFT and RIGHT to adjust)", 10, 50, 10, 80,80,80,255
end xtExDraw

on xtExFree
   if sRoad > 0 then xt3d_UnloadTexture sRoad
   put 0 into sRoad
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
