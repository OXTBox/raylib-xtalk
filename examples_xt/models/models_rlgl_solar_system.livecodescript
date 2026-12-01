script "models_rlgl_solar_system"
-- ===========================================================================================
-- models_rlgl_solar_system: our xTalk version of the raylib example "models_rlgl_solar_system" (models/models_rlgl_solar_system.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: the sun, the earth turning and circling it, the moon circling the earth: one sphere shape placed three times with rlgl's matrix stack (rlPushMatrix, rlRotatef, rlTranslatef, rlScalef, rlPopMatrix).
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py models_rlgl_solar_system
--
-- Original example: raylib [models] example "models_rlgl_solar_system"
--   Copyright (c) 2018-2025 Ramon Santamaria (@raysan5), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib models rlgl solar system - Esc in the raylib window ends it"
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

constant kSunRadius = 4
constant kEarthRadius = 0.6
constant kEarthOrbit = 8
constant kMoonRadius = 0.16
constant kMoonOrbit = 1.5
constant kSpeed = 0.2

local sCamera, sSphere, sEarthRot, sEarthOrbit, sMoonRot, sMoonOrbit

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [models] example - rlgl solar system (xTalk)"
   xt3d_ClearWindowState 128
   put xt3d_CameraCreate(16, 16, 16, 0, 0, 0, 0, 1, 0, 45, 0) into sCamera
   put 0 into sEarthRot
   put 0 into sEarthOrbit
   put 0 into sMoonRot
   put 0 into sMoonOrbit
   put xtSphereVertices() into sSphere   -- worked out once: the matrix stack moves and sizes it
end xtExSetup

-- the corners of raylib's DrawSphereBasic (a unit sphere, 16 rings x 16 slices), three numbers a vertex
function xtSphereVertices
   local i, j, tOut, tRing
   repeat with i = 0 to 17   -- rings + 2
      repeat with j = 0 to 15
         put xtPt(i, j) && xtPt(i + 1, j + 1) && xtPt(i + 1, j) && xtPt(i, j) && xtPt(i, j + 1) && xtPt(i + 1, j + 1) & " " after tOut
      end repeat
   end repeat
   return tOut
end xtSphereVertices

-- ring i, slice j of the unit sphere as "x,y,z"
function xtPt i, j
   local a, b
   put (270 + 180 / 17 * i) * pi / 180 into a
   put j * 360 / 16 * pi / 180 into b
   return cos(a) * sin(b) & "," & sin(a) & "," & cos(a) * cos(b)
end xtPt

command xtSphere r, g, b
   get xt3d_rlCheckRenderBatchLimit((16 + 2) * 16 * 6)   -- room for the whole sphere in this batch
   xt3d_rlBegin 4   -- RL_TRIANGLES
   xt3d_rlColor4ub r, g, b, 255
   xt3d_rlVertexList 3, sSphere   -- 1728 vertices in one call
   xt3d_rlEnd
end xtSphere

on xtExUpdate
   add 5 * kSpeed to sEarthRot
   add 365 / 360 * (5 * kSpeed) * kSpeed to sEarthOrbit
   add 2 * kSpeed to sMoonRot
   add 8 * kSpeed to sMoonOrbit
end xtExUpdate

on xtExDraw
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sCamera
   xt3d_rlPushMatrix
   xt3d_rlScalef kSunRadius, kSunRadius, kSunRadius
   xtSphere 255, 203, 0   -- the sun, GOLD
   xt3d_rlPopMatrix

   xt3d_rlPushMatrix
   xt3d_rlRotatef sEarthOrbit, 0, 1, 0   -- earth's orbit around the sun
   xt3d_rlTranslatef kEarthOrbit, 0, 0
   xt3d_rlPushMatrix
   xt3d_rlRotatef sEarthRot, 0.25, 1, 0  -- earth turning
   xt3d_rlScalef kEarthRadius, kEarthRadius, kEarthRadius
   xtSphere 0, 121, 241   -- the earth, BLUE
   xt3d_rlPopMatrix
   xt3d_rlRotatef sMoonOrbit, 0, 1, 0    -- moon's orbit around the earth
   xt3d_rlTranslatef kMoonOrbit, 0, 0
   xt3d_rlRotatef sMoonRot, 0, 1, 0
   xt3d_rlScalef kMoonRadius, kMoonRadius, kMoonRadius
   xtSphere 200, 200, 200   -- the moon, LIGHTGRAY
   xt3d_rlPopMatrix

   xt3d_DrawCircle3D 0, 0, 0, kEarthOrbit, 1, 0, 0, 90, 230,41,55,127   -- Fade(RED, 0.5)
   xt3d_DrawGrid 20, 1
   xt3d_EndMode3D
   xt3d_DrawText "EARTH ORBITING AROUND THE SUN!", 400, 10, 20, 190,33,55,255   -- MAROON
   xt3d_DrawFPS 10, 10
end xtExDraw

on xtExFree
   if sCamera > 0 then xt3d_CameraFree sCamera
   put 0 into sCamera
   put empty into sSphere
end xtExFree
