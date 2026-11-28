script "textures_framebuffer_rendering"
-- ===========================================================================================
-- textures_framebuffer_rendering: our xTalk version of the raylib example "textures_framebuffer_rendering" (textures/textures_framebuffer_rendering.c)
-- Engine 2 (xt3d): xTalk calls the xt3d bridge, raylib draws in its own window.
--
-- What it shows: two render textures side by side: a free observer camera watching an orbiting subject camera (its view prism drawn), plus a zoomed crop.
-- Keys: mouse look, WASD, wheel = zoom (observer), R = look at the cube again.
--       Esc or the raylib window's close box ends it; closing this small stack ends it too.
--
-- How to run (Windows, LiveCode 9.6.3 / OXT with the xt3d extension):
--   1. Load xt3d once: Tools > Extension Builder > open C:\xt3d\extension\xt3d.lcb > Test.
--   2. Stop any other xt3d view (test bench, another example): only one raylib window at a time.
--   3. File > Open Stack > this file. The example starts by itself.
--      Run it again: type  xtExStart  in the Message Box; stop: xtExStop
-- Also runs in the Python engine, hidden: xtalk_py/tools/run_example_xt.py textures_framebuffer_rendering
--
-- Original example: raylib [textures] example "textures_framebuffer_rendering"
--   Copyright (c) 2026 Jack Boakes (@jackboakes), zlib/libpng licence. Thanks to the raylib contributors:
--   raylib is free to use, copy and change. This xTalk version: GPL-3.0, xAction 2026.
-- Colours are raylib's named colours spelled as r,g,b,a numbers (the name is in the comment).
-- ===========================================================================================

constant kFrameMS = 16   -- about 60 frames a second; LiveCode's send timer drives the loop

local sRunning

-------------------------------------------------------------------------- the frame loop
-- (the same in every example: start, stop, one frame; the example's own part is below)

on openStack
   set the title of me to "FOR OWNER | raylib textures framebuffer rendering - Esc in the raylib window ends it"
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

constant kFree = 1, kOrbital = 2   -- CAMERA_FREE, CAMERA_ORBITAL
constant kSplit = 400, kH = 450, kCapture = 128
local sObserver, sSubject, sRtObserver, sRtSubject, sTexObserver, sTexSubject

on xtExSetup
   xt3d_InitWindow 800, 450, "raylib [textures] example - framebuffer rendering (xTalk)"
   xt3d_ClearWindowState 128   -- FLAG_WINDOW_HIDDEN off: make sure it shows
   put xt3d_CameraCreate(5, 5, 5, 0, 0, 0, 0, 1, 0, 45, 0) into sSubject
   put xt3d_CameraCreate(10, 10, 10, 0, 0, 0, 0, 1, 0, 45, 0) into sObserver
   put xt3d_LoadRenderTexture(kSplit, kH) into sRtObserver
   put xt3d_RenderTextureGetTexture(sRtObserver) into sTexObserver
   put xt3d_LoadRenderTexture(kSplit, kH) into sRtSubject
   put xt3d_RenderTextureGetTexture(sRtSubject) into sTexSubject
   xt3d_DisableCursor
end xtExSetup

-- the subject camera's view as a prism: lines from the camera to the four corners of its far plane.
-- The C finds the corners by inverting view x projection; the same corners straight from the camera:
-- far plane at the target's distance, half height = distance * tan(fovy / 2), half width = that * aspect.
on xtExDrawCameraPrism pCamera, pAspect
   local tC, tP, tT, tF, tR, tU, tLen, tHH, tHW, tCorner, tCorners, tSX, tSY
   put xt3d_CameraGet(pCamera) into tC   -- px,py,pz,tx,ty,tz,ux,uy,uz,fovy,...
   put item 1 to 3 of tC into tP
   put item 4 to 6 of tC into tT
   repeat with i = 1 to 3
      put item i of tT - item i of tP into item i of tF
   end repeat
   put sqrt(item 1 of tF ^ 2 + item 2 of tF ^ 2 + item 3 of tF ^ 2) into tLen
   repeat with i = 1 to 3
      divide item i of tF by tLen
   end repeat
   put xtExUnit(xtExCross(tF, item 7 to 9 of tC)) into tR
   put xtExCross(tR, tF) into tU
   put tLen * tan(item 10 of tC * pi / 180 / 2) into tHH
   put tHH * pAspect into tHW
   repeat for each item tS in "-1 -1,1 -1,1 1,-1 1"   -- bottom left, bottom right, top right, top left
      put word 1 of tS into tSX
      put word 2 of tS into tSY
      repeat with i = 1 to 3
         put item i of tP + item i of tF * tLen + item i of tR * tHW * tSX + item i of tU * tHH * tSY into item i of tCorner
      end repeat
      put tCorner into tCorners[the number of lines of the keys of tCorners + 1]
   end repeat
   repeat with i = 1 to 4
      put tCorners[i mod 4 + 1] into tS
      xt3d_DrawLine3D item 1 of tCorners[i], item 2 of tCorners[i], item 3 of tCorners[i], \
            item 1 of tS, item 2 of tS, item 3 of tS, 0,228,48,255   -- GREEN
      xt3d_DrawLine3D item 1 of tP, item 2 of tP, item 3 of tP, \
            item 1 of tCorners[i], item 2 of tCorners[i], item 3 of tCorners[i], 0,228,48,255
   end repeat
end xtExDrawCameraPrism

function xtExCross a, b
   return (item 2 of a * item 3 of b - item 3 of a * item 2 of b), \
         (item 3 of a * item 1 of b - item 1 of a * item 3 of b), \
         (item 1 of a * item 2 of b - item 2 of a * item 1 of b)
end xtExCross

function xtExUnit a
   local tL
   put sqrt(item 1 of a ^ 2 + item 2 of a ^ 2 + item 3 of a ^ 2) into tL
   if tL = 0 then return a
   return item 1 of a / tL, item 2 of a / tL, item 3 of a / tL
end xtExUnit

on xtExUpdate
   local tC
   xt3d_UpdateCamera sObserver, kFree
   xt3d_UpdateCamera sSubject, kOrbital
   if xt3d_IsKeyPressed(82) then   -- KEY_R: the observer looks at the cube again
      put xt3d_CameraGet(sObserver) into tC
      xt3d_CameraSet sObserver, item 1 of tC, item 2 of tC, item 3 of tC, 0, 0, 0, \
            item 7 of tC, item 8 of tC, item 9 of tC, item 10 of tC, item 11 of tC
   end if
end xtExUpdate

on xtExDraw
   xt3d_BeginTextureMode sRtObserver
   xt3d_ClearBackground 245,245,245,255   -- RAYWHITE
   xt3d_BeginMode3D sObserver
   xt3d_DrawGrid 10, 1
   xt3d_DrawCube 0, 0, 0, 2, 2, 2, 255,203,0,255   -- GOLD
   xt3d_DrawCubeWires 0, 0, 0, 2, 2, 2, 255,109,194,255   -- PINK
   xtExDrawCameraPrism sSubject, kSplit / kH
   xt3d_EndMode3D
   xt3d_DrawText "Observer View", 10, kH - 30, 20, 0,0,0,255
   xt3d_DrawText "WASD + Mouse to Move", 10, 10, 20, 80,80,80,255   -- DARKGRAY
   xt3d_DrawText "Scroll to Zoom", 10, 30, 20, 80,80,80,255
   xt3d_DrawText "R to Reset Observer Target", 10, 50, 20, 80,80,80,255
   xt3d_EndTextureMode

   xt3d_BeginTextureMode sRtSubject
   xt3d_ClearBackground 245,245,245,255
   xt3d_BeginMode3D sSubject
   xt3d_DrawCube 0, 0, 0, 2, 2, 2, 255,203,0,255
   xt3d_DrawCubeWires 0, 0, 0, 2, 2, 2, 255,109,194,255
   xt3d_DrawGrid 10, 1
   xt3d_EndMode3D
   xt3d_DrawRectangleLines 136, 161, kCapture, kCapture, 0,228,48,255   -- centred: (400 - 128) / 2, (450 - 128) / 2
   xt3d_DrawText "Subject View", 10, kH - 30, 20, 0,0,0,255
   xt3d_EndTextureMode

   xt3d_ClearBackground 0,0,0,255
   xt3d_DrawTexturePro sTexObserver, 0, 0, kSplit, -kH, 0, 0, kSplit, kH, 0, 0, 0, 255,255,255,255
   xt3d_DrawTexturePro sTexSubject, 0, 0, kSplit, -kH, kSplit, 0, kSplit, kH, 0, 0, 0, 255,255,255,255
   xt3d_DrawTexturePro sTexSubject, (kSplit - kCapture) / 2, (kH - kCapture) / 2, kCapture, -kCapture, \
         kSplit + 20, 20, kCapture, kCapture, 0, 0, 0, 255,255,255,255   -- the zoomed crop
   xt3d_DrawRectangleLinesEx kSplit + 20, 20, kCapture, kCapture, 2, 0,0,0,255
   xt3d_DrawLine kSplit, 0, kSplit, kH, 0,0,0,255
end xtExDraw

on xtExFree
   if sRtObserver > 0 then xt3d_UnloadRenderTexture sRtObserver
   if sRtSubject > 0 then xt3d_UnloadRenderTexture sRtSubject
   if sObserver > 0 then xt3d_CameraFree sObserver
   if sSubject > 0 then xt3d_CameraFree sSubject
end xtExFree
