# raylib examples kept for reference

Official raylib examples (zlib/libpng licence, Ramon Santamaria: free to keep and copy from).
Owner's inbox, 26 Nov 2026.

| File | What it shows | xt3d calls it needs |
|---|---|---|
| core_3d_camera_first_person.c | camera modes: 1 free, 2 first person, 3 third person, 4 orbital; P = isometric (orthographic) and back; DisableCursor for mouse look; WASD/Space/Ctrl move | UpdateCamera, DisableCursor, BeginMode3D, DrawCube(Wires), DrawPlane: all in xt3d already. CameraYaw / CameraPitch (rcamera.h, used by P) are NOT in xt3d: rcamera.h is outside raylib.h |

All 227 examples are surveyed in `PLAN_OUR_EXAMPLES.md` (what xt3d can do today, what is missing, the order of work); our versions go in `examples_xt/`.
