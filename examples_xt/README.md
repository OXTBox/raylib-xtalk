# examples_xt: our xTalk versions of the raylib examples

Engine 2 (xt3d). Each file is one official raylib example rewritten in xTalk: the same window, keys
and drawing, with raylib's calls made through the xt3d bridge (`DrawCube` becomes `xt3d_DrawCube`).
The plan, the list of all 227 examples and what each still needs:
`reference/raylib_examples/PLAN_OUR_EXAMPLES.md`.

## The Examples browser (start here)

File > Open Stack > `\\wsl$\Ubuntu\home\igame3d\projects\xt3D_Raylib_Livecode_Bridge\examples_xt\ExamplesBrowser.livecodescript`.
All 227 raylib examples in one list (category menu, "built only"); the built ones show what they do and their
keys, the others what they still need. **Run in xt3d** opens the example here (load xt3d first, as below);
**Run in Python** plays the same file in the Python engine (not yet tried from Windows: a command prompt may flash) in its own window at 200,32 (through WSL:
`xtalk_py/tools/play_example_xt.sh`); double-click = Run in xt3d. The browser itself also runs in the Python engine:
`cd ~/projects/xtalk_py && .venv/bin/python -I tools/run_example_xt.py --browser`.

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
| core/core_scissor_test | drawing only inside a box | S, mouse |
| core/core_window_should_close | asking before closing | Esc, Y/N |
| core/core_3d_camera_split_screen | two cameras, two render textures | W/S, Up/Down |
| core/core_render_texture | drawing into a texture, turning it | - |
| core/core_basic_screen_manager | logo, title, gameplay, ending screens | Enter |
| core/core_input_actions | actions mapped to keys and gamepad | WASD, Space, Tab |
| shapes/shapes_logo_raylib | the logo from shapes | - |
| shapes/shapes_mouse_trail | fading trail behind the mouse | mouse |
| shapes/shapes_lines_bezier | bezier curve, draggable ends | left drag |
| shapes/shapes_rectangle_scaling | resize by the corner | left drag |
| shapes/shapes_colors_palette | the 21 named colours | Space, mouse |
| shapes/shapes_following_eyes | eyes follow the mouse | mouse |
| shapes/shapes_ellipse_collision | two ellipses touching | A/B, mouse |
| shapes/shapes_double_pendulum | double pendulum with a trail | - |
| models/models_orthographic_projection | perspective vs orthographic | Space |
| models/models_box_collisions | box against box and sphere | arrows |
| models/models_basic_voxel | 8x8x8 voxels, click to remove | mouse look, WASD, left click |
| models/models_waving_cubes | 3375 rainbow cubes waving | - |
| textures/textures_image_generation | 9 generated pictures | left click, Right |
| textures/textures_mouse_painting | painting, saving a PNG beside the stack | mouse, wheel, C, S |
| core/core_input_mouse_wheel | the wheel moves a box | wheel |
| core/core_random_values | a random number every 2 s | - |
| core/core_delta_time | frame time vs fixed steps, frame rate you set | wheel, R |
| core/core_world_screen | a label following a 3D cube | mouse, WASD |
| core/core_2d_camera_split_screen | two 2D cameras side by side | WASD, arrows |
| shapes/shapes_collision_area | the overlap of two boxes | mouse, Space |
| shapes/shapes_math_angle_rotation | fixed angles and a turning line | - |
| shapes/shapes_polygon_lines | outlines at any thickness | Up/Down |
| shapes/shapes_easings_ball | elastic and cubic easing | Enter, R |
| shapes/shapes_easings_rectangles | shrinking, turning squares | Space |
| shapes/shapes_starfield_effect | stars rushing at you | wheel, Space |
| shapes/shapes_logo_raylib_anim | the logo drawn as an animation | R |
| shapes/shapes_dashed_line | a dashed line to the mouse | arrows, C |
| shapes/shapes_lines_drawing | rainbow line drawing | mouse, wheel |
| shapes/shapes_clock_of_clocks | the time made of 144 small clocks | Space |
| models/models_tesseract_view | a 4D cube turning | - |
| shapes/shapes_bullet_hell | rings of bullets, texture or circles | arrows/WASD, Z/X, Space, Enter, C |
| shapes/shapes_simple_particles | water, smoke, fire particles | arrows, left mouse |
| shapes/shapes_easings_box | five easings on one box | Space |
| shapes/shapes_ball_physics | throwable bouncing balls | mouse, wheel |
| core/core_3d_camera_first_person | camera modes in a room of columns | mouse, WASD, 1-4, P, wheel |
| text/text_format_text | numbers formatted into text | - |
| shapes/shapes_vector_angle | angle between vectors, or of a line | mouse, right drag, Space |
| core/core_2d_camera_platformer | platformer, five camera follow modes | arrows, Space, wheel, R, C |
| core/core_smooth_pixelperfect | a pixel world scaled up, smooth camera | S, O |
| textures/textures_fog_of_war | fog of war with soft edges | arrows |
| core/core_window_letterbox | a fixed game picture in a resizable window | Space, resize |
| shapes/shapes_drag_puzzle | drag shapes into their outlines | left drag |
| shapes/shapes_penrose_tile | a Penrose tiling from an L-system | Up/Down |
| shaders/shaders_eratosthenes_sieve | primes found by a shader (matches raylib's screenshot) | - |
| shaders/shaders_julia_set | Julia set fractal, values sent from xTalk | 1-6, arrows, Space, mouse, R, F1 |
| shaders/shaders_texture_rendering | a blank texture painted by a shader | - |
| shaders/shaders_multi_sample2d | a shader mixing two textures | Left/Right |
| shaders/shaders_raymarching_rendering | a raymarched 3D scene, all in a shader | mouse, WASD |
| shaders/shaders_mandelbrot_set | the Mandelbrot set, six deep zooms | 1-6, Up/Down, mouse, R, F1 |
| shaders/shaders_rounded_rectangle | rounded rects, shadows, borders in one shader | - |
| shaders/shaders_texture_outline | outline round a picture's shape | wheel |
| shaders/shaders_texture_waves | a picture rippling | - |
| shaders/shaders_texture_tiling | a picture tiled 3 x 3 on a cube | mouse, wheel, Z |
| shaders/shaders_shapes_textures | default vs grayscale shader | - |
| shaders/shaders_ascii_rendering | the picture as ASCII-art characters | Left/Right |
| shaders/shaders_model_shader | a grayscale shader on a 3D model | mouse, wheel |
| shaders/shaders_custom_uniform | a swirl following the mouse | mouse |
| shaders/shaders_postprocessing | twelve full-screen looks (bloom, blur, scanlines...) | Left/Right |
| shaders/shaders_spotlight_rendering | three spotlights cut from the dark | mouse |
| models/models_heightmap_rendering | a grey picture made into hills, camera circling | - |
| models/models_rotating_cube | a textured cube turning on a slanted axis | - |
| models/models_cubicmap_rendering | a black-and-white picture made into a maze of walls | P |
| textures/textures_logo_raylib | the logo from a PNG file | - |
| textures/textures_image_loading | picture file -> image -> texture | - |
| textures/textures_to_image | texture read back into an image and made a texture again | - |
| textures/textures_background_scrolling | three street layers scrolling (parallax) | - |
| textures/textures_blend_modes | foreground over background in four blend modes | Space |
| textures/textures_particles_blending | 200 smoke puffs falling from the mouse | mouse, Space |
| textures/textures_image_rotate | the logo turned 45, 90, -90 degrees in memory | left click, Right |
| textures/textures_image_channel | a picture split into red, green, blue, alpha | - |
| textures/textures_srcrec_dstrec | one sprite frame drawn big and spinning | - |
| textures/textures_npatch_drawing | button pictures stretched by their middles | mouse |
| textures/textures_sprite_button | a three-frame sprite button with a click sound | mouse |
| textures/textures_sprite_explosion | a sprite-sheet explosion with a boom where you click | left click |
| audio/audio_sound_loading | a WAV and an OGG sound | Space, Enter |
| audio/audio_music_stream | streamed MP3 music with pan, volume, time bar | Space, P, arrows |
| audio/audio_sound_multi | one sound + nine aliases that overlap | Space |
| textures/textures_sprite_animation | a six-frame running character, speed bar | Left/Right |
| textures/textures_bunnymark | bouncing bunnies, 100 more a frame: a speed test | hold left button, P |
| textures/textures_sprite_stacking | a fake 3D booth from 122 stacked slices | A/D, wheel |
| models/models_billboard_rendering | two billboards facing the camera, one turning | - |
| core/core_text_file_loading | a text file word-wrapped in xTalk, scrolled with a 2D camera | wheel |
| models/models_yaw_pitch_roll | a WWI plane turned by pitch, yaw, roll (matrix in xTalk) | arrows, A/S |
| audio/audio_sound_positioning | a coin sound from a circling ball: volume and pan by position | mouse look, WASD |
| models/models_loading_gltf | an animated robot from a .glb file, ten animations | Left/Right |
| models/models_loading_iqm | an animated character from IQM files | arrows |
| textures/textures_tiled_drawing | a pattern tiled, scaled and turned (DrawTextureTiled in xTalk) | click, arrows, Space |
| models/models_directional_billboard | a robot billboard showing the side that faces the camera | - |
| models/models_animation_gpu_skinning | an animated glTF man skinned by a shader on the graphics card | Left/Right |
| models/models_mesh_picking | a mouse ray against ground, triangle, sphere, box, turret mesh | mouse, right click |
| text/text_writing_anim | a message typed out letter by letter | Space, Enter |
| text/text_words_alignment | one word a second, aligned in a box nine ways | arrows |
| core/core_random_sequence | bars of every height in random order (LoadRandomSequence in xTalk) | Space, Up/Down |
| core/core_window_web | raylib's web frame layout, here a plain window | - |
| core/core_undo_redo | a 26-state undo ring: move, recolour, undo, redo | arrows, Space, Ctrl+Z, Ctrl+Y |
| core/core_viewport_scaling | a game picture scaled into the window six ways | click < >, resize, mouse |
| core/core_3d_camera_fps | a first-person body: speed, jump, crouch, head bob, lean (raymath in xTalk) | mouse look, WASD, Space, Left Ctrl |
| shapes/shapes_easings_testbed | all 28 reasings.h easings (in xTalk) on a ball, one for x, one for y | arrows, Enter, Space, Q/W, A/S, T |
| textures/textures_framebuffer_rendering | an observer camera watching an orbiting camera's view prism, two render textures + a crop | mouse look, WASD, wheel, R |
| core/core_input_virtual_controls | an on-screen D-pad moving the player | hold left mouse or touch on an arrow |
| text/text_input_box | a nine-letter input box with a blinking cursor | mouse over it, type, Backspace |
| core/core_storage_values | two numbers saved beside the stack and loaded back (as text lines) | R, Enter, Space |
| text/text_strings_management | text pieces to grab, throw, slice, shatter, glue, split at a typed letter | left drag, right click, Shift, Ctrl, middle click, 1-6, letters |
| **round 1 (30 Nov): these 14 need the new bridge calls, so the rebuilt xt3d.dll (see below)** | | |
| text/text_font_spritefont | three custom sprite fonts at their own size (FontInfo) | - |
| text/text_sprite_fonts | raylib's eight free sprite fonts at twice their size | - |
| text/text_animations | text waving, flashing, shaking glyph by glyph | Q/E, A/D, W/S, Z/X |
| textures/textures_image_drawing | a cat cropped, flipped, drawn onto parrots, text added, one texture | - |
| core/core_directory_files | a folder browser (raygui list view in xTalk) | click a folder, "<", wheel |
| shaders/shaders_basic_lighting | four coloured point lights (rlights.h in xTalk) | Y, R, G, B |
| shaders/shaders_fog_rendering | fog by distance through a lighting shader | Up/Down |
| shaders/shaders_simple_mask | a mask texture (emission map via shader.locs) cutting plasma | mouse look, WASD |
| shaders/shaders_palette_switch | grey levels as palette indexes (ivec3 array, SetShaderValueV) | Left/Right |
| shaders/shaders_cel_shading | toon bands and an inverted-hull outline on a car | Z, C, Q/E |
| shaders/shaders_normalmap_rendering | a normal map on tiles under a moving light | WASD, Up/Down, N |
| shaders/shaders_lights_bloom | eight lights (vec3 arrays) + bloom post-process | - |
| models/models_loading_vox | four MagicaVoxel models, centred and lit | left click, middle drag, wheel, arrows |
| models/models_animation_blending | a robot blending walk into run (UpdateModelAnimationEx) | Space, P, lists, sliders |
| **round 2 (30 Nov night): these 11 need the round-2 bridge (rlgl immediate mode), so the rebuilt xt3d.dll** | | |
| core/core_2d_camera_mouse_zoom | zoom toward the mouse; the grid laid flat with the matrix stack | 1/2, left drag, wheel or right drag |
| shapes/shapes_rlgl_triangle | a triangle vertex by vertex, one colour a corner | drag corners, Space, Left/Right, R |
| shapes/shapes_rlgl_color_wheel | a colour wheel of rlgl triangles; pick a colour | left drag, wheel, Up/Down, Space, Ctrl+C |
| shapes/shapes_rectangle_advanced | rounded rectangles with a colour fade (shapes kept as vertex lists) | - |
| models/models_textured_cube | two cubes of textured quads (whole picture / a quarter) | - |
| models/models_rlgl_solar_system | sun, earth, moon: one sphere placed by the matrix stack | - |
| textures/textures_polygon_drawing | a spinning ten-sided cut of a picture | - |
| textures/textures_textured_curve | a road texture along a Bezier curve | drag points, Space, +/-, Left/Right |
| textures/textures_magnifying_glass | a magnifying glass showing hidden bunnies (custom blend) | mouse |
| textures/textures_portal_window | an arch that is a window into another place (off-centre projection) | mouse look, WASD |
| shaders/shaders_hot_reloading | edit resources/shaders/glsl330/reload.fs while it runs | click, A, mouse |
| **round 3 (30 Nov late night): these 8 need the round-3 bridge (framebuffers, texture slots, vertex buffers), so the rebuilt xt3d.dll** | | |
| shaders/shaders_vertex_displacement | a plane lifted by a Perlin noise texture on slot 1 | WASD + mouse |
| shaders/shaders_depth_writing | a shader writes its own depth (render texture with a depth texture) | - |
| shaders/shaders_depth_rendering | the depth buffer drawn as grey | WASD + mouse, Z |
| shaders/shaders_hybrid_rendering | ray-marched shapes and drawn cubes in one depth buffer | - |
| shaders/shaders_shadowmap_rendering | a walking robot and a cube cast shadows (shadow map) | arrows, F |
| shaders/shaders_deferred_rendering | four point lights over a G-buffer; 1-3 show its textures | Y R G B, 1-4 |
| shaders/shaders_lightmap_rendering | a floor lit by a 16 x 16 lightmap (second texture coordinates) | - |
| models/models_skybox_rendering | a skybox; H: a panorama turned into a cubemap on the GPU | WASD + mouse, H, drop a .png (round 7) |
| **round 4 (30 Nov late night): these 10 need the round-4 bridge (fonts with chosen characters), so the rebuilt xt3d.dll** | | |
| text/text_font_loading | a BMFont and a TTF made with 250 characters, accents included | hold Space |
| textures/textures_image_text | text drawn into a picture with a TTF font | hold Space (atlas) |
| text/text_unicode_ranges | one font reloaded with Latin, Greek, Cyrillic, CJK ranges | 0-4 |
| text/text_codepoints_loading | a font with only the 49 characters a Japanese poem needs | Space, Left/Right |
| text/text_rectangle_bounds | text wrapped inside a box you can resize | Space, drag the corner |
| text/text_inline_styling | colour codes inside the text ([cRRGGBBAA], [b...], [r]) | - |
| text/text_unicode_emojis | emojis from a font; click one for a message in 13 languages | click, Space |
| text/text_font_sdf | a signed distance field font stays sharp when big | wheel, hold Space |
| text/text_font_filters | point / bilinear / trilinear filters on a font atlas | wheel, 1 2 3, Left/Right, drop a .ttf (round 7) |
| text/text_3d_drawing | text as quads in 3D: waves, layers, typing | type, arrows, Home/End, Tab, F1-F3, click, drop a .ttf/.fnt (round 7) |
| **round 5 (30 Nov): these 8 need the round-5 bridge (pixels in and out as bytes), so the rebuilt xt3d.dll** | | |
| textures/textures_gif_player | an animated GIF, one frame at a time into one texture | Left/Right |
| textures/textures_image_kernel | a cat sharpened, edge-found and blurred by 3x3 kernels | - |
| textures/textures_raw_data | a raw picture file, and a checked texture made byte by byte in script | - |
| models/models_first_person_maze | walk in a maze; the map picture's bytes say where the walls are | WASD + mouse |
| textures/textures_image_processing | a picture processed on the CPU, its bytes round-tripped through the script | click, Up/Down |
| textures/textures_cellular_automata | one-dimensional automata (rule 30 ...), new lines sent as bytes | click presets and bits |
| textures/textures_screen_buffer | a fire made pixel by pixel, sent up as bytes each frame | - |
| shaders/shaders_game_of_life | Conway's life on the GPU (2048 x 2048), patterns put in with UpdateTextureRec | buttons, drag, wheel |
| **round 6 (1 Dec): these 6 need the round-6 bridge (mesh arrays as number lists), so the rebuilt xt3d.dll** | | |
| models/models_mesh_generation | nine meshes made in code, one triangle filled in by the script | click, Left/Right |
| models/models_point_rendering | a cloud of coloured points: one mesh in point mode, or DrawPoint3D a point (up to 100,000; raylib 10 million) | Up/Down, Space |
| shapes/shapes_top_down_lights | lights from above, boxes cast shadows (custom blend modes) | drag, right click, F1 |
| models/models_mesh_uv_painting | paint on a sphere, cube, cylinder or torus | left paint, right drag, panel |
| models/models_procedural_decals | targets stuck onto a torus where you click (GenMeshDecal in xTalk) | click, right drag, buttons |
| models/models_decals | raylib logos stuck onto a character (GenMeshDecal in xTalk) | click, right drag, buttons |
| **round 7 (1 Dec): these 2 need the round-7 bridge (dropped files as lines), so the rebuilt xt3d.dll** | | |
| core/core_drop_files | the paths of the files dropped on the raylib window, a row each | drop files |
| models/models_loading | the castle; click it for its box; drop a model (.obj .glb .gltf .vox .iqm .m3d) or a .png | click, drop a file |
| **round 8 (1 Dec): these 7 need the round-8 bridge (point lists, hashes, music looping, instancing, map values), so the rebuilt xt3d.dll** | | |
| shapes/shapes_math_sine_cosine | an angle on the unit circle: sine, cosine, tangent, cotangent and the two waves | Angle slider, Pause |
| shapes/shapes_splines_drawing | linear, B-spline, Catmull-Rom and Bezier splines through points you drag | drag, right click, 1-4, slider |
| shapes/shapes_digital_clock | the time on seven-segment digits made of triangle strips, or an analogue face | Space |
| core/core_compute_hash | CRC32, MD5, SHA1, SHA256 and Base64 of a text | type, button |
| audio/audio_module_playing | a tracker module played once (no loop), with fading circles | Space, P, Up/Down |
| shaders/shaders_mesh_instancing | 10000 lit cubes drawn in one call | - |
| shaders/shaders_basic_pbr | an old car on a road, four lights, physically based shader | 1 2 3 4 |
| **round 9 (1 Dec): these 3 need the round-9 bridge (skeleton poses), so the rebuilt xt3d.dll** | | |
| models/models_bone_socket | the green man holds a hat, sword and shield on "socket" bones that follow his animation | T/G, F/H, 1 2 3, mouse |
| models/models_loading_m3d | an animated man from a Model 3D (.m3d) file; hold Space for his skeleton | Space, Left/Right |
| models/models_animation_blend_custom | walk and attack at once: legs from one animation, upper body from the other, blended bone by bone | Space |
| **round 10 (1 Dec): this one needs the round-10 bridge (automation events), so the rebuilt xt3d.dll** | | |
| core/core_automation_events | a small platformer: record your keys (S), play them back (A); saved as automation.rae in LiveCode's temporary folder; drop a .rae to play it | arrows, Space, R, S, A, wheel, drop |
| audio/audio_raw_stream | a sine made sample by sample in xTalk, fed to a stream | Up/Down, Left/Right |
| audio/audio_amp_envelope | a tone shaped by attack/decay/sustain/release, made in xTalk; sliders | hold Space, mouse |
| audio/audio_spectrum_visualizer | music fed by the script, its spectrum drawn by a shader (FFT in the bridge's C) | - |
| audio/audio_stream_callback | sine/square/triangle/sawtooth made by C in the bridge on raylib's sound thread, drawn | Up/Down, Left/Right |
| audio/audio_stream_effects | music with a lowpass and a delay (C in the bridge, raylib's stream processors) | Space, P, F, D |
| audio/audio_mixed_processor | everything played bent by a power (C in the bridge), volume drawn | Left/Right, Space |
| others/embedded_files_loading | a sound and a picture built from raw bytes and their numbers | Space |
| core/core_input_gamepad | a gamepad drawn live (Xbox, PlayStation or plain), axes listed, VIBRATE | Left/Right pick the pad; the pad itself |
| core/core_input_multitouch | a ball under each finger (Windows raylib counts no touch points: ball 0 follows the held mouse, ours) | touch, left mouse |
| core/core_input_gestures | raylib's gesture detector, listed | tap, double tap, hold, drag, swipe in the grey area |
| core/core_input_gestures_testbed | every gesture as a picture, a log, the angle on a protractor | as above; the two log buttons |
| core/core_highdpi_testbed | grid + monitor, window, screen, render size, display scale | Space borderless, F full screen |
| core/core_highdpi_demo | logical points against physical pixels | N next monitor, resize |
| core/core_monitor_detector | every monitor drawn to scale, the window on it | Enter next monitor |
| core/core_keyboard_testbed | a US keyboard, held keys lit (Esc does not end it: close box) | every key |
| core/core_window_flags | window states on and off (N keeps "always run" on while minimized, ours) | F R D H N M U T A V B |
| textures/textures_clipboard_image | pictures pasted from the clipboard at the mouse | Ctrl+V, R |
| core/core_custom_frame_control | the script times its own frames (send timer, not WaitTime) | Space, Up/Down |
| core/core_custom_logging | raylib's log lines in the program's own format, drawn in the window and put in the Message Box | Space logs more (ours) |
| core/core_screen_recording | the window recorded as a GIF (made in C), saved in Documents | Ctrl+R start/stop |
| core/core_vr_simulator | a VR headset simulated: two eyes, lens distortion shader | mouse, W A S D |
| others/gl_scissor_shapes | drawing clipped to a circle and a hexagon (stencil buffer) | none |
| others/raylib_opengl_interop | 1000 particles in one vertex buffer, drawn with plain OpenGL (glDrawArrays) | none |
| shaders/shaders_rlgl_compute | Game of Life on the graphics card (compute shaders; needs OpenGL 4.3 or its extensions) | left / right mouse, wheel |
| others/rlgl_standalone | a cube and grid drawn with rlgl alone (raylib only opens the window) | none |

## Files (pictures, models, shaders)

An example that loads files asks `xtExResource("name")`: first `examples_xt/<category>/resources/` (the shader
files, zlib like raylib), else raylib's own examples folder in `~/projects/LIB_BIN/raylib/6.5-dev-master/examples/`.
raylib's pictures and models are NOT copied into this public repository: some are CC-BY-NC (fudesumi, the
watermill/barracks/church models) and some have no known licence (space.png); see that folder's
`resources/LICENSE.md`. On Windows a file on `\\wsl$` is first copied to LiveCode's temporary folder
(`xt3d_examples/`), as the raylib DLL may not open `\\wsl$` paths itself.

## Sliders, checkboxes, buttons (raygui)

raylib's examples draw their controls with raygui, which the bridge does not have. Our versions draw the same
controls in xTalk: `_parts/_gui.xtinc` (raygui's default look, mouse as in raygui; `xtGuiSliderBar`,
`xtGuiCheckBox`, `xtGuiButton`, `xtGuiSpinner`, `xtGuiDropdownBox`, `xtGuiTextBox`, `xtGuiScrollPanel`...).
`tools/make_example_xt.py` adds it to the end of any example that calls `xtGui...`; handy in your own scripts too.
Since round 1 also `xtGuiListView` (GuiListViewEx) and a right-to-left `xtGuiProgressBar`.

## Lights (rlights.h)

raylib's lighting examples share `rlights.h` (up to four lights a shader reads as `lights[0..3]`). Ours:
`_parts/_lights.xtinc`: `xtLightCreate(type, "x,y,z", "x,y,z", "r,g,b,a", shader)` answers the light's number,
`sLights[n]["enabled" / "position" / "target" / "color"]` change it, `xtLightUpdate shader, n` sends it,
`xtLightsReset` at the start of a run. Added to any example that calls `xtLight...`.

## Matrices and quaternions (raymath)

Since round 9: `_parts/_raymath.xtinc`, raylib's raymath in xTalk with raymath's own formulas:
`xtMathMatrixMultiply`, `xtMathMatrixInvert`, `xtMathMatrixTranslate`, `xtMathMatrixScale`,
`xtMathQuaternionToMatrix`, `xtMathQuaternionMultiply`, `xtMathQuaternionInvert`, `xtMathQuaternionNormalize`,
`xtMathQuaternionFromAxisAngle`, `xtMathQuaternionSlerp`, `xtMathVector3Lerp`, and `xtMathPoseMatrix(pose)` (a
bone pose of 10 numbers as a matrix). Matrices are 16 numbers m0..m15 (as `xt3d_ModelGetTransform`). Checked
against Python raylib's raymath (200 random cases each: equal to float precision). Added to any example that
calls `xtMath...`.

## Check here (WSL, no window)

`python3 -I tools/check_examples_xt.py`: compiles on the LiveCode 9.6.3 server, every `xt3d_` call matches
the manifest (name, number of arguments, function or command), and a stand-in run of setup + six frames.
Second engine (28 Nov): every example also runs hidden on Python raylib 6.2, unchanged:
`cd ~/projects/xtalk_py && .venv/bin/python -I tools/run_example_xt.py core_scissor_test --keys s:30 --mouse 400,225:0`
(`--all` runs every one; pictures go to `xtalk_py/run_files/examples_xt/<name>/`). The picture in LiveCode's
own xt3d window on Windows is still the owner's check.

New example: write its own part (`xtExSetup / xtExUpdate / xtExDraw / xtExFree`) in `_parts/<name>.xtpart` (batch 2's 20 are there; the .livecodescript is what runs) and run
`python3 -I tools/make_example_xt.py PART` (header, credit line and frame loop added; see its help).

Credit: the originals are raylib examples by Ramon Santamaria (@raysan5) and the raylib contributors,
zlib/libpng licence. Our xTalk versions: GPL-3.0, xAction 2026.
