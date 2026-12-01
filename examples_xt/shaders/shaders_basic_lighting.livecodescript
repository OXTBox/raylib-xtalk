script "shaders_basic_lighting"
-- ===========================================================================================
-- shaders_basic_lighting: our xTalk version of the raylib example "shaders_basic_lighting" (shaders/shaders_basic_lighting.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: four coloured point lights on a cube and a floor, through a lighting shader (raylib's rlights.h in xTalk); the camera circles.
-- Keys: Y, R, G, B switch the yellow, red, green and blue light on and off.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_basic_lighting
--
-- Original example: raylib [shaders] example "shaders_basic_lighting"
--   Copyright (c) 2019-2025 Chris Camacho (@chriscamacho) and Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders basic lighting - Esc in the raylib window ends it"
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

constant kOrbital = 2   -- CAMERA_ORBITAL

local sCamera, sShader, sViewLoc

on xtExSetup
   local tAmbient
   xt3d_SetConfigFlags 32   -- FLAG_MSAA_4X_HINT
   xt3d_InitWindow 800, 450, "raylib [shaders] example - basic lighting (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(2, 4, 6, 0, 0.5, 0, 0, 1, 0, 45, 0) into sCamera
   put xt3d_LoadShader(xtExResource("shaders/glsl330/lighting.vs"), xtExResource("shaders/glsl330/lighting.fs")) into sShader
   -- shader.locs[SHADER_LOC_VECTOR_VIEW] = GetShaderLocation(shader, "viewPos")
   put xt3d_GetShaderLocation(sShader, "viewPos") into sViewLoc
   xt3d_ShaderSetLocation sShader, 11, sViewLoc
   put xt3d_GetShaderLocation(sShader, "ambient") into tAmbient
   xt3d_SetShaderValueFloats sShader, tAmbient, 4, 0.1, 0.1, 0.1, 1
   xtLightsReset
   get xtLightCreate(1, "-2,1,-2", "0,0,0", "253,249,0,255", sShader)   -- LIGHT_POINT, YELLOW
   get xtLightCreate(1, "2,1,2", "0,0,0", "230,41,55,255", sShader)     -- RED
   get xtLightCreate(1, "-2,1,2", "0,0,0", "0,228,48,255", sShader)     -- GREEN
   get xtLightCreate(1, "2,1,-2", "0,0,0", "0,121,241,255", sShader)    -- BLUE
end xtExSetup

on xtExUpdate
   local tCam, i
   xt3d_UpdateCamera sCamera, kOrbital
   put xt3d_CameraGet(sCamera) into tCam
   xt3d_SetShaderValueFloats sShader, sViewLoc, 3, item 1 of tCam, item 2 of tCam, item 3 of tCam, 0
   if xt3d_IsKeyPressed(89) then put not sLights[1]["enabled"] into sLights[1]["enabled"]   -- Y
   if xt3d_IsKeyPressed(82) then put not sLights[2]["enabled"] into sLights[2]["enabled"]   -- R
   if xt3d_IsKeyPressed(71) then put not sLights[3]["enabled"] into sLights[3]["enabled"]   -- G
   if xt3d_IsKeyPressed(66) then put not sLights[4]["enabled"] into sLights[4]["enabled"]   -- B
   repeat with i = 1 to 4
      xtLightUpdate sShader, i
   end repeat
end xtExUpdate

on xtExDraw
   local i, tP, tC
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_BeginShaderMode sShader
   xt3d_DrawPlane 0, 0, 0, 10, 10, 255,255,255,255
   xt3d_DrawCube 0, 0, 0, 2, 4, 2, 255,255,255,255
   xt3d_EndShaderMode
   repeat with i = 1 to 4
      put sLights[i]["position"] into tP
      put sLights[i]["color"] into tC
      if sLights[i]["enabled"] then
         xt3d_DrawSphereEx item 1 of tP, item 2 of tP, item 3 of tP, 0.2, 8, 8, item 1 of tC, item 2 of tC, item 3 of tC, 255
      else
         xt3d_DrawSphereWires item 1 of tP, item 2 of tP, item 3 of tP, 0.2, 8, 8, item 1 of tC, item 2 of tC, item 3 of tC, 76   -- ColorAlpha(color, 0.3)
      end if
   end repeat
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   xt3d_DrawFPS 10, 10
   xt3d_DrawText "Use keys [Y][R][G][B] to toggle lights", 10, 40, 20, 80,80,80,255   -- DARKGRAY
end xtExDraw

on xtExFree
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
