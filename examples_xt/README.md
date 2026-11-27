# examples_xt: our xTalk versions of the raylib examples

Engine 2 (xt3d). Each file is one official raylib example rewritten in xTalk: the same window, keys
and drawing, with raylib's calls made through the xt3d bridge (`DrawCube` becomes `xt3d_DrawCube`).
The plan, the list of all 227 examples and what each still needs:
`reference/raylib_examples/PLAN_OUR_EXAMPLES.md`.

## Run one (Windows)

1. Load xt3d: Tools > Extension Builder > open `C:\xt3d\extension\xt3d.lcb` > Test.
2. Close the test bench view or any other xt3d window (one raylib window at a time).
3. File > Open Stack > pick an example, e.g.
   `\\wsl$\Ubuntu\home\igame3d\projects\xt3D_Raylib_Livecode_Bridge\examples_xt\core\core_basic_window.livecodescript`.
   It opens raylib's window and starts. Esc (in the raylib window) ends it; close the small stack to free it.
   Again: type `xtExStart` in the Message Box. Choose "Don't Save" if LiveCode asks when closing.

| example | shows | keys |
|---|---|---|
| core/core_basic_window | the smallest program | - |
| core/core_input_keys | keyboard | arrows |
| core/core_input_mouse | mouse position and buttons | mouse buttons, H |
| core/core_3d_camera_mode | first 3D scene | - |
| core/core_3d_camera_free | raylib's free camera | mouse look, WASD, wheel, Z |
| core/core_2d_camera | 2D camera follow, zoom, rotate | Left/Right, A/S, wheel, R |
| core/core_3d_picking | mouse ray against a box | left click; right click = camera control |
| shapes/shapes_basic_shapes | 2D shapes | - |
| shapes/shapes_bouncing_ball | ball, gravity, pause | Space, G |
| models/models_geometric_shapes | 3D shapes | - |

## Check here (WSL, no window)

`python3 -I tools/check_examples_xt.py`: compiles on the LiveCode 9.6.3 server, every `xt3d_` call matches
the manifest (name, number of arguments, function or command), and a stand-in run of setup + six frames.
The real picture and input are only tested in raylib's window on Windows.

Credit: the originals are raylib examples by Ramon Santamaria (@raysan5) and the raylib contributors,
zlib/libpng licence. Our xTalk versions: GPL-3.0, xAction 2026.
