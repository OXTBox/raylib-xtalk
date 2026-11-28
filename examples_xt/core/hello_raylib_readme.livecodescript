script "hello_raylib"
on openStack
   xt3d_InitWindow 800, 450, "raylib [core] example - basic window"
   send "frame" to me in 16 milliseconds
end openStack

on frame
   if xt3d_WindowShouldClose() then
      xt3d_CloseWindow
      exit frame
   end if
   xt3d_BeginDrawing
   xt3d_ClearBackground 245, 245, 245, 255   -- RAYWHITE
   xt3d_DrawText "Congrats! You created your first window!", 190, 200, 20, 200, 200, 200, 255   -- LIGHTGRAY
   xt3d_EndDrawing
   send "frame" to me in 16 milliseconds
end frame
