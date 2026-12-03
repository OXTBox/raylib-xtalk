script "shaders_rlgl_compute"
-- ===========================================================================================
-- shaders_rlgl_compute: our xTalk version of the raylib example "shaders_rlgl_compute" (shaders/shaders_rlgl_compute.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: Conway's Game of Life computed on the graphics card by compute shaders: draw living cells with the mouse and watch them grow, a 768 x 768 grid kept in GPU buffers the script never reads.
-- Keys: left mouse draws living cells, right mouse clears them; the mouse wheel changes the brush size (the red square).
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shaders_rlgl_compute
--
-- Original example: raylib [shaders] example "shaders_rlgl_compute"
--   Copyright (c) 2021-2025 Teddy Astie (@tsnake41), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shaders rlgl compute - Esc in the raylib window ends it"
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

-- Compute shaders need OpenGL 4.3. raylib 6.2 here is its OpenGL 3.3 build, where rlLoadShaderBuffer and the
-- other compute calls do nothing. The bridge (round 13) makes the same GL calls raylib's 4.3 build makes, on the
-- functions it fetches from the graphics driver: they work on a card with OpenGL 4.3, or with the compute
-- extensions (an Intel UHD window that says 3.3 ran them). xt3d_ComputeSupported() says; without it the example
-- says so in the window instead.
-- Differences from the C, marked:
--   * the C runs uncapped (thousands of generations a second on a fast card); here LiveCode's send timer gives
--     about 60 frames a second, one generation each
--   * the brush stays 1 or more (the C's unsigned brush size would wrap to 4 billion below 0 and hang the card)
--   * the command list sent to the card: count, then x,y,w,enabled per command, as 32-bit numbers (the C's struct)
constant kGolWidth = 768               -- must match GOL_WIDTH in the gol*.glsl shaders
constant kMaxTransfers = 48            -- MAX_BUFFERED_TRANSFERTS
constant kComputeShader = 37305        -- RL_COMPUTE_SHADER
constant kDynamicCopy = 35050          -- RL_DYNAMIC_COPY

local sOK, sNoComputeText, sBrush, sLogicShader, sLogicProgram, sTransShader, sTransProgram, sRender, sResLoc
local sGridA, sGridB, sTransBuffer, sCanvas, sCount, sCmds

on xtExSetup
   local tCode, tImage
   xt3d_InitWindow kGolWidth, kGolWidth, "raylib [shaders] example - rlgl compute (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_ComputeSupported() into sOK
   put 8 into sBrush
   put 0 into sCount
   put empty into sCmds
   if not sOK then
      put "Compute shaders need OpenGL 4.3." & return & "This window: " & line 1 of xt3d_GLVersion() & \
            return & line 2 of xt3d_GLVersion() into sNoComputeText
      exit xtExSetup
   end if
   -- the Game of Life step, a compute shader
   put url ("file:" & xtExResource("shaders/glsl430/gol.glsl")) into tCode   -- LoadFileText
   put xt3d_rlLoadShader(tCode, kComputeShader) into sLogicShader
   put xt3d_rlLoadShaderProgramCompute(sLogicShader) into sLogicProgram
   -- the drawing: a fragment shader reading the grid (raylib's default vertex shader)
   put xt3d_LoadShader("", xtExResource("shaders/glsl430/gol_render.glsl")) into sRender
   put xt3d_GetShaderLocation(sRender, "resolution") into sResLoc
   -- the brush commands, a second compute shader
   put url ("file:" & xtExResource("shaders/glsl430/gol_transfert.glsl")) into tCode
   put xt3d_rlLoadShader(tCode, kComputeShader) into sTransShader
   put xt3d_rlLoadShaderProgramCompute(sTransShader) into sTransProgram
   -- two grids (this generation, the next) and the command buffer: 4 bytes a number
   put xt3d_rlLoadShaderBuffer(kGolWidth * kGolWidth * 4, kDynamicCopy) into sGridA
   put xt3d_rlLoadShaderBuffer(kGolWidth * kGolWidth * 4, kDynamicCopy) into sGridB
   put xt3d_rlLoadShaderBuffer(4 + kMaxTransfers * 16, kDynamicCopy) into sTransBuffer
   -- a white texture the size of the window: the render shader colours each of its pixels from the grid
   put xt3d_GenImageColor(kGolWidth, kGolWidth, 255, 255, 255, 255) into tImage
   put xt3d_LoadTextureFromImage(tImage) into sCanvas
   xt3d_UnloadImage tImage
   if sLogicProgram = 0 or sTransProgram = 0 or sGridA = 0 or sGridB = 0 or sTransBuffer = 0 then
      put false into sOK
      put "A compute shader did not load: raylib's log has the reason." into sNoComputeText
   end if
   xt3d_SetTargetFPS 0   -- uncapped, as the C (here LiveCode's timer sets the pace)
end xtExSetup

on xtExUpdate
   local tLeft, tRight, tTemp, tX, tY, tOn
   add round(xt3d_GetMouseWheelMove()) to sBrush
   if sBrush < 1 then put 1 into sBrush
   if not sOK then exit xtExUpdate
   put xt3d_IsMouseButtonDown(0) into tLeft
   put xt3d_IsMouseButtonDown(1) into tRight
   if (tLeft or tRight) and sCount < kMaxTransfers then
      -- one command: x, y, width, enabled (negative x or y wrap to 32-bit numbers in the bridge, as in the C)
      put xt3d_GetMouseX() - sBrush div 2 into tX
      put xt3d_GetMouseY() - sBrush div 2 into tY
      if tLeft then put 1 into tOn
      else put 0 into tOn
      put tX & "," & tY & "," & sBrush & "," & tOn & "," after sCmds
      add 1 to sCount
   else if sCount > 0 then
      -- send the commands to the card, one work group each
      get xt3d_rlUpdateShaderBufferUInts(sTransBuffer, sCount & "," & sCmds, 0)
      xt3d_rlEnableShader sTransProgram
      xt3d_rlBindShaderBuffer sGridA, 1
      xt3d_rlBindShaderBuffer sTransBuffer, 3
      xt3d_rlComputeShaderDispatch sCount, 1, 1
      xt3d_rlDisableShader
      put 0 into sCount
      put empty into sCmds
   else
      -- one generation: read A, write B, 16 x 16 cells a work group
      xt3d_rlEnableShader sLogicProgram
      xt3d_rlBindShaderBuffer sGridA, 1
      xt3d_rlBindShaderBuffer sGridB, 2
      xt3d_rlComputeShaderDispatch kGolWidth div 16, kGolWidth div 16, 1
      xt3d_rlDisableShader
      put sGridA into tTemp   -- swap: B is now this generation
      put sGridB into sGridA
      put tTemp into sGridB
   end if
   xt3d_rlBindShaderBuffer sGridA, 1
   xt3d_SetShaderValueFloats sRender, sResLoc, 2, kGolWidth, kGolWidth, 0, 0   -- SHADER_UNIFORM_VEC2
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 0,0,0,0   -- BLANK
   if sOK then
      xt3d_BeginShaderMode sRender
      xt3d_DrawTexture sCanvas, 0, 0, 255,255,255,255   -- WHITE
      xt3d_EndShaderMode
   else
      xt3d_DrawText sNoComputeText, 10, 60, 20, 230,41,55,255   -- RED
   end if
   xt3d_DrawRectangleLines xt3d_GetMouseX() - sBrush div 2, xt3d_GetMouseY() - sBrush div 2, sBrush, sBrush, 230,41,55,255   -- RED
   xt3d_DrawText "Use Mouse wheel to increase/decrease brush size", 10, 10, 20, 255,255,255,255   -- WHITE
   xt3d_DrawFPS xt3d_GetScreenWidth() - 100, 10
end xtExDraw

on xtExFree
   if sGridA is empty then exit xtExFree
   xt3d_rlUnloadShaderBuffer sGridA
   xt3d_rlUnloadShaderBuffer sGridB
   xt3d_rlUnloadShaderBuffer sTransBuffer
   xt3d_rlUnloadShader sLogicShader
   xt3d_rlUnloadShader sTransShader
   xt3d_rlUnloadShaderProgram sTransProgram
   xt3d_rlUnloadShaderProgram sLogicProgram
   xt3d_UnloadTexture sCanvas
   xt3d_UnloadShader sRender
   put empty into sGridA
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
