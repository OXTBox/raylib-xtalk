script "models_loading_vox"
-- ===========================================================================================
-- models_loading_vox: our xTalk version of the raylib example "models_loading_vox" (models/models_loading_vox.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: four MagicaVoxel (.vox) models, each centred on the grid, lit by four grey point lights through a voxel lighting shader (raylib's rlights.h in xTalk; viewPos through shader.locs[]).
-- Keys: left mouse button cycles the models; middle button + mouse turns the camera, wheel zooms; arrows or W A S D move the camera.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_loading_vox
--
-- Original example: raylib [models] example "models_loading_vox"
--   Copyright (c) 2021-2025 Johann Nadalutti (@procfxgen) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models loading vox - Esc in the raylib window ends it"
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

local sCamera, sModels, sNames, sCurrent, sShader, sViewLoc

on xtExSetup
   local i, j, tBox, cx, cz, tAmbient
   xt3d_InitWindow 800, 450, "raylib [models] example - loading vox (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(10, 10, 10, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put "chr_knight.vox,chr_sword.vox,monu9.vox,fez.vox" into sNames
   repeat with i = 1 to 4
      -- (raylib logs each file's loading time with TraceLog: left out)
      put xt3d_LoadModel(xtExResource("models/vox/" & item i of sNames)) into sModels[i]
      put xt3d_GetModelBoundingBox(sModels[i]) into tBox   -- min x,y,z, max x,y,z
      put item 1 of tBox + (item 4 of tBox - item 1 of tBox) / 2 into cx
      put item 3 of tBox + (item 6 of tBox - item 3 of tBox) / 2 into cz
      -- models[i].transform = MatrixTranslate(-center.x, 0, -center.z)
      xt3d_ModelSetTransform sModels[i], 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -cx, 0, -cz, 1   -- m12, m14: the move
   end repeat
   put 0 into sCurrent

   put xt3d_LoadShader(xtExResource("shaders/glsl330/voxel_lighting.vs"), xtExResource("shaders/glsl330/voxel_lighting.fs")) into sShader
   put xt3d_GetShaderLocation(sShader, "viewPos") into sViewLoc
   xt3d_ShaderSetLocation sShader, 11, sViewLoc   -- SHADER_LOC_VECTOR_VIEW
   put xt3d_GetShaderLocation(sShader, "ambient") into tAmbient
   xt3d_SetShaderValueFloats sShader, tAmbient, 4, 0.1, 0.1, 0.1, 1
   repeat with i = 1 to 4
      repeat with j = 0 to item 2 of xt3d_ModelInfo(sModels[i]) - 1   -- every material
         xt3d_ModelSetMaterialShader sModels[i], j, sShader
      end repeat
   end repeat
   xtLightsReset
   get xtLightCreate(1, "-20,20,-20", "0,0,0", "130,130,130,255", sShader)   -- LIGHT_POINT, GRAY
   get xtLightCreate(1, "20,-20,20", "0,0,0", "130,130,130,255", sShader)
   get xtLightCreate(1, "-20,20,20", "0,0,0", "130,130,130,255", sShader)
   get xtLightCreate(1, "20,-20,-20", "0,0,0", "130,130,130,255", sShader)
end xtExSetup

function xtKey pA, pB   -- 1 when either key is down
   if xt3d_IsKeyDown(pA) or xt3d_IsKeyDown(pB) then return 1
   return 0
end xtKey

on xtExUpdate
   local tDelta, rx, ry, tFwd, tSide, tCam, i
   put 0 into rx
   put 0 into ry
   if xt3d_IsMouseButtonDown(2) then   -- MOUSE_BUTTON_MIDDLE
      put xt3d_GetMouseDelta() into tDelta
      put item 1 of tDelta * 0.05 into rx
      put item 2 of tDelta * 0.05 into ry
   end if
   put xtKey(87, 265) * 0.1 - xtKey(83, 264) * 0.1 into tFwd    -- W / Up, S / Down
   put xtKey(68, 262) * 0.1 - xtKey(65, 263) * 0.1 into tSide   -- D / Right, A / Left
   xt3d_UpdateCameraPro sCamera, tFwd, tSide, 0, rx, ry, 0, xt3d_GetMouseWheelMove() * -2
   if xt3d_IsMouseButtonPressed(0) then put (sCurrent + 1) mod 4 into sCurrent
   put xt3d_CameraGet(sCamera) into tCam
   xt3d_SetShaderValueFloats sShader, sViewLoc, 3, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0
   repeat with i = 1 to 4
      xtLightUpdate sShader, i
   end repeat
end xtExUpdate

on xtExDraw
   local i, tP, tC
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_DrawModel sModels[sCurrent + 1], 0, 0, 0, 1, 255,255,255,255
   xt3d_DrawGrid 10, 1
   repeat with i = 1 to 4
      put sLights[i]["position"] into tP
      put sLights[i]["color"] into tC
      if sLights[i]["enabled"] then
         xt3d_DrawSphereEx item 1 of tP, item 2 of tP, item 3 of tP, 0.2, 8, 8, item 1 of tC, item 2 of tC, item 3 of tC, 255
      else
         xt3d_DrawSphereWires item 1 of tP, item 2 of tP, item 3 of tP, 0.2, 8, 8, item 1 of tC, item 2 of tC, item 3 of tC, 76
      end if
   end repeat
   xt3d_EndMode3D
   xt3d_DrawRectangle 10, 40, 340, 70, 102,191,255,127   -- Fade(SKYBLUE, 0.5)
   xt3d_DrawRectangleLines 10, 40, 340, 70, 0,82,172,127   -- Fade(DARKBLUE, 0.5)
   xt3d_DrawText "- MOUSE LEFT BUTTON: CYCLE VOX MODELS", 20, 50, 10, 0,121,241,255   -- BLUE
   xt3d_DrawText "- MOUSE MIDDLE BUTTON: ZOOM OR ROTATE CAMERA", 20, 70, 10, 0,121,241,255
   xt3d_DrawText "- UP-DOWN-LEFT-RIGHT KEYS: MOVE CAMERA", 20, 90, 10, 0,121,241,255
   xt3d_DrawText "VOX model file:" && item (sCurrent + 1) of sNames, 10, 10, 20, 130,130,130,255   -- GRAY
end xtExDraw

on xtExFree
   local i
   repeat with i = 1 to 4
      if sModels[i] > 0 then xt3d_UnloadModel sModels[i]
   end repeat
   put empty into sModels
   if sShader > 0 then xt3d_UnloadShader sShader
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sShader
   put 0 into sCamera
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

-------------------------------------------------------------------------- raylib's rlights.h, in xTalk

-- raylib's lighting examples share rlights.h: up to four lights a shader reads as lights[0..3] (enabled, type,
-- position, target, colour). The same here: xtLightCreate answers the light's number (1..4, 0 when four exist);
-- change sLights[n]["enabled"] / ["position"] / ["target"] / ["color"] and call xtLightUpdate to send them.
-- Positions and targets are "x,y,z", colours "r,g,b,a" (0-255). Types: 0 directional, 1 point (LIGHT_...).
-- tools/make_example_xt.py adds this part to an example that calls xtLight...

local sLights, sLightCount

function xtLightCreate pType, pPos, pTarget, pColor, pShader
   local n
   if sLightCount is empty then put 0 into sLightCount
   if sLightCount >= 4 then return 0   -- MAX_LIGHTS
   put sLightCount + 1 into n
   put true into sLights[n]["enabled"]
   put pType into sLights[n]["type"]
   put pPos into sLights[n]["position"]
   put pTarget into sLights[n]["target"]
   put pColor into sLights[n]["color"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].enabled") into sLights[n]["enabledLoc"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].type") into sLights[n]["typeLoc"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].position") into sLights[n]["positionLoc"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].target") into sLights[n]["targetLoc"]
   put xt3d_GetShaderLocation(pShader, "lights[" & sLightCount & "].color") into sLights[n]["colorLoc"]
   xtLightUpdate pShader, n
   put n into sLightCount
   return n
end xtLightCreate

-- UpdateLightValues: send one light's values to the shader
command xtLightUpdate pShader, n
   local tP, tT, tC
   if sLights[n]["enabled"] is true then
      xt3d_SetShaderValueInt pShader, sLights[n]["enabledLoc"], 1
   else
      xt3d_SetShaderValueInt pShader, sLights[n]["enabledLoc"], 0
   end if
   xt3d_SetShaderValueInt pShader, sLights[n]["typeLoc"], sLights[n]["type"]
   put sLights[n]["position"] into tP
   xt3d_SetShaderValueFloats pShader, sLights[n]["positionLoc"], 3, item 1 of tP, item 2 of tP, item 3 of tP, 0
   put sLights[n]["target"] into tT
   xt3d_SetShaderValueFloats pShader, sLights[n]["targetLoc"], 3, item 1 of tT, item 2 of tT, item 3 of tT, 0
   put sLights[n]["color"] into tC
   xt3d_SetShaderValueFloats pShader, sLights[n]["colorLoc"], 4, item 1 of tC / 255, item 2 of tC / 255, item 3 of tC / 255, item 4 of tC / 255
end xtLightUpdate

-- a new run starts with no lights (raylib's lightsCount lives as long as the program)
command xtLightsReset
   put empty into sLights
   put 0 into sLightCount
end xtLightsReset
