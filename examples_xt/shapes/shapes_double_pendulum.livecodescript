script "shapes_double_pendulum"
-- ===========================================================================================
-- shapes_double_pendulum: our xTalk version of the raylib example "shapes_double_pendulum" (shapes/shapes_double_pendulum.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: a double pendulum swinging (30 small physics steps a frame), its tip leaving a fading red trail.
-- Keys: none.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py shapes_double_pendulum
--
-- Original example: raylib [shapes] example "shapes_double_pendulum"
--   Copyright (c) 2025 JoeCheong (@Joecheong2006), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib shapes double pendulum - Esc in the raylib window ends it"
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

constant kSteps = 30
constant kG = 9.81
constant kLen1 = 15
constant kLen2 = 15
constant kMass1 = 0.2
constant kMass2 = 0.1
constant kThick = 20

local sTheta1, sTheta2, sW1, sW2, sPrevX, sPrevY, sTarget, sTexture

on xtExSetup
   local tEnd
   xt3d_SetConfigFlags 8192   -- FLAG_WINDOW_HIGHDPI (only before the window opens)
   xt3d_InitWindow 800, 450, "raylib [shapes] example - double pendulum (xTalk)"
   xt3d_ClearWindowState 128
   put 170 * pi / 180 into sTheta1
   put 0 into sTheta2
   put 0 into sW1
   put 0 into sW2
   put xtExTip(sTheta1, sTheta2) into tEnd
   put item 1 of tEnd + 400 into sPrevX
   put item 2 of tEnd + 225 - 100 into sPrevY
   put xt3d_LoadRenderTexture(800, 450) into sTarget
   put xt3d_RenderTextureGetTexture(sTarget) into sTexture
   xt3d_SetTextureFilter sTexture, 1   -- TEXTURE_FILTER_BILINEAR
end xtExSetup

-- the end of one arm, from where it hangs (10 pixels a unit of length)
function xtExArm pLen, pTheta
   return 10 * pLen * sin(pTheta), 10 * pLen * cos(pTheta)
end xtExArm

-- the tip of the second arm, from the top pivot
function xtExTip pTheta1, pTheta2
   local tA, tB
   put xtExArm(kLen1, pTheta1) into tA
   put xtExArm(kLen2, pTheta2) into tB
   return item 1 of tA + item 1 of tB, item 2 of tA + item 2 of tB
end xtExTip

on xtExUpdate
   local i, tStep, tStep2, tD, tSinD, tCosD, tCos2D, tWW1, tWW2, tA1, tA2, tL1, tL2, tTotal, tBelow, tEnd, tX, tY
   put kLen1 * 0.1 into tL1   -- the physics uses shorter arms than the drawing (lengthScaler 0.1)
   put kLen2 * 0.1 into tL2
   put kMass1 + kMass2 into tTotal
   put xt3d_GetFrameTime() / kSteps into tStep
   put tStep * tStep into tStep2
   repeat with i = 1 to kSteps
      put sTheta1 - sTheta2 into tD
      put sin(tD) into tSinD
      put cos(tD) into tCosD
      put cos(2 * tD) into tCos2D
      put sW1 * sW1 into tWW1
      put sW2 * sW2 into tWW2
      put tL1 * (2 * kMass1 + kMass2 - kMass2 * tCos2D) into tBelow
      put (-kG * (2 * kMass1 + kMass2) * sin(sTheta1) - kMass2 * kG * sin(sTheta1 - 2 * sTheta2) \
            - 2 * tSinD * kMass2 * (tWW2 * tL2 + tWW1 * tL1 * tCosD)) / tBelow into tA1
      put (2 * tSinD * (tWW1 * tL1 * tTotal + kG * tTotal * cos(sTheta1) + tWW2 * tL2 * kMass2 * tCosD)) \
            / (tL2 * (2 * kMass1 + kMass2 - kMass2 * tCos2D)) into tA2
      add sW1 * tStep + 0.5 * tA1 * tStep2 to sTheta1
      add sW2 * tStep + 0.5 * tA2 * tStep2 to sTheta2
      add tA1 * tStep to sW1
      add tA2 * tStep to sW2
   end repeat
   put xtExTip(sTheta1, sTheta2) into tEnd
   put item 1 of tEnd + 400 into tX
   put item 2 of tEnd + 225 - 100 into tY

   xt3d_BeginTextureMode sTarget
   xt3d_DrawRectangle 0, 0, 800, 450, 0,0,0,2   -- Fade(BLACK, 0.01): the old trail fades a little each frame
   xt3d_DrawCircleV sPrevX, sPrevY, 2, 230,41,55,255   -- RED
   xt3d_DrawLineEx sPrevX, sPrevY, tX, tY, 4, 230,41,55,255
   xt3d_EndTextureMode
   put tX into sPrevX
   put tY into sPrevY
end xtExUpdate

on xtExDraw
   local tArm
   xt3d_ClearBackground 0,0,0,255   -- BLACK
   xt3d_DrawTextureRec sTexture, 0, 0, 800, -450, 0, 0, 255,255,255,255   -- the trail, upright
   xt3d_DrawRectanglePro 400, 225 - 100, 10 * kLen1, kThick, 0, kThick * 0.5, 90 - sTheta1 * 180 / pi, \
         245,245,245,255   -- RAYWHITE
   put xtExArm(kLen1, sTheta1) into tArm
   xt3d_DrawRectanglePro 400 + item 1 of tArm, 225 - 100 + item 2 of tArm, 10 * kLen2, kThick, 0, kThick * 0.5, \
         90 - sTheta2 * 180 / pi, 245,245,245,255
end xtExDraw

on xtExFree
   if sTarget > 0 then xt3d_UnloadRenderTexture sTarget
   put 0 into sTarget
end xtExFree
