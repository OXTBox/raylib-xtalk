/* xt3d_shim.c - flat C interface between LiveCode Builder and raylib.
 *
 * LiveCode Builder binds comfortably to functions that take numbers and C strings.
 * raylib passes structs by value. This file sits between the two:
 *   - math structs (Vector3, Color, Rectangle, Matrix...) are spread into numbers
 *   - resource structs (Image, Texture, Model, Sound, Camera...) live in tables
 *     here and are referred to by positive integer handles; 0 is "invalid"
 *   - struct and text results are written to a result buffer (see xt_set);
 *     the Builder library turns that into a LiveCode string
 *
 * xt3d_generated.inc holds one wrapper per raylib function and is produced by
 * gen_xt3d.py from raylib.h. The helpers below cover what raylib exposes only
 * through struct fields or pointers.
 *
 * Build (Windows, MinGW-w64, raylib built as a static library):
 *   gcc -O2 -shared -o xt3d.dll xt3d_shim.c -DXT3D_BUILD -I<raylib>/include \
 *       -L<raylib>/lib -lraylib -lopengl32 -lgdi32 -lwinmm
 * Build (macOS):
 *   clang -O2 -dynamiclib -o libxt3d.dylib xt3d_shim.c -I<raylib>/include <raylib>/lib/libraylib.a \
 *       -framework OpenGL -framework Cocoa -framework IOKit -framework CoreVideo
 * Build (Linux):
 *   gcc -O2 -shared -fPIC -o libxt3d.so xt3d_shim.c -I<raylib>/include -L<raylib>/lib -lraylib -lm -lpthread -ldl
 *
 * All calls must come from the thread that called xt3d_InitWindow.
 */
#include "raylib.h"
#include "rlgl.h"      /* low-level render state: culling, wire mode, depth test */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <math.h>      /* sinf, powf, sqrtf: the sound makers of round 11 */

#if defined(_WIN32)
  #define XT3D_API __declspec(dllexport)
#else
  #define XT3D_API __attribute__((visibility("default")))
#endif

#define XT3D_VERSION "0.2.1"   /* gen_xt3d.py names it too (metadata version) */

/* ------------------------------------------------- the mouse taken hold of */

/* Two movements that nobody made, both read by GetMouseDelta and UpdateCamera (seen by the owner in LiveCode, 22 Dec 2026):
 * - raylib's DisableCursor / EnableCursor put raylib's mouse in the middle of the window, and the frame they are called in
 *   counts that as a movement of up to half the window.
 * - when another window has the focus (the IDE, where the person clicked "Run"), Windows does not let the pointer go to the
 *   middle. GLFW then counts on from where the pointer really is, so the first real movement carries the whole way from
 *   there to the middle: the camera swings towards the button that was clicked. The same when the pointer is first seen
 *   in a new window (raylib counts from 0,0).
 * So: no movement in the frame of the call, and none in the frame of the first report after it. From the next frame on,
 * raylib's own numbers. The names below stand for raylib's in all of this file and in xt3d_generated.inc. */
static int xt_mouse_quiet = 0;                  /* this frame's movement is not the person's */
static int xt_mouse_wait = 0;                   /* no report since the call yet */
static Vector2 xt_mouse_at;                     /* where raylib has the mouse until then */

static int xt_log_level = LOG_INFO;             /* raylib has no way to ask for it */
static void xt_SetTraceLogLevel(int level) { xt_log_level = level; SetTraceLogLevel(level); }

static void xt_mouse_expect(void) { xt_mouse_wait = 1; xt_mouse_at = GetMousePosition(); }

static void xt_mouse_polled(void)               /* raylib has just read the mouse */
{
    Vector2 p = GetMousePosition();
    xt_mouse_quiet = 0;
    if (xt_mouse_wait && (p.x != xt_mouse_at.x || p.y != xt_mouse_at.y)) { xt_mouse_wait = 0; xt_mouse_quiet = 1; }
}

static void xt_mouse_tell(Vector2 p)            /* set raylib's mouse position; the pointer does not move */
{
    AutomationEvent e = { 0 };
    e.type = 7;                                 /* rcore.c: INPUT_MOUSE_POSITION */
    e.params[0] = (int)p.x; e.params[1] = (int)p.y;
    SetTraceLogLevel(LOG_NONE);                 /* it writes a line per event into the person's log */
    PlayAutomationEvent(e);
    SetTraceLogLevel(xt_log_level);
}

static void xt_InitWindow(int width, int height, const char *title)
{
    InitWindow(width, height, title);
    xt_mouse_quiet = 0;
    if (IsWindowReady()) xt_mouse_expect();
}
static void xt_DisableCursor(void) { DisableCursor(); xt_mouse_quiet = 1; xt_mouse_expect(); }
static void xt_EnableCursor(void) { EnableCursor(); xt_mouse_quiet = 1; xt_mouse_expect(); }
static void xt_EndDrawing(void) { EndDrawing(); xt_mouse_polled(); }
static void xt_PollInputEvents(void) { PollInputEvents(); xt_mouse_polled(); }
static Vector2 xt_GetMouseDelta(void) { Vector2 none = { 0 }; return xt_mouse_quiet ? none : GetMouseDelta(); }
static void xt_UpdateCamera(Camera *camera, int mode)
{
    Vector2 now, d;
    if (!xt_mouse_quiet) { UpdateCamera(camera, mode); return; }
    now = GetMousePosition(); d = GetMouseDelta();
    xt_mouse_tell((Vector2){ now.x - d.x, now.y - d.y });
    UpdateCamera(camera, mode);
    xt_mouse_tell(now);
}
#define InitWindow       xt_InitWindow
#define DisableCursor    xt_DisableCursor
#define EnableCursor     xt_EnableCursor
#define EndDrawing       xt_EndDrawing
#define PollInputEvents  xt_PollInputEvents
#define GetMouseDelta    xt_GetMouseDelta
#define UpdateCamera     xt_UpdateCamera
#define SetTraceLogLevel xt_SetTraceLogLevel

/* ---------------------------------------------------------------- strings */

/* Text results never cross into LiveCode as C strings: LiveCode Builder frees a
 * returned string, which crashes on memory it does not own. Instead every
 * text-returning function writes into this buffer and returns the length; the
 * Builder library then reads it a byte at a time with xt3d_ResultByte. */
#define XT_RESULT_MAX 8192
static char xt_result[XT_RESULT_MAX];
static int  xt_result_len = 0;

static int xt_set(const char *fmt, ...)
{
    va_list ap; va_start(ap, fmt);
    int n = vsnprintf(xt_result, XT_RESULT_MAX, fmt, ap);
    va_end(ap);
    if (n < 0) n = 0;
    if (n >= XT_RESULT_MAX) n = XT_RESULT_MAX - 1;
    xt_result_len = n;
    return n;
}

static const char *xt_str(const char *s) { return s ? s : ""; }

static Matrix xt_matrix(float m0, float m1, float m2, float m3, float m4, float m5, float m6, float m7,
                        float m8, float m9, float m10, float m11, float m12, float m13, float m14, float m15)
{
    Matrix m;
    m.m0 = m0; m.m1 = m1; m.m2 = m2; m.m3 = m3; m.m4 = m4; m.m5 = m5; m.m6 = m6; m.m7 = m7;
    m.m8 = m8; m.m9 = m9; m.m10 = m10; m.m11 = m11; m.m12 = m12; m.m13 = m13; m.m14 = m14; m.m15 = m15;
    return m;
}

/* ---------------------------------------------------------- handle tables */

/* One growable table per resource type. Slot 0 is a zeroed dummy so that an
 * invalid handle reaches raylib as an empty struct instead of a wild pointer. */
static unsigned int xt_serial = 0;   /* every new handle gets the next number: tells a reused slot apart */
#define XT_TABLE(T) \
    static T   *xt_tab_##T = NULL; \
    static unsigned int *xt_ser_##T = NULL; \
    static char *xt_use_##T = NULL; \
    static int   xt_cap_##T = 0; \
    static void xt_grow_##T(int want) { \
        if (want <= xt_cap_##T) return; \
        int cap = xt_cap_##T ? xt_cap_##T * 2 : 64; \
        while (cap < want) cap *= 2; \
        xt_tab_##T = (T *)realloc(xt_tab_##T, sizeof(T) * (size_t)cap); \
        xt_use_##T = (char *)realloc(xt_use_##T, (size_t)cap); \
        xt_ser_##T = (unsigned int *)realloc(xt_ser_##T, sizeof(unsigned int) * (size_t)cap); \
        memset(xt_ser_##T + xt_cap_##T, 0, sizeof(unsigned int) * (size_t)(cap - xt_cap_##T)); \
        memset(xt_tab_##T + xt_cap_##T, 0, sizeof(T) * (size_t)(cap - xt_cap_##T)); \
        memset(xt_use_##T + xt_cap_##T, 0, (size_t)(cap - xt_cap_##T)); \
        xt_cap_##T = cap; \
    } \
    static T *xt_##T(int h) { \
        if (xt_cap_##T == 0) xt_grow_##T(64); \
        if (h <= 0 || h >= xt_cap_##T || !xt_use_##T[h]) { memset(&xt_tab_##T[0], 0, sizeof(T)); return &xt_tab_##T[0]; } \
        return &xt_tab_##T[h]; \
    } \
    static int xt_new_##T(T v) { \
        if (xt_cap_##T == 0) xt_grow_##T(64); \
        int h; \
        for (h = 1; h < xt_cap_##T; h++) if (!xt_use_##T[h]) break; \
        if (h == xt_cap_##T) xt_grow_##T(h + 1); \
        xt_tab_##T[h] = v; xt_use_##T[h] = 1; xt_ser_##T[h] = ++xt_serial; \
        return h; \
    } \
    static void xt_free_##T(int h) { \
        if (h > 0 && h < xt_cap_##T) { xt_use_##T[h] = 0; xt_ser_##T[h] = 0; memset(&xt_tab_##T[h], 0, sizeof(T)); } \
    } \
    static inline unsigned int xt_serial_##T(int h) { \
        return (h > 0 && h < xt_cap_##T && xt_use_##T[h]) ? xt_ser_##T[h] : 0; \
    } \
    static int xt_count_##T(void) { \
        int n = 0; for (int h = 1; h < xt_cap_##T; h++) n += xt_use_##T[h]; return n; \
    }

XT_TABLE(Image)
XT_TABLE(Texture)
XT_TABLE(RenderTexture)
XT_TABLE(Font)
XT_TABLE(Mesh)
XT_TABLE(Shader)
XT_TABLE(Material)
XT_TABLE(Model)
XT_TABLE(ModelAnimation)
XT_TABLE(Wave)
XT_TABLE(Sound)
XT_TABLE(Music)
XT_TABLE(AudioStream)
XT_TABLE(Camera3D)
XT_TABLE(Camera2D)

/* raylib's default font has one handle, the same at every xt3d_GetFontDefault() call. The font belongs to
 * raylib: CloseWindow frees it and the next InitWindow makes a new one, so its slot is filled again at every
 * use (empty while no window is open), and xt3d_UnloadFont leaves the handle alone (raylib's own UnloadFont
 * leaves the font alone). The two defines below make the generated wrappers and the helpers go through this. */
static int xt_font_default = 0;

static Font *xt_live_Font(int h)
{
    Font *f = xt_Font(h);
    if (h > 0 && h == xt_font_default) {
        if (IsWindowReady()) *f = GetFontDefault();
        else memset(f, 0, sizeof(Font));
    }
    return f;
}

static int xt_default_Font(void)
{
    if (xt_font_default == 0) xt_font_default = xt_new_Font(GetFontDefault());
    return xt_font_default;
}

static void xt_drop_Font(int h)
{
    if (h != xt_font_default) xt_free_Font(h);
}

/* a font to read letters from: the default font when this one has none (its file was missing, a bad handle) */
static Font xt_glyph_Font(int h)
{
    Font *f = xt_live_Font(h);
    return (f->glyphs && f->recs && f->glyphCount > 0) ? *f : GetFontDefault();
}

/* text as a picture is at least a pixel wide and high (raylib crashes scaling a picture to nothing) */
static bool xt_text_fits(Font font, const char *text, float size, float spacing)
{
    if (!text || !text[0] || !(size >= 1.0f) || font.baseSize <= 0) return false;
    int width = (int)MeasureTextEx(font, text, (float)font.baseSize, spacing).x;
    return (int)(width*(size/(float)font.baseSize)) >= 1;
}

#define xt_Font(h)      xt_live_Font(h)
#define xt_free_Font(h) xt_drop_Font(h)

XT3D_API int xt3d_ResultLength(void) { return xt_result_len; }
XT3D_API int xt3d_ResultByte(int index)
{
    return (index >= 0 && index < xt_result_len) ? (int)(unsigned char)xt_result[index] : 0;
}

/* ------------------------------------------------- generated raylib wrappers */

#include "xt3d_generated.inc"

/* ------------------------------------------------------------------ helpers */

XT3D_API int xt3d_Version(void)
{
    return xt_set("xt3d %s / raylib %s", XT3D_VERSION, RAYLIB_VERSION);
}

XT3D_API void xt3d_InitHidden(int width, int height, const char *title)
{
    if (IsWindowReady()) return;   /* a second InitWindow would orphan every GPU resource */
    SetConfigFlags(FLAG_WINDOW_HIDDEN);
    InitWindow(width, height, title);
}

/* --- cameras */

static Camera3D xt_cam3(float px, float py, float pz, float tx, float ty, float tz,
                        float ux, float uy, float uz, float fovy, int projection)
{
    Camera3D c;
    c.position = (Vector3){px, py, pz};
    c.target   = (Vector3){tx, ty, tz};
    c.up       = (Vector3){ux, uy, uz};
    c.fovy = fovy; c.projection = projection;
    return c;
}

XT3D_API int xt3d_CameraCreate(float px, float py, float pz, float tx, float ty, float tz,
                               float ux, float uy, float uz, float fovy, int projection)
{
    return xt_new_Camera3D(xt_cam3(px, py, pz, tx, ty, tz, ux, uy, uz, fovy, projection));
}

XT3D_API void xt3d_CameraSet(int camera, float px, float py, float pz, float tx, float ty, float tz,
                             float ux, float uy, float uz, float fovy, int projection)
{
    if (camera > 0 && camera < xt_cap_Camera3D && xt_use_Camera3D[camera])
        xt_tab_Camera3D[camera] = xt_cam3(px, py, pz, tx, ty, tz, ux, uy, uz, fovy, projection);
}

XT3D_API int xt3d_CameraGet(int camera)
{
    Camera3D *c = xt_Camera3D(camera);
    return xt_set("%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%d",
        (double)c->position.x, (double)c->position.y, (double)c->position.z,
        (double)c->target.x, (double)c->target.y, (double)c->target.z,
        (double)c->up.x, (double)c->up.y, (double)c->up.z, (double)c->fovy, c->projection);
}

XT3D_API void xt3d_CameraFree(int camera) { xt_free_Camera3D(camera); }

XT3D_API int xt3d_Camera2DCreate(float offsetX, float offsetY, float targetX, float targetY, float rotation, float zoom)
{
    Camera2D c; c.offset = (Vector2){offsetX, offsetY}; c.target = (Vector2){targetX, targetY};
    c.rotation = rotation; c.zoom = zoom;
    return xt_new_Camera2D(c);
}

XT3D_API void xt3d_Camera2DSet(int camera, float offsetX, float offsetY, float targetX, float targetY, float rotation, float zoom)
{
    if (camera > 0 && camera < xt_cap_Camera2D && xt_use_Camera2D[camera]) {
        Camera2D *c = &xt_tab_Camera2D[camera];
        c->offset = (Vector2){offsetX, offsetY}; c->target = (Vector2){targetX, targetY};
        c->rotation = rotation; c->zoom = zoom;
    }
}

XT3D_API void xt3d_Camera2DFree(int camera) { xt_free_Camera2D(camera); }

/* --- struct fields */

XT3D_API int xt3d_ImageInfo(int image)
{
    Image *i = xt_Image(image);
    return xt_set("%d,%d,%d,%d", i->width, i->height, i->mipmaps, i->format);
}

XT3D_API int xt3d_TextureInfo(int texture)
{
    Texture *t = xt_Texture(texture);
    return xt_set("%u,%d,%d,%d,%d", t->id, t->width, t->height, t->mipmaps, t->format);
}

XT3D_API int xt3d_RenderTextureGetTexture(int target)
{
    return xt_new_Texture(xt_RenderTexture(target)->texture);
}

XT3D_API int xt3d_ModelInfo(int model)
{
    Model *m = xt_Model(model);
    return xt_set("%d,%d,%u", m->meshCount, m->materialCount, m->skeleton.boneCount);
}

XT3D_API int xt3d_ModelGetMesh(int model, int index)
{
    Model *m = xt_Model(model);
    if (index < 0 || index >= m->meshCount) return 0;
    return xt_new_Mesh(m->meshes[index]);
}

XT3D_API void xt3d_ModelSetTransform(int model, float m0, float m1, float m2, float m3, float m4, float m5, float m6, float m7,
                                     float m8, float m9, float m10, float m11, float m12, float m13, float m14, float m15)
{
    xt_Model(model)->transform = xt_matrix(m0, m1, m2, m3, m4, m5, m6, m7, m8, m9, m10, m11, m12, m13, m14, m15);
}

XT3D_API int xt3d_ModelGetTransform(int model)
{
    Matrix r = xt_Model(model)->transform;
    return xt_set("%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g",
        (double)r.m0, (double)r.m1, (double)r.m2, (double)r.m3, (double)r.m4, (double)r.m5, (double)r.m6, (double)r.m7,
        (double)r.m8, (double)r.m9, (double)r.m10, (double)r.m11, (double)r.m12, (double)r.m13, (double)r.m14, (double)r.m15);
}

static Material *xt_model_material(int model, int material)
{
    Model *m = xt_Model(model);
    if (material < 0 || material >= m->materialCount || !m->materials) return NULL;
    return &m->materials[material];
}

XT3D_API void xt3d_ModelSetMaterialTexture(int model, int material, int mapType, int texture)
{
    Material *mat = xt_model_material(model, material);
    if (mat && mat->maps) SetMaterialTexture(mat, mapType, *xt_Texture(texture));
}

XT3D_API void xt3d_ModelSetMaterialColor(int model, int material, int mapType, int r, int g, int b, int a)
{
    Material *mat = xt_model_material(model, material);
    if (mat && mat->maps && mapType >= 0 && mapType <= MATERIAL_MAP_BRDF)
        mat->maps[mapType].color = (Color){(unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a};
}

XT3D_API void xt3d_ModelSetMaterialShader(int model, int material, int shader)
{
    Material *mat = xt_model_material(model, material);
    if (mat) mat->shader = *xt_Shader(shader);
}

XT3D_API void xt3d_MaterialSetColor(int material, int mapType, int r, int g, int b, int a)
{
    Material *mat = xt_Material(material);
    if (mat->maps && mapType >= 0 && mapType <= MATERIAL_MAP_BRDF)
        mat->maps[mapType].color = (Color){(unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a};
}

XT3D_API void xt3d_MaterialSetShader(int material, int shader)
{
    xt_Material(material)->shader = *xt_Shader(shader);
}

/* --- animation sets */

#define XT_MAX_ANIMSETS 256
static struct { ModelAnimation *anims; int count; int first; } xt_animsets[XT_MAX_ANIMSETS];

XT3D_API int xt3d_LoadModelAnimations(const char *fileName)
{
    int count = 0;
    ModelAnimation *anims = LoadModelAnimations(fileName, &count);
    if (!anims || count <= 0) return xt_set("0,0");
    int slot = -1;
    for (int i = 0; i < XT_MAX_ANIMSETS; i++) if (!xt_animsets[i].anims) { slot = i; break; }
    if (slot < 0) { UnloadModelAnimations(anims, count); return xt_set("0,0"); }
    /* handles must be consecutive: find a free run of `count` slots */
    if (xt_cap_ModelAnimation == 0) xt_grow_ModelAnimation(64);
    int first = 1;
    for (;;) {
        xt_grow_ModelAnimation(first + count);
        int ok = 1;
        for (int k = 0; k < count; k++) if (xt_use_ModelAnimation[first + k]) { first = first + k + 1; ok = 0; break; }
        if (ok) break;
    }
    for (int k = 0; k < count; k++) { xt_tab_ModelAnimation[first + k] = anims[k]; xt_use_ModelAnimation[first + k] = 1; }
    xt_animsets[slot].anims = anims; xt_animsets[slot].count = count; xt_animsets[slot].first = first;
    return xt_set("%d,%d", first, count);
}

XT3D_API void xt3d_UnloadModelAnimations(int firstHandle)
{
    for (int i = 0; i < XT_MAX_ANIMSETS; i++) {
        if (xt_animsets[i].anims && xt_animsets[i].first == firstHandle) {
            for (int k = 0; k < xt_animsets[i].count; k++) xt_free_ModelAnimation(firstHandle + k);
            UnloadModelAnimations(xt_animsets[i].anims, xt_animsets[i].count);
            xt_animsets[i].anims = NULL; xt_animsets[i].count = 0; xt_animsets[i].first = 0;
            return;
        }
    }
}

XT3D_API int xt3d_ModelAnimationInfo(int anim)
{
    ModelAnimation *a = xt_ModelAnimation(anim);
    char name[33]; memcpy(name, a->name, 32); name[32] = 0;
    return xt_set("%s,%u,%d", name, a->boneCount, a->keyframeCount);
}

/* --- shader uniforms */

XT3D_API void xt3d_SetShaderValueFloats(int shader, int locIndex, int count, float a, float b, float c, float d)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    float v[4] = {a, b, c, d};
    if (count < 1) count = 1;
    if (count > 4) count = 4;
    SetShaderValue(*xt_Shader(shader), locIndex, v, SHADER_UNIFORM_FLOAT + (count - 1));
}

XT3D_API void xt3d_SetShaderValueInt(int shader, int locIndex, int value)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    SetShaderValue(*xt_Shader(shader), locIndex, &value, SHADER_UNIFORM_INT);
}

static int xt_parse_floats(const char *text, float **out);

/* Uniform arrays: numbers in a text list (commas, spaces or line breaks), as many
 * as the type needs per element times the element count. uniformType is raylib's
 * ShaderUniformDataType (0 float .. 3 vec4, 4 int .. 7 ivec4, 8 uint .. 11 uivec4,
 * 12 sampler2d). A short last element is dropped. */
XT3D_API void xt3d_SetShaderValueV(int shader, int locIndex, int uniformType, const char *numbers)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    if (uniformType < SHADER_UNIFORM_FLOAT || uniformType > SHADER_UNIFORM_SAMPLER2D) return;
    int comps = uniformType == SHADER_UNIFORM_SAMPLER2D ? 1 : (uniformType % 4) + 1;
    float *f = NULL;
    int n = xt_parse_floats(numbers, &f);
    int count = n / comps;
    if (count > 0) {
        if (uniformType <= SHADER_UNIFORM_VEC4) {
            SetShaderValueV(*xt_Shader(shader), locIndex, f, uniformType, count);
        } else {
            int *iv = (int *)malloc(sizeof(int) * (size_t)(count * comps));
            if (iv) {
                for (int i = 0; i < count * comps; i++) iv[i] = (int)f[i];   /* uint shares the int bit pattern */
                SetShaderValueV(*xt_Shader(shader), locIndex, iv, uniformType, count);
                free(iv);
            }
        }
    }
    free(f);
}

/* shader.locs[locIndex] = location (raylib's ShaderLocationIndex: 0 vertex position ..
 * 9 matrix model, 11 vector view (camera position), 12 colour diffuse .. 15 map albedo,
 * 17 map normal ...). The default shader's locations are shared by everything raylib
 * draws, so they are never changed here. */
XT3D_API void xt3d_ShaderSetLocation(int shader, int locIndex, int location)
{
    if (!IsWindowReady()) return;   /* no window: no default shader to compare with */
    Shader *s = xt_Shader(shader);
    if (!s->locs || locIndex < 0 || locIndex >= RL_MAX_SHADER_LOCATIONS) return;
    if (s->locs == rlGetShaderLocsDefault()) return;
    s->locs[locIndex] = location;
}

/* --- rlgl immediate mode (the plain rl* calls are generated from rlgl.h; these two take what LCB cannot pass) */

/* rlMultMatrixf takes a float array; here the 16 numbers m0..m15 in raylib's field order (rlgl reads matf[k] as mk) */
XT3D_API void xt3d_rlMultMatrixf(float m0, float m1, float m2, float m3, float m4, float m5, float m6, float m7,
                                 float m8, float m9, float m10, float m11, float m12, float m13, float m14, float m15)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    float m[16] = {m0, m1, m2, m3, m4, m5, m6, m7, m8, m9, m10, m11, m12, m13, m14, m15};
    rlMultMatrixf(m);
}

/* Many vertices in one call (a sphere is about 1700): every 2 (dims 2) or 3 (dims 3) numbers of the list are one
 * rlVertex2f / rlVertex3f. The caller does rlBegin / rlEnd (and rlCheckRenderBatchLimit) as raylib's C does. */
XT3D_API void xt3d_rlVertexList(int dims, const char *numbers)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    if (dims != 2 && dims != 3) return;
    float *f = NULL;
    int n = xt_parse_floats(numbers, &f) / dims;
    for (int i = 0; i < n; i++) {
        if (dims == 2) rlVertex2f(f[2*i], f[2*i + 1]);
        else rlVertex3f(f[3*i], f[3*i + 1], f[3*i + 2]);
    }
    free(f);
}

/* Textured vertices in one call: every 5 numbers u,v,x,y,z of the list are one rlTexCoord2f + rlVertex3f (round 4, for
 * glyph quads: a string of text is one call instead of ten a letter). The caller does rlBegin / rlEnd, rlSetTexture,
 * colour and normal, as raylib's C does. */
XT3D_API void xt3d_rlTexturedVertexList(const char *numbers)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    float *f = NULL;
    int n = xt_parse_floats(numbers, &f) / 5;
    for (int i = 0; i < n; i++) {
        rlTexCoord2f(f[5*i], f[5*i + 1]);
        rlVertex3f(f[5*i + 2], f[5*i + 3], f[5*i + 4]);
    }
    free(f);
}

/* --- rlgl round 3: framebuffers, texture slots, vertex buffers (x1-16, 30 Nov late night).
 * The plain rl* calls are generated; these take what LCB cannot pass (a data pointer), or reach GL ids that
 * live inside raylib's structs (shader.id, mesh.vaoId, a RenderTexture built by hand from ids). */

/* rlLoadTexture with no data: an empty GPU texture (the raylib examples always pass 0 here), returns its GL id */
XT3D_API unsigned int xt3d_rlLoadTexture(int width, int height, int format, int mipmapCount)
{
    if (!IsWindowReady()) return 0;   /* no window yet: no GPU to talk to */
    return rlLoadTexture(NULL, width, height, format, mipmapCount);
}

/* rlLoadTextureCubemap with no data: an empty cubemap of 6 size x size faces, for rendering into */
XT3D_API unsigned int xt3d_rlLoadTextureCubemap(int size, int format, int mipmapCount)
{
    if (!IsWindowReady()) return 0;
    return rlLoadTextureCubemap(NULL, size, format, mipmapCount);
}

/* rlSetUniform from a number list (the shader must be enabled: rlEnableShader); count = numbers / components */
XT3D_API void xt3d_rlSetUniform(int locIndex, const char *numbers, int uniformType)
{
    if (!IsWindowReady()) return;
    if (uniformType < SHADER_UNIFORM_FLOAT || uniformType > SHADER_UNIFORM_SAMPLER2D) return;
    int comps = uniformType == SHADER_UNIFORM_SAMPLER2D ? 1 : (uniformType % 4) + 1;
    float *f = NULL;
    int n = xt_parse_floats(numbers, &f);
    int count = n / comps;
    if (count > 0) {
        if (uniformType <= SHADER_UNIFORM_VEC4) {
            rlSetUniform(locIndex, f, uniformType, count);
        } else {
            int *iv = (int *)malloc(sizeof(int) * (size_t)(count * comps));
            if (iv) {
                for (int i = 0; i < count * comps; i++) iv[i] = (int)f[i];
                rlSetUniform(locIndex, iv, uniformType, count);
                free(iv);
            }
        }
    }
    free(f);
}

/* rlLoadVertexBuffer from a number list of floats (size in bytes worked out here); returns the GL buffer id */
XT3D_API unsigned int xt3d_rlLoadVertexBuffer(const char *numbers, bool dynamic)
{
    if (!IsWindowReady()) return 0;
    float *f = NULL;
    int n = xt_parse_floats(numbers, &f);
    unsigned int id = 0;
    if (n > 0) id = rlLoadVertexBuffer(f, n * (int)sizeof(float), dynamic);
    free(f);
    return id;
}

/* shader.id, for rlEnableShader / rlGetLocationUniform */
XT3D_API unsigned int xt3d_ShaderGetId(int shader)
{
    return xt_Shader(shader)->id;
}

/* A RenderTexture handle from GL ids made with rlLoadFramebuffer / rlLoadTexture / rlLoadTextureDepth (as raylib's
 * LoadRenderTextureDepthTex does). colorId may be 0 (a depth-only shadow map); texture.width/height are still set,
 * BeginTextureMode takes its viewport from them. xt3d_UnloadRenderTexture frees all of it: the colour texture, then
 * rlUnloadFramebuffer, which deletes the attached depth texture or renderbuffer too. */
XT3D_API int xt3d_RenderTextureFromIds(unsigned int fboId, unsigned int colorId, unsigned int depthId, int width, int height)
{
    RenderTexture2D t = { 0 };
    t.id = fboId;
    t.texture.id = colorId; t.texture.width = width; t.texture.height = height;
    t.texture.mipmaps = 1; t.texture.format = PIXELFORMAT_UNCOMPRESSED_R8G8B8A8;
    t.depth.id = depthId; t.depth.width = width; t.depth.height = height;
    t.depth.mipmaps = 1; t.depth.format = 19;   /* DEPTH_COMPONENT_24BIT, as the raylib examples set it */
    return xt_new_RenderTexture(t);
}

/* Borrowed texture handle for a render texture's depth buffer (a texture only if it was made as one); do not unload */
XT3D_API int xt3d_RenderTextureGetDepth(int target)
{
    return xt_new_Texture(xt_RenderTexture(target)->depth);
}

/* A Texture handle for a GL texture id (from xt3d_rlLoadTexture and the like), for DrawTexture* and materials.
 * UnloadTexture on it deletes that GL texture: fine for an id it should own (the skybox's cubemap); for a view of
 * an id something else frees (the deferred example's G-buffer), leave the handle alone. */
XT3D_API int xt3d_TextureFromId(unsigned int id, int width, int height, int mipmaps, int format)
{
    Texture2D t = { 0 };
    t.id = id; t.width = width; t.height = height; t.mipmaps = mipmaps; t.format = format;
    return xt_new_Texture(t);
}

/* mesh.vaoId (0 when the mesh is not uploaded) */
XT3D_API unsigned int xt3d_MeshGetVaoId(int mesh)
{
    return xt_Mesh(mesh)->vaoId;
}

/* mesh.vboId[index] = id, so UnloadMesh frees a buffer added with rlLoadVertexBuffer. index 0..6, the slots
 * UploadMesh fills (RL_DEFAULT_SHADER_ATTRIB_LOCATION_*): 0 position, 1 texcoords, 2 normals, 3 colors,
 * 4 tangents, 5 texcoords2, 6 indices. Writing a slot that holds a buffer leaks that buffer. */
XT3D_API void xt3d_MeshSetVboId(int mesh, int index, unsigned int id)
{
    Mesh *m = xt_Mesh(mesh);
    if (!m->vboId || index < 0 || index > 6) return;
    m->vboId[index] = id;
}

/* --- font fields */

XT3D_API int xt3d_FontInfo(int font)
{
    Font *f = xt_Font(font);
    return xt_set("%d,%d,%d", f->baseSize, f->glyphCount, f->glyphPadding);
}

/* --- fonts with chosen characters (x1-16 round 4, 30 Nov late night) */

/* a number list of codepoints as an int array; NULL and 0 for an empty list (raylib then takes its 95 ASCII) */
static int xt_parse_ints(const char *numbers, int **out)
{
    float *f = NULL;
    int n = xt_parse_floats(numbers, &f);   /* a float holds every codepoint (up to 0x10FFFF) exactly */
    int *v = NULL;
    if (n > 0) {
        v = (int *)malloc(sizeof(int) * (size_t)n);
        if (v) for (int i = 0; i < n; i++) v[i] = (int)f[i];
        else n = 0;
    }
    free(f);
    *out = v;
    return n;
}

/* LoadFontEx with the codepoints as a number list ("" = raylib's default 95 characters) */
XT3D_API int xt3d_LoadFontEx(const char *fileName, int fontSize, const char *codepoints)
{
    if (!IsWindowReady()) return 0;   /* the atlas is a GPU texture */
    int *cp = NULL;
    int n = xt_parse_ints(codepoints, &cp);
    Font font = LoadFontEx(fileName, fontSize, cp, n);
    free(cp);
    return xt_new_Font(font);
}

/* LoadCodepoints: every codepoint of a UTF-8 text as a number list (the text result holds up to about 1100) */
XT3D_API int xt3d_LoadCodepoints(const char *text)
{
    int count = 0;
    int *cp = LoadCodepoints(text ? text : "", &count);
    int len = 0;
    xt_result[0] = 0;
    for (int i = 0; i < count; i++) {
        char item[16];
        int k = snprintf(item, sizeof item, i ? ",%d" : "%d", cp[i]);
        if (len + k >= XT_RESULT_MAX) break;   /* whole numbers only */
        memcpy(xt_result + len, item, (size_t)k);
        len += k;
    }
    xt_result[len] = 0;
    xt_result_len = len;
    UnloadCodepoints(cp);
    return len;
}

/* LoadDroppedFiles (x1-16 round 7): the paths of the files dropped on the window since the last call, one a line,
 * as the operating system gives them (UTF-8). Unloads raylib's list itself, so IsFileDropped is false again until
 * the next drop. Stops at a whole line if the paths pass the text result size (about 8 KB); "" when none. */
XT3D_API int xt3d_LoadDroppedFiles(void)
{
    if (!IsWindowReady() || !IsFileDropped()) return xt_set("%s", "");
    FilePathList list = LoadDroppedFiles();
    int len = 0;
    xt_result[0] = 0;
    for (unsigned int i = 0; i < list.count; i++) {
        const char *path = list.paths[i] ? list.paths[i] : "";
        int k = (int)strlen(path) + (i ? 1 : 0);
        if (len + k >= XT_RESULT_MAX) break;   /* whole paths only */
        if (i) xt_result[len++] = '\n';
        memcpy(xt_result + len, path, strlen(path));
        len += (int)strlen(path);
    }
    xt_result[len] = 0;
    xt_result_len = len;
    UnloadDroppedFiles(list);
    return len;
}

/* one glyph of a font by its index (GetGlyphIndex gives it): font.glyphs[index] and font.recs[index] as
 * value,offsetX,offsetY,advanceX,recX,recY,recWidth,recHeight; "" for an index outside the font */
XT3D_API int xt3d_FontGlyph(int font, int index)
{
    Font *f = xt_Font(font);
    if (!f->glyphs || !f->recs || index < 0 || index >= f->glyphCount) return xt_set("%s", "");
    GlyphInfo *g = &f->glyphs[index];
    Rectangle *r = &f->recs[index];
    return xt_set("%d,%d,%d,%d,%.9g,%.9g,%.9g,%.9g", g->value, g->offsetX, g->offsetY, g->advanceX,
                  (double)r->x, (double)r->y, (double)r->width, (double)r->height);
}

/* Borrowed texture handle for a font's atlas (font.texture); do not unload: UnloadFont frees it */
XT3D_API int xt3d_FontGetTexture(int font)
{
    return xt_new_Texture(xt_Font(font)->texture);
}

/* A font built the long way, as raylib's font SDF example does: LoadFileData, LoadFontData (fontType 0 default,
 * 1 bitmap, 2 SDF), GenImageFontAtlas (padding, packMethod 0 simple / 1 skyline), LoadTextureFromImage.
 * glyphPadding stays 0, as in the example. UnloadFont frees it. */
XT3D_API int xt3d_LoadFontAtlas(const char *fileName, int fontSize, const char *codepoints, int fontType,
                                int padding, int packMethod)
{
    if (!IsWindowReady()) return 0;
    int dataSize = 0;
    unsigned char *data = LoadFileData(fileName, &dataSize);
    if (!data) return 0;
    int *cp = NULL;
    int n = xt_parse_ints(codepoints, &cp);
    Font font = { 0 };
    font.baseSize = fontSize;
    font.glyphCount = n > 0 ? n : 95;
    font.glyphs = LoadFontData(data, dataSize, fontSize, cp, n, fontType, &font.glyphCount);
    free(cp);
    UnloadFileData(data);
    if (!font.glyphs) return 0;
    Image atlas = GenImageFontAtlas(font.glyphs, &font.recs, font.glyphCount, fontSize, padding, packMethod);
    font.texture = LoadTextureFromImage(atlas);
    UnloadImage(atlas);
    return xt_new_Font(font);
}

/* --- picking */

XT3D_API int xt3d_GetRayCollisionModel(float ray_px, float ray_py, float ray_pz,
                                               float ray_dx, float ray_dy, float ray_dz, int model)
{
    Ray ray = {{ray_px, ray_py, ray_pz}, {ray_dx, ray_dy, ray_dz}};
    Model *m = xt_Model(model);
    RayCollision best; memset(&best, 0, sizeof(best));
    for (int i = 0; i < m->meshCount; i++) {
        RayCollision c = GetRayCollisionMesh(ray, m->meshes[i], m->transform);
        if (c.hit && (!best.hit || c.distance < best.distance)) best = c;
    }
    return xt_set("%d,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g", (int)best.hit, (double)best.distance,
        (double)best.point.x, (double)best.point.y, (double)best.point.z,
        (double)best.normal.x, (double)best.normal.y, (double)best.normal.z);
}

/* --- frames for LiveCode
 * A LiveCode image's imageData is 4 bytes per pixel: one unused byte, then red,
 * green, blue, rows from the top. Its alphaData is one byte per pixel.
 * Render textures come back from the GPU as RGBA with the bottom row first. */

static unsigned char *xt_frame = NULL;
static unsigned char *xt_alpha = NULL;
static int xt_frame_bytes = 0;

static Image xt_grab(int target)
{
    Image img = LoadImageFromTexture(xt_RenderTexture(target)->texture);
    if (img.data && img.format != PIXELFORMAT_UNCOMPRESSED_R8G8B8A8)
        ImageFormat(&img, PIXELFORMAT_UNCOMPRESSED_R8G8B8A8);
    return img;
}

XT3D_API bool xt3d_RenderTextureExport(int target, const char *fileName)
{
    if (!IsWindowReady()) return false;   /* no window yet: no GPU to talk to */
    Image img = xt_grab(target);
    if (!img.data) return false;
    ImageFlipVertical(&img);
    bool ok = ExportImage(img, fileName);
    UnloadImage(img);
    return ok;
}

XT3D_API void *xt3d_RenderTextureToImageData(int target)
{
    if (!IsWindowReady()) { xt_frame_bytes = 0; return xt_frame; }   /* no window yet: no frame */
    Image img = xt_grab(target);
    if (!img.data) { xt_frame_bytes = 0; return xt_frame; }
    int w = img.width, h = img.height, bytes = w * h * 4;
    if (bytes != xt_frame_bytes) {
        xt_frame = (unsigned char *)realloc(xt_frame, (size_t)bytes);
        xt_alpha = (unsigned char *)realloc(xt_alpha, (size_t)(w * h));
        xt_frame_bytes = bytes;
    }
    const unsigned char *src = (const unsigned char *)img.data;
    for (int y = 0; y < h; y++) {
        const unsigned char *s = src + (size_t)(h - 1 - y) * (size_t)w * 4;
        unsigned char *d = xt_frame + (size_t)y * (size_t)w * 4;
        unsigned char *al = xt_alpha + (size_t)y * (size_t)w;
        for (int x = 0; x < w; x++) {
            d[0] = 0; d[1] = s[0]; d[2] = s[1]; d[3] = s[2];
            al[x] = s[3];
            d += 4; s += 4;
        }
    }
    UnloadImage(img);
    return xt_frame;
}

XT3D_API int xt3d_ImageDataSize(void) { return xt_frame_bytes; }
XT3D_API int xt3d_AlphaDataSize(void) { return xt_frame_bytes / 4; }

/* Alpha of the frame most recently converted by xt3d_RenderTextureToImageData;
 * converts first when asked for a different target. */
XT3D_API void *xt3d_RenderTextureToAlphaData(int target)
{
    if (!xt_alpha) xt3d_RenderTextureToImageData(target);
    return xt_alpha;
}

/* --- meshes from numbers
 * Builds and uploads a mesh from text lists, so geometry can be made in script.
 *   vertices   x,y,z per vertex
 *   texcoords  u,v per vertex, or empty
 *   indices    three vertex numbers (0-based) per triangle, or empty for
 *              "every three vertices are a triangle"
 * Numbers may be separated by commas, spaces or line breaks. Normals are
 * computed (smooth when indexed, flat otherwise). Indexed meshes are limited
 * to 65535 vertices. Returns a mesh handle, or 0 on bad input. */

static int xt_parse_floats(const char *text, float **out)
{
    int n = 0, cap = 256;
    float *v = (float *)malloc(sizeof(float) * (size_t)cap);
    const char *p = text ? text : "";
    while (*p) {
        char *end;
        double d = strtod(p, &end);
        if (end == p) { p++; continue; }
        if (n == cap) { cap *= 2; v = (float *)realloc(v, sizeof(float) * (size_t)cap); }
        v[n++] = (float)d;
        p = end;
    }
    *out = v;
    return n;
}

XT3D_API int xt3d_MeshFromText(const char *vertices, const char *texcoords, const char *indices)
{
    if (!IsWindowReady()) return 0;   /* no window yet: no GPU to talk to */
    float *vf = NULL, *tf = NULL, *xf = NULL;
    int nv = xt_parse_floats(vertices, &vf) / 3;
    int nt = xt_parse_floats(texcoords, &tf) / 2;
    int ni = xt_parse_floats(indices, &xf);
    int ok = nv >= 3 && (nt == 0 || nt == nv) && (ni % 3 == 0) && (ni > 0 ? nv <= 65535 : nv % 3 == 0);
    for (int i = 0; ok && i < ni; i++) if (xf[i] < 0 || (int)xf[i] >= nv) ok = 0;
    if (!ok) { free(vf); free(tf); free(xf); return 0; }

    Mesh mesh; memset(&mesh, 0, sizeof(mesh));
    mesh.vertexCount = nv;
    mesh.triangleCount = ni > 0 ? ni / 3 : nv / 3;
    mesh.vertices = (float *)MemAlloc((unsigned int)(sizeof(float) * 3 * (size_t)nv));
    mesh.normals  = (float *)MemAlloc((unsigned int)(sizeof(float) * 3 * (size_t)nv));
    memcpy(mesh.vertices, vf, sizeof(float) * 3 * (size_t)nv);
    memset(mesh.normals, 0, sizeof(float) * 3 * (size_t)nv);
    if (nt) {
        mesh.texcoords = (float *)MemAlloc((unsigned int)(sizeof(float) * 2 * (size_t)nv));
        memcpy(mesh.texcoords, tf, sizeof(float) * 2 * (size_t)nv);
    }
    if (ni) {
        mesh.indices = (unsigned short *)MemAlloc((unsigned int)(sizeof(unsigned short) * (size_t)ni));
        for (int i = 0; i < ni; i++) mesh.indices[i] = (unsigned short)xf[i];
    }
    for (int t = 0; t < mesh.triangleCount; t++) {
        int a = ni ? mesh.indices[t * 3] : t * 3, b = ni ? mesh.indices[t * 3 + 1] : t * 3 + 1, c = ni ? mesh.indices[t * 3 + 2] : t * 3 + 2;
        const float *pa = vf + a * 3, *pb = vf + b * 3, *pc = vf + c * 3;
        float ux = pb[0] - pa[0], uy = pb[1] - pa[1], uz = pb[2] - pa[2];
        float wx = pc[0] - pa[0], wy = pc[1] - pa[1], wz = pc[2] - pa[2];
        float nx = uy * wz - uz * wy, ny = uz * wx - ux * wz, nz = ux * wy - uy * wx;
        int idx[3] = {a, b, c};
        for (int k = 0; k < 3; k++) {
            mesh.normals[idx[k] * 3] += nx; mesh.normals[idx[k] * 3 + 1] += ny; mesh.normals[idx[k] * 3 + 2] += nz;
        }
    }
    for (int i = 0; i < nv; i++) {
        float *n = mesh.normals + i * 3;
        double len2 = (double)n[0] * n[0] + (double)n[1] * n[1] + (double)n[2] * n[2];
        if (len2 > 0) {
            double inv = 1.0, g = len2;
            /* Newton square root keeps this file free of libm */
            double r = g > 1 ? g : 1; for (int it = 0; it < 40; it++) r = 0.5 * (r + g / r);
            inv = 1.0 / r;
            n[0] = (float)(n[0] * inv); n[1] = (float)(n[1] * inv); n[2] = (float)(n[2] * inv);
        } else { n[1] = 1.0f; }
    }
    free(vf); free(tf); free(xf);
    UploadMesh(&mesh, false);
    return xt_new_Mesh(mesh);
}

XT3D_API int xt3d_MeshInfo(int mesh)
{
    Mesh *m = xt_Mesh(mesh);
    return xt_set("%d,%d,%d", m->vertexCount, m->triangleCount, m->indices ? 1 : 0);
}

/* --- render state (rlgl)
 * Each change first flushes what has been drawn so far, so it applies only to
 * what is drawn afterwards. Set these between Begin... and End... calls. */

XT3D_API void xt3d_SetBackfaceCulling(bool enabled)
{
    if (!IsWindowReady()) return;   /* no window yet: there is no GPU state to change */
    rlDrawRenderBatchActive();
    if (enabled) rlEnableBackfaceCulling(); else rlDisableBackfaceCulling();
}

/* 0 = cull front faces (shows inside-out models correctly), 1 = cull back faces (normal) */
XT3D_API void xt3d_SetCullFace(int mode)
{
    if (!IsWindowReady()) return;   /* no window yet: there is no GPU state to change */
    rlDrawRenderBatchActive();
    rlSetCullFace(mode);
}

XT3D_API void xt3d_SetWireMode(bool enabled)
{
    if (!IsWindowReady()) return;   /* no window yet: there is no GPU state to change */
    rlDrawRenderBatchActive();
    if (enabled) rlEnableWireMode(); else rlDisableWireMode();
}

XT3D_API void xt3d_SetDepthTest(bool enabled)
{
    if (!IsWindowReady()) return;   /* no window yet: there is no GPU state to change */
    rlDrawRenderBatchActive();
    if (enabled) rlEnableDepthTest(); else rlDisableDepthTest();
}

XT3D_API void xt3d_SetLineWidth(float width)
{
    if (!IsWindowReady()) return;   /* no window yet: there is no GPU state to change */
    rlDrawRenderBatchActive();
    rlSetLineWidth(width);
}

/* --- diagnostics */

/* --- raylib log to a file
 * raylib reports what it loads and why something failed through TraceLog, which
 * normally goes to a console LiveCode never shows. This sends it to a text file,
 * flushed line by line so the log survives a crash. Empty name: back to the console. */

static FILE *xt_log = NULL;

/* --- raylib log collected for the script (round 12 of x1-16, core_custom_logging)
 * raylib has ONE log callback slot, so one callback feeds both the file above and this collector.
 * Its own ring of lines, never xt_result: TraceLog fires inside other xt3d calls that may be filling
 * xt_result. A line is "level<TAB>text"; the oldest go when the ring is full (counted). */
#define XT_LOGCAP_LINES 200
#define XT_LOGCAP_LEN 256
static char xt_logcap[XT_LOGCAP_LINES][XT_LOGCAP_LEN];
static int xt_logcap_first = 0, xt_logcap_count = 0, xt_logcap_on = 0, xt_logcap_dropped = 0;

static void xt_log_line(int level, const char *text, va_list args)
{
    static const char *names[] = {"ALL", "TRACE", "DEBUG", "INFO", "WARNING", "ERROR", "FATAL", "NONE"};
    if (xt_logcap_on) {
        va_list copy;
        int slot;
        va_copy(copy, args);                      /* the arguments are read twice: here and for the file */
        if (xt_logcap_count == XT_LOGCAP_LINES) {
            xt_logcap_first = (xt_logcap_first + 1) % XT_LOGCAP_LINES; xt_logcap_count--; xt_logcap_dropped++;
        }
        slot = (xt_logcap_first + xt_logcap_count) % XT_LOGCAP_LINES;
        int n = snprintf(xt_logcap[slot], XT_LOGCAP_LEN, "%d\t", level);
        if (n < 0 || n >= XT_LOGCAP_LEN) n = 0;
        vsnprintf(xt_logcap[slot] + n, (size_t)(XT_LOGCAP_LEN - n), text ? text : "", copy);
        va_end(copy);
        for (char *c = xt_logcap[slot] + n; *c; c++) if (*c == '\n' || *c == '\r') *c = ' ';
        xt_logcap_count++;
    }
    if (!xt_log) return;
    fprintf(xt_log, "%s: ", (level >= 0 && level <= 7) ? names[level] : "?");
    vfprintf(xt_log, text, args);
    fputc('\n', xt_log);
    fflush(xt_log);
}

static void xt_log_install(void)
{
    SetTraceLogCallback((xt_log || xt_logcap_on) ? xt_log_line : NULL);
}

XT3D_API bool xt3d_SetTraceLogFile(const char *fileName)
{
    if (xt_log) { fclose(xt_log); xt_log = NULL; }
    if (fileName && fileName[0]) xt_log = fopen(fileName, "w");
    xt_log_install();
    return (!fileName || !fileName[0]) ? true : xt_log != NULL;
}

/* Start or stop collecting raylib's log lines (works before the window opens). Stopping empties the ring. */
XT3D_API void xt3d_TraceLogCapture(bool enabled)
{
    xt_logcap_on = enabled ? 1 : 0;
    if (!enabled) { xt_logcap_first = 0; xt_logcap_count = 0; xt_logcap_dropped = 0; }
    xt_log_install();
}

/* The lines collected since the last call, oldest first, "level<TAB>text" each; they leave the ring.
 * As many as fit in one result (the rest wait for the next call). When lines were dropped (more than 200
 * between two calls) the first line says "-1<TAB>N lines dropped". */
XT3D_API int xt3d_TraceLogLines(void)
{
    char *p = xt_result;
    int left = XT_RESULT_MAX, n = 0;
    if (xt_logcap_dropped) {
        int w = snprintf(p, (size_t)left, "-1\t%d lines dropped\n", xt_logcap_dropped);
        if (w > 0 && w < left) { n += w; left -= w; }
        xt_logcap_dropped = 0;
    }
    while (xt_logcap_count > 0) {
        const char *line = xt_logcap[xt_logcap_first];
        int len = (int)strlen(line);
        if (len + 2 > left) break;
        memcpy(p + n, line, (size_t)len); n += len; p[n++] = '\n'; left -= len + 1;
        xt_logcap_first = (xt_logcap_first + 1) % XT_LOGCAP_LINES; xt_logcap_count--;
    }
    if (n > 0 && p[n - 1] == '\n') n--;          /* no empty last line */
    xt_result_len = n;
    return n;
}

XT3D_API int xt3d_HandleCount(const char *typeName)
{
    if (!typeName) return 0;
#define XT_CNT(T) if (strcmp(typeName, #T) == 0) return xt_count_##T();
    XT_CNT(Image) XT_CNT(Texture) XT_CNT(RenderTexture) XT_CNT(Font) XT_CNT(Mesh) XT_CNT(Shader)
    XT_CNT(Material) XT_CNT(Model) XT_CNT(ModelAnimation) XT_CNT(Wave) XT_CNT(Sound) XT_CNT(Music)
    XT_CNT(AudioStream) XT_CNT(Camera3D) XT_CNT(Camera2D)
#undef XT_CNT
    return -1;
}

/* --- pixels in and out (round 5 of x1-16)
 * Bytes cross as LiveCode Data (a binary string in script): the .lcb passes a Data value in as
 * pointer + length (MCDataGetBytePtr / MCDataGetLength), so a byte parameter is two C parameters
 * here; the pointer is good only during the call, so every helper copies or uploads at once.
 * Bytes out: the helper fills xt_bytes and returns it; the .lcb copies xt3d_BytesLength() bytes
 * into a Data value (MCDataCreateWithBytes), as RenderTextureImageData does. */

static unsigned char *xt_bytes = NULL;
static int xt_bytes_len = 0;
static int xt_bytes_cap = 0;   /* bytes xt_bytes holds (round 6 lists grow it) */
static unsigned char xt_no_bytes[4] = {0, 0, 0, 0};

XT3D_API int xt3d_BytesLength(void) { return xt_bytes_len; }

/* Pixels of an image as RGBA bytes (4 a pixel, top row first), as raylib's LoadImageColors */
XT3D_API void *xt3d_LoadImageColors(int image)
{
    Image *im = xt_Image(image);
    xt_bytes_len = 0;
    if (!im->data || im->width <= 0 || im->height <= 0) return xt_no_bytes;
    Color *c = LoadImageColors(*im);
    if (!c) return xt_no_bytes;
    int n = im->width * im->height * 4;
    unsigned char *p = (unsigned char *)realloc(xt_bytes, (size_t)n);
    if (!p) { UnloadImageColors(c); return xt_no_bytes; }
    xt_bytes = p; xt_bytes_cap = n;
    memcpy(xt_bytes, c, (size_t)n);
    UnloadImageColors(c);
    xt_bytes_len = n;
    return xt_bytes;
}

/* A new image from bytes in a pixel format (7 = R8G8B8A8: 4 bytes r,g,b,a a pixel, top row first);
 * 0 when there are fewer bytes than the picture needs. Copied into raylib's memory: UnloadImage frees it. */
XT3D_API int xt3d_ImageFromBytes(int width, int height, int format, const unsigned char *data, int dataLen)
{
    if (width <= 0 || height <= 0) return 0;
    int size = GetPixelDataSize(width, height, format);
    if (size <= 0 || !data || dataLen < size) return 0;
    void *p = MemAlloc((unsigned int)size);
    if (!p) return 0;
    memcpy(p, data, (size_t)size);
    Image img;
    img.data = p; img.width = width; img.height = height; img.mipmaps = 1; img.format = format;
    return xt_new_Image(img);
}

/* UpdateTexture with bytes in the texture's own format (GetPixelDataSize of the whole texture);
 * nothing happens when there are too few bytes (raylib would read past them) */
XT3D_API void xt3d_UpdateTexture(int texture, const unsigned char *data, int dataLen)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    Texture *t = xt_Texture(texture);
    if (!t->id) return;
    int size = GetPixelDataSize(t->width, t->height, t->format);
    if (size <= 0 || !data || dataLen < size) return;
    UpdateTexture(*t, data);
}

static int xt_rec_inside(Texture *t, int x, int y, int w, int h)
{
    return w > 0 && h > 0 && x >= 0 && y >= 0 && x + w <= t->width && y + h <= t->height;
}

/* UpdateTextureRec: bytes for a w x h rectangle at x,y (inside the texture, the texture's format) */
XT3D_API void xt3d_UpdateTextureRec(int texture, int x, int y, int w, int h, const unsigned char *data, int dataLen)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    Texture *t = xt_Texture(texture);
    if (!t->id || !xt_rec_inside(t, x, y, w, h)) return;
    int size = GetPixelDataSize(w, h, t->format);
    if (size <= 0 || !data || dataLen < size) return;
    UpdateTextureRec(*t, (Rectangle){ (float)x, (float)y, (float)w, (float)h }, data);
}

/* Images from LoadImageAnim. The script's image handle is an ordinary one-frame image (a copy of the first frame);
 * every frame stays here, in the bridge's own record, kept while that handle lives (its serial number matches).
 * So nothing a script does to the image (ImageFormat, ImageResize, UnloadImage...) can make a frame read past
 * its memory, and an unloaded GIF's frames are freed at the next LoadImageAnim / UpdateTextureFromImage. */
#define XT_ANIM_MAX 64
static struct { int image; unsigned int serial; Image frames; int count; } xt_anim[XT_ANIM_MAX];

static void xt_anim_sweep(void)
{
    for (int i = 0; i < XT_ANIM_MAX; i++)
        if (xt_anim[i].serial && xt_serial_Image(xt_anim[i].image) != xt_anim[i].serial) {
            UnloadImage(xt_anim[i].frames);
            memset(&xt_anim[i], 0, sizeof xt_anim[i]);
        }
}

static int xt_anim_find(int image)
{
    unsigned int ser = xt_serial_Image(image);
    if (!ser) return -1;
    for (int i = 0; i < XT_ANIM_MAX; i++)
        if (xt_anim[i].serial == ser && xt_anim[i].image == image) return i;
    return -1;
}

/* LoadImageAnim: an animated GIF; answers image,frames ("0,0" when it fails). The image is the first frame;
 * xt3d_UpdateTextureFromImage texture, image, frame copies any frame into a texture. UnloadImage frees it all. */
XT3D_API int xt3d_LoadImageAnim(const char *fileName)
{
    int frames = 0;
    Image img = LoadImageAnim(fileName, &frames);
    if (!img.data) return xt_set("0,0");
    if (frames < 1) frames = 1;
    int size = GetPixelDataSize(img.width, img.height, img.format);
    Image first = img;
    first.data = (size > 0) ? MemAlloc((unsigned int)size) : NULL;
    if (!first.data) { UnloadImage(img); return xt_set("0,0"); }
    memcpy(first.data, img.data, (size_t)size);
    first.mipmaps = 1;
    int h = xt_new_Image(first);
    xt_anim_sweep();
    int slot = -1;
    for (int i = 0; i < XT_ANIM_MAX && slot < 0; i++) if (!xt_anim[i].serial) slot = i;
    if (slot < 0) {   /* 64 GIFs alive at once: the oldest gives its frames up (it stays a one-frame image) */
        static int next = 0;
        slot = next; next = (next + 1) % XT_ANIM_MAX;
        UnloadImage(xt_anim[slot].frames);
    }
    xt_anim[slot].image = h; xt_anim[slot].serial = xt_serial_Image(h);
    xt_anim[slot].frames = img; xt_anim[slot].count = frames;
    return xt_set("%d,%d", h, frames);
}

/* Upload size bytes of an image's pixels (src, in its format) into a texture rectangle,
 * converting to the texture's format when the two differ */
static void xt_upload(Texture *t, int x, int y, int w, int h, int format, const unsigned char *src)
{
    if (format == t->format) {
        UpdateTextureRec(*t, (Rectangle){ (float)x, (float)y, (float)w, (float)h }, src);
        return;
    }
    int size = GetPixelDataSize(w, h, format);
    Image tmp;
    tmp.data = MemAlloc((unsigned int)size);
    if (!tmp.data) return;
    memcpy(tmp.data, src, (size_t)size);
    tmp.width = w; tmp.height = h; tmp.mipmaps = 1; tmp.format = format;
    ImageFormat(&tmp, t->format);
    if (tmp.format == t->format && tmp.data)   /* compressed formats cannot be made: then nothing */
        UpdateTextureRec(*t, (Rectangle){ (float)x, (float)y, (float)w, (float)h }, tmp.data);
    UnloadImage(tmp);
}

/* UpdateTexture(texture, image.data) for an image of the texture's size; frame picks a frame of a
 * LoadImageAnim image (0 = the first; any other image has only frame 0) */
XT3D_API void xt3d_UpdateTextureFromImage(int texture, int image, int frame)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    Texture *t = xt_Texture(texture);
    if (!t->id) return;
    xt_anim_sweep();
    int a = xt_anim_find(image);
    Image *im = (a >= 0) ? &xt_anim[a].frames : xt_Image(image);
    int count = (a >= 0) ? xt_anim[a].count : 1;
    if (!im->data || im->width != t->width || im->height != t->height) return;
    if (frame < 0 || frame >= count) return;
    int size = GetPixelDataSize(im->width, im->height, im->format);
    if (size <= 0) return;
    xt_upload(t, 0, 0, im->width, im->height, im->format, (const unsigned char *)im->data + (size_t)frame * (size_t)size);
}

/* UpdateTextureRec(texture, {x, y, image.width, image.height}, image.data): the whole image at x,y,
 * which must fit inside the texture */
XT3D_API void xt3d_UpdateTextureRecFromImage(int texture, int x, int y, int image)
{
    if (!IsWindowReady()) return;   /* no window yet: no GPU to talk to */
    Texture *t = xt_Texture(texture);
    Image *im = xt_Image(image);
    if (!t->id || !im->data || !xt_rec_inside(t, x, y, im->width, im->height)) return;
    if (GetPixelDataSize(im->width, im->height, im->format) <= 0) return;
    xt_upload(t, x, y, im->width, im->height, im->format, (const unsigned char *)im->data);
}

/* ImageKernelConvolution with the kernel as a number list (9 numbers = 3x3, 25 = 5x5 ...) */
XT3D_API void xt3d_ImageKernelConvolution(int image, const char *kernel)
{
    Image *im = xt_Image(image);
    if (!im->data) return;
    float *k = NULL;
    int n = xt_parse_floats(kernel, &k);
    if (n > 0) ImageKernelConvolution(im, k, n);
    free(k);
}

/* --- mesh arrays (round 6 of x1-16, 1 Dec)
 * A mesh's arrays read out as a number list, and a mesh built from number lists exactly as given
 * (raylib's "fill a Mesh struct, then UploadMesh"). Read lists can be long (a sphere is thousands of
 * numbers), so they come back through the bytes path (xt3d_BytesLength), not the 8 KB text buffer:
 * plain ASCII, numbers joined by commas, a binary string a script reads as text.
 * A mesh handle from ModelGetMesh shares the model's arrays: read it while the model is loaded. */

static int xt_list_put(int at, const char *s, int n)
{
    if (at + n + 1 > xt_bytes_cap) {
        int cap = xt_bytes_cap > 0 ? xt_bytes_cap : 4096;
        while (at + n + 1 > cap) cap *= 2;
        unsigned char *p = (unsigned char *)realloc(xt_bytes, (size_t)cap);
        if (!p) return -1;
        xt_bytes = p; xt_bytes_cap = cap;
    }
    memcpy(xt_bytes + at, s, (size_t)n);
    return at + n;
}

/* every list into xt_bytes: kind 0 float, 1 unsigned char, 2 unsigned short */
static void *xt_list_out(const void *data, int count, int kind)
{
    xt_bytes_len = 0;
    if (!data || count <= 0) return xt_no_bytes;
    int at = 0;
    char num[40];
    for (int i = 0; i < count; i++) {
        int n;
        if (kind == 0) n = snprintf(num, sizeof(num), i ? ",%.9g" : "%.9g", (double)((const float *)data)[i]);
        else if (kind == 1) n = snprintf(num, sizeof(num), i ? ",%u" : "%u", (unsigned)((const unsigned char *)data)[i]);
        else if (kind == 2) n = snprintf(num, sizeof(num), i ? ",%u" : "%u", (unsigned)((const unsigned short *)data)[i]);
        else n = snprintf(num, sizeof(num), i ? ",%u" : "%u", ((const unsigned int *)data)[i]);
        if (n < 0) n = 0;
        at = xt_list_put(at, num, n);
        if (at < 0) { xt_bytes_len = 0; return xt_no_bytes; }
    }
    xt_bytes_len = at;
    return xt_bytes;
}

/* One array of a mesh as a number list: "vertices" (x,y,z a vertex), "texcoords" and "texcoords2"
 * (u,v), "normals" (x,y,z), "tangents" (x,y,z,w), "colors" (r,g,b,a 0..255), "indices" (3 a triangle,
 * 0-based). Empty when the mesh has no such array. */
XT3D_API void *xt3d_MeshGetArray(int mesh, const char *which)
{
    Mesh *m = xt_Mesh(mesh);
    const char *w = xt_str(which);
    int vc = m->vertexCount;
    if (!strcmp(w, "vertices"))   return xt_list_out(m->vertices, vc * 3, 0);
    if (!strcmp(w, "texcoords"))  return xt_list_out(m->texcoords, vc * 2, 0);
    if (!strcmp(w, "texcoords2")) return xt_list_out(m->texcoords2, vc * 2, 0);
    if (!strcmp(w, "normals"))    return xt_list_out(m->normals, vc * 3, 0);
    if (!strcmp(w, "tangents"))   return xt_list_out(m->tangents, vc * 4, 0);
    if (!strcmp(w, "colors"))     return xt_list_out(m->colors, vc * 4, 1);
    if (!strcmp(w, "indices"))    return xt_list_out(m->indices, m->triangleCount * 3, 2);
    return xt_list_out(NULL, 0, 0);
}

/* A mesh from number lists, uploaded, nothing worked out: vertices x,y,z (required); texcoords u,v,
 * normals x,y,z and colors r,g,b,a (0..255) each "" or one set a vertex; indices "" or 0-based,
 * 3 a triangle (then at most 65535 vertices). A mesh with no normals has none (as raylib's own
 * struct left empty), so lit shaders see none: give them when it matters. 0 on bad input. */
XT3D_API int xt3d_MeshFromArrays(const char *vertices, const char *texcoords, const char *normals,
                                 const char *colors, const char *indices)
{
    if (!IsWindowReady()) return 0;   /* no window yet: no GPU to talk to */
    float *vf = NULL, *tf = NULL, *nf = NULL, *cf = NULL, *xf = NULL;
    int n3 = xt_parse_floats(vertices, &vf);
    int nt = xt_parse_floats(texcoords, &tf);
    int nn = xt_parse_floats(normals, &nf);
    int nc = xt_parse_floats(colors, &cf);
    int ni = xt_parse_floats(indices, &xf);
    int nv = n3 / 3;
    int ok = nv >= 1 && n3 % 3 == 0 && (nt == 0 || nt == nv * 2) && (nn == 0 || nn == nv * 3) &&
             (nc == 0 || nc == nv * 4) && ni % 3 == 0 && (ni == 0 || nv <= 65535);
    for (int i = 0; ok && i < ni; i++) if (xf[i] < 0 || (int)xf[i] >= nv) ok = 0;
    if (!ok) { free(vf); free(tf); free(nf); free(cf); free(xf); return 0; }

    Mesh mesh; memset(&mesh, 0, sizeof(mesh));
    mesh.vertexCount = nv;
    mesh.triangleCount = ni ? ni / 3 : nv / 3;
    mesh.vertices = (float *)MemAlloc((unsigned int)(sizeof(float) * 3 * (size_t)nv));
    memcpy(mesh.vertices, vf, sizeof(float) * 3 * (size_t)nv);
    if (nt) {
        mesh.texcoords = (float *)MemAlloc((unsigned int)(sizeof(float) * 2 * (size_t)nv));
        memcpy(mesh.texcoords, tf, sizeof(float) * 2 * (size_t)nv);
    }
    if (nn) {
        mesh.normals = (float *)MemAlloc((unsigned int)(sizeof(float) * 3 * (size_t)nv));
        memcpy(mesh.normals, nf, sizeof(float) * 3 * (size_t)nv);
    }
    if (nc) {
        mesh.colors = (unsigned char *)MemAlloc((unsigned int)(4 * (size_t)nv));
        for (int i = 0; i < nc; i++) {
            float c = cf[i];
            mesh.colors[i] = (unsigned char)(c <= 0 ? 0 : (c >= 255 ? 255 : (int)c));
        }
    }
    if (ni) {
        mesh.indices = (unsigned short *)MemAlloc((unsigned int)(sizeof(unsigned short) * (size_t)ni));
        for (int i = 0; i < ni; i++) mesh.indices[i] = (unsigned short)xf[i];
    }
    free(vf); free(tf); free(nf); free(cf); free(xf);
    UploadMesh(&mesh, false);
    return xt_new_Mesh(mesh);
}

static Vector3 xt_transform(const float *v, Matrix m)   /* raymath's Vector3Transform */
{
    Vector3 r;
    r.x = m.m0 * v[0] + m.m4 * v[1] + m.m8 * v[2] + m.m12;
    r.y = m.m1 * v[0] + m.m5 * v[1] + m.m9 * v[2] + m.m13;
    r.z = m.m2 * v[0] + m.m6 * v[1] + m.m10 * v[2] + m.m14;
    return r;
}

/* GetRayCollisionMesh (the same loop as raylib's) that also says WHICH triangle was hit:
 * hit,distance,px,py,pz,nx,ny,nz,triangle (0-based; -1 when nothing is hit). With the triangle
 * and the mesh's arrays (MeshGetArray, read once) a script finds the texture point it hit, as
 * raylib's mesh_uv_painting does with one GetRayCollisionTriangle a triangle. */
XT3D_API int xt3d_GetRayCollisionMeshTriangle(float ray_px, float ray_py, float ray_pz,
    float ray_dx, float ray_dy, float ray_dz, int mesh,
    float m0, float m1, float m2, float m3, float m4, float m5, float m6, float m7,
    float m8, float m9, float m10, float m11, float m12, float m13, float m14, float m15)
{
    Ray ray = {{ray_px, ray_py, ray_pz}, {ray_dx, ray_dy, ray_dz}};
    Matrix t = xt_matrix(m0, m1, m2, m3, m4, m5, m6, m7, m8, m9, m10, m11, m12, m13, m14, m15);
    Mesh *m = xt_Mesh(mesh);
    RayCollision best; memset(&best, 0, sizeof(best));
    int bestTri = -1;
    if (m->vertices) {
        for (int i = 0; i < m->triangleCount; i++) {
            int a, b, c;
            if (m->indices) { a = m->indices[i * 3]; b = m->indices[i * 3 + 1]; c = m->indices[i * 3 + 2]; }
            else { a = i * 3; b = i * 3 + 1; c = i * 3 + 2; }
            if (a >= m->vertexCount || b >= m->vertexCount || c >= m->vertexCount) continue;
            RayCollision h = GetRayCollisionTriangle(ray, xt_transform(m->vertices + a * 3, t),
                xt_transform(m->vertices + b * 3, t), xt_transform(m->vertices + c * 3, t));
            if (h.hit && (!best.hit || best.distance > h.distance)) { best = h; bestTri = i; }
        }
    }
    return xt_set("%d,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%d", (int)best.hit, (double)best.distance,
        (double)best.point.x, (double)best.point.y, (double)best.point.z,
        (double)best.normal.x, (double)best.normal.y, (double)best.normal.z, bestTri);
}

/* --- round 8 of x1-16 (1 Dec): splines and strips from point lists, hashes and Base64, music looping,
 * instanced drawing, material map values.
 * Points are a number list x,y,x,y... (commas, spaces or line breaks; a lone last number is dropped). */

static int xt_parse_points(const char *points, Vector2 **out)
{
    float *f = NULL;
    int n = xt_parse_floats(points, &f) / 2;
    *out = (Vector2 *)f;   /* two floats a point: the same layout as Vector2 */
    return n;
}

#define XT_POINTS_CALL(NAME, MIN, CALL) \
    XT3D_API void xt3d_##NAME(const char *points, float thick, int r, int g, int b, int a) \
    { \
        if (!IsWindowReady()) return; \
        Vector2 *p = NULL; int n = xt_parse_points(points, &p); \
        Color c = {(unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a}; \
        (void)thick; (void)c; \
        if (n >= MIN) CALL; \
        free(p); \
    }
XT_POINTS_CALL(DrawSplineLinear, 2, DrawSplineLinear(p, n, thick, c))
XT_POINTS_CALL(DrawSplineBasis, 4, DrawSplineBasis(p, n, thick, c))
XT_POINTS_CALL(DrawSplineCatmullRom, 4, DrawSplineCatmullRom(p, n, thick, c))
XT_POINTS_CALL(DrawSplineBezierQuadratic, 3, DrawSplineBezierQuadratic(p, n, thick, c))
XT_POINTS_CALL(DrawSplineBezierCubic, 4, DrawSplineBezierCubic(p, n, thick, c))
#undef XT_POINTS_CALL

#define XT_STRIP_CALL(NAME, MIN) \
    XT3D_API void xt3d_##NAME(const char *points, int r, int g, int b, int a) \
    { \
        if (!IsWindowReady()) return; \
        Vector2 *p = NULL; int n = xt_parse_points(points, &p); \
        if (n >= MIN) NAME(p, n, (Color){(unsigned char)r, (unsigned char)g, (unsigned char)b, (unsigned char)a}); \
        free(p); \
    }
XT_STRIP_CALL(DrawLineStrip, 2)
XT_STRIP_CALL(DrawTriangleFan, 3)
XT_STRIP_CALL(DrawTriangleStrip, 3)
#undef XT_STRIP_CALL

/* Hashes of bytes (no window needed). MD5 / SHA1 / SHA256 answer hex text, each 32-bit word as %08X
 * one after another, as raylib's core_compute_hash prints them. */
static const unsigned char xt_empty_data[1] = {0};
#define XT_DATA(d) ((d) ? (d) : xt_empty_data)

XT3D_API unsigned int xt3d_ComputeCRC32(const unsigned char *data, int dataLen)
{
    return ComputeCRC32((unsigned char *)XT_DATA(data), dataLen < 0 ? 0 : dataLen);
}

static int xt_hash_hex(const unsigned int *w, int words)
{
    char hex[8 * 8 + 1];
    hex[0] = 0;
    for (int i = 0; w && i < words; i++) snprintf(hex + i * 8, 9, "%08X", w[i]);
    return xt_set("%s", hex);
}
XT3D_API int xt3d_ComputeMD5(const unsigned char *data, int dataLen)
{ return xt_hash_hex(ComputeMD5((unsigned char *)XT_DATA(data), dataLen < 0 ? 0 : dataLen), 4); }
XT3D_API int xt3d_ComputeSHA1(const unsigned char *data, int dataLen)
{ return xt_hash_hex(ComputeSHA1((unsigned char *)XT_DATA(data), dataLen < 0 ? 0 : dataLen), 5); }
XT3D_API int xt3d_ComputeSHA256(const unsigned char *data, int dataLen)
{ return xt_hash_hex(ComputeSHA256((unsigned char *)XT_DATA(data), dataLen < 0 ? 0 : dataLen), 8); }

/* Base64 text of bytes ("" when it would not fit the 8192-byte result, about 6100 bytes in) */
XT3D_API int xt3d_EncodeDataBase64(const unsigned char *data, int dataLen)
{
    int size = 0;
    char *t = EncodeDataBase64(XT_DATA(data), dataLen < 0 ? 0 : dataLen, &size);
    if (!t) return xt_set("%s", "");
    int n = (size > 0 && size < XT_RESULT_MAX) ? xt_set("%s", t) : xt_set("%s", "");
    MemFree(t);
    return n;
}

/* The bytes of a Base64 text (as Data) */
XT3D_API void *xt3d_DecodeDataBase64(const char *text)
{
    int size = 0;
    xt_bytes_len = 0;
    unsigned char *d = DecodeDataBase64(xt_str(text), &size);
    if (!d) return xt_no_bytes;
    if (size > 0) {
        unsigned char *p = (unsigned char *)realloc(xt_bytes, (size_t)size);
        if (p) { xt_bytes = p; xt_bytes_cap = size; memcpy(xt_bytes, d, (size_t)size); xt_bytes_len = size; }
    }
    MemFree(d);
    return xt_bytes_len ? xt_bytes : xt_no_bytes;
}

/* music.looping (raylib's Music field; streams loop by default) */
XT3D_API void xt3d_MusicSetLooping(int music, bool looping)
{
    Music *m = xt_Music(music);
    if (m->ctxData || m->stream.buffer) m->looping = looping;
}
XT3D_API bool xt3d_MusicIsLooping(int music) { return xt_Music(music)->looping; }

/* material.maps[mapType].value (metalness, roughness, occlusion... read by PBR shaders) */
XT3D_API void xt3d_ModelSetMaterialValue(int model, int material, int mapType, float value)
{
    Material *mat = xt_model_material(model, material);
    if (mat && mat->maps && mapType >= 0 && mapType <= MATERIAL_MAP_BRDF) mat->maps[mapType].value = value;
}
XT3D_API void xt3d_MaterialSetValue(int material, int mapType, float value)
{
    Material *mat = xt_Material(material);
    if (mat->maps && mapType >= 0 && mapType <= MATERIAL_MAP_BRDF) mat->maps[mapType].value = value;
}

/* Instanced drawing. A transform set is made once from a number list (16 numbers a matrix, m0..m15 in
 * raylib's field names, as ModelSetTransform) and drawn every frame by its handle, so thousands of
 * matrices are not read from text each frame. Handles 1..XT_MAX_TRANSFORMS, 0 on bad input. */
#define XT_MAX_TRANSFORMS 256
static struct { Matrix *m; int count; } xt_transforms[XT_MAX_TRANSFORMS + 1];

XT3D_API int xt3d_LoadTransforms(const char *numbers)
{
    float *f = NULL;
    int count = xt_parse_floats(numbers, &f) / 16;
    int h;
    for (h = 1; h <= XT_MAX_TRANSFORMS; h++) if (!xt_transforms[h].m) break;
    if (count <= 0 || h > XT_MAX_TRANSFORMS) { free(f); return 0; }
    Matrix *m = (Matrix *)malloc(sizeof(Matrix) * (size_t)count);
    if (!m) { free(f); return 0; }
    for (int i = 0; i < count; i++) {
        const float *v = f + i * 16;
        m[i] = xt_matrix(v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7],
                         v[8], v[9], v[10], v[11], v[12], v[13], v[14], v[15]);
    }
    free(f);
    xt_transforms[h].m = m; xt_transforms[h].count = count;
    return h;
}

XT3D_API int xt3d_TransformsCount(int transforms)
{
    return (transforms > 0 && transforms <= XT_MAX_TRANSFORMS) ? xt_transforms[transforms].count : 0;
}

XT3D_API void xt3d_UnloadTransforms(int transforms)
{
    if (transforms <= 0 || transforms > XT_MAX_TRANSFORMS) return;
    free(xt_transforms[transforms].m);
    xt_transforms[transforms].m = NULL; xt_transforms[transforms].count = 0;
}

/* DrawMeshInstanced with a transform set; instances <= 0 or more than the set: the whole set.
 * The material's shader reads the instance matrix from its "instanceTransform" attribute (raylib 6.2's
 * LoadShader finds that name itself: SHADER_LOC_VERTEX_INSTANCETRANSFORM). */
XT3D_API void xt3d_DrawMeshInstanced(int mesh, int material, int transforms, int instances)
{
    if (!IsWindowReady()) return;
    if (transforms <= 0 || transforms > XT_MAX_TRANSFORMS || !xt_transforms[transforms].m) return;
    Mesh *m = xt_Mesh(mesh);
    Material *mat = xt_Material(material);
    if (!m->vaoId && !m->vboId) return;   /* not uploaded (or a bad handle) */
    if (!mat->maps) return;
    int n = xt_transforms[transforms].count;
    if (instances > 0 && instances < n) n = instances;
    DrawMeshInstanced(*m, *mat, xt_transforms[transforms].m, n);
}

/* --- skeleton poses (round 9 of x1-16, 1 Dec)
 * A model's bones (name + parent), its bind pose and an animation's keyframe poses, one bone a call or
 * every bone at once, and one bone matrix written for custom blending. A pose is 10 numbers:
 * translation x,y,z, rotation quaternion x,y,z,w, scale x,y,z. Lists of every bone come back through
 * the bytes path (xt_bytes, as MeshGetArray), so a 256-bone rig does not hit the 8 KB text buffer.
 * raylib 6.2 skins on the graphics card from model.boneMatrices (a glTF mesh has no animVertices), so
 * a bone matrix set here shows on the next DrawModel / DrawMesh. */

static int xt_pose_fmt(char *out, size_t size, const Transform *t)
{
    return snprintf(out, size, "%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g,%.9g",
        (double)t->translation.x, (double)t->translation.y, (double)t->translation.z,
        (double)t->rotation.x, (double)t->rotation.y, (double)t->rotation.z, (double)t->rotation.w,
        (double)t->scale.x, (double)t->scale.y, (double)t->scale.z);
}

/* the frame's pose array of an animation, frame clamped to 0..keyframeCount-1; NULL when it has none */
static Transform *xt_anim_frame(int anim, int frame)
{
    ModelAnimation *a = xt_ModelAnimation(anim);
    if (!a->keyframePoses || a->keyframeCount <= 0 || a->boneCount == 0) return NULL;
    if (frame < 0) frame = 0;
    if (frame >= a->keyframeCount) frame = a->keyframeCount - 1;
    return a->keyframePoses[frame];
}

/* Every bone of a model, a line each: name,parent (parent -1 for a root). Empty when it has no skeleton. */
XT3D_API void *xt3d_ModelBones(int model)
{
    Model *m = xt_Model(model);
    xt_bytes_len = 0;
    if (!m->skeleton.bones || m->skeleton.boneCount == 0) return xt_no_bytes;
    int at = 0;
    char line[64];
    for (unsigned int i = 0; i < m->skeleton.boneCount; i++) {
        char name[33]; memcpy(name, m->skeleton.bones[i].name, 32); name[32] = 0;
        int n = snprintf(line, sizeof(line), i ? "\n%s,%d" : "%s,%d", name, m->skeleton.bones[i].parent);
        if (n < 0) n = 0;
        if (n >= (int)sizeof(line)) n = (int)sizeof(line) - 1;
        at = xt_list_put(at, line, n);
        if (at < 0) { xt_bytes_len = 0; return xt_no_bytes; }
    }
    xt_bytes_len = at;
    return xt_bytes;
}

/* One bone of a model's bind pose (skeleton.bindPose), 10 numbers; "" for a bad bone or no skeleton. */
XT3D_API int xt3d_ModelBindPose(int model, int bone)
{
    Model *m = xt_Model(model);
    if (!m->skeleton.bindPose || bone < 0 || bone >= (int)m->skeleton.boneCount) return xt_set("");
    char s[256]; xt_pose_fmt(s, sizeof(s), &m->skeleton.bindPose[bone]);
    return xt_set("%s", s);
}

/* One bone of an animation's keyframe pose (keyframePoses[frame][bone]), 10 numbers; frame clamped;
 * "" for a bad bone. */
XT3D_API int xt3d_ModelAnimationPose(int anim, int frame, int bone)
{
    Transform *p = xt_anim_frame(anim, frame);
    if (!p || bone < 0 || bone >= (int)xt_ModelAnimation(anim)->boneCount) return xt_set("");
    char s[256]; xt_pose_fmt(s, sizeof(s), &p[bone]);
    return xt_set("%s", s);
}

/* Every bone of an animation's keyframe pose, a line of 10 numbers each (bone 0 first); frame clamped. */
XT3D_API void *xt3d_ModelAnimationPoses(int anim, int frame)
{
    Transform *p = xt_anim_frame(anim, frame);
    xt_bytes_len = 0;
    if (!p) return xt_no_bytes;
    int at = 0;
    char line[260];
    unsigned int count = xt_ModelAnimation(anim)->boneCount;
    for (unsigned int i = 0; i < count; i++) {
        int n = 0;
        if (i) line[n++] = '\n';
        int k = xt_pose_fmt(line + n, sizeof(line) - (size_t)n, &p[i]);
        if (k < 0) k = 0;
        n += k;
        at = xt_list_put(at, line, n);
        if (at < 0) { xt_bytes_len = 0; return xt_no_bytes; }
    }
    xt_bytes_len = at;
    return xt_bytes;
}

/* A material handle copied from a model's materials[index] (0-based), for DrawMesh: it shares the model's
 * maps and shader as they are now. Take it once (each call makes a new handle), take it again after
 * changing that material's shader, and never unload it (UnloadModel frees the maps). 0 for a bad index. */
XT3D_API int xt3d_ModelGetMaterial(int model, int index)
{
    Material *mat = xt_model_material(model, index);
    if (!mat) return 0;
    return xt_new_Material(*mat);
}

/* model.boneMatrices[bone] = 16 numbers m0..m15 (as ModelSetTransform): the matrix that carries a bind-pose
 * vertex to its animated place (raylib: inverse bind matrix times the posed bone matrix). The next
 * UpdateModelAnimation overwrites it. Nothing happens for a bad bone or a model with no bone matrices. */
XT3D_API void xt3d_ModelSetBoneMatrix(int model, int bone, float m0, float m1, float m2, float m3, float m4, float m5,
                                      float m6, float m7, float m8, float m9, float m10, float m11, float m12,
                                      float m13, float m14, float m15)
{
    Model *m = xt_Model(model);
    if (!m->boneMatrices || bone < 0 || bone >= (int)m->skeleton.boneCount) return;
    m->boneMatrices[bone] = xt_matrix(m0, m1, m2, m3, m4, m5, m6, m7, m8, m9, m10, m11, m12, m13, m14, m15);
}

/* --- automation events (round 10 of x1-16, 1 Dec)
 * raylib records the input of each frame into an AutomationEventList that it keeps a POINTER to
 * (SetAutomationEventList), so the lists live here in a fixed table (their address never moves):
 * handles 1..16, not an XT_TABLE type. An event is read as frame,type,p0,p1,p2,p3 and played by its
 * place in the list. Two crashes are kept out: recording with no list set (raylib writes through a NULL
 * pointer at the next EndDrawing), and playing an event whose numbers are out of raylib's arrays (a
 * hand-edited .rae file: raylib indexes its key/button arrays with them unchecked). */

#define XT_MAX_AELISTS 16
static AutomationEventList xt_aelists[XT_MAX_AELISTS + 1];   /* slot 0 unused */
static int xt_ae_current = 0;                                 /* the list raylib records into, 0 none */
static int xt_ae_recording = 0;

static AutomationEventList *xt_aelist(int list)
{
    if (list <= 0 || list > XT_MAX_AELISTS || !xt_aelists[list].events) return NULL;
    return &xt_aelists[list];
}

/* A list from a .rae text file, or a new empty one ("" file name), room for 16384 events. 0 when 16 lists
 * are loaded already. A missing file gives an empty list, as raylib. */
XT3D_API int xt3d_LoadAutomationEventList(const char *fileName)
{
    int h = 0;
    for (int i = 1; i <= XT_MAX_AELISTS; i++) if (!xt_aelists[i].events) { h = i; break; }
    if (!h) return 0;
    const char *f = xt_str(fileName);
    AutomationEventList l = LoadAutomationEventList(f[0] ? f : NULL);
    if (!l.events) return 0;
    if (l.count > l.capacity) l.count = l.capacity;
    xt_aelists[h] = l;
    return h;
}

XT3D_API void xt3d_UnloadAutomationEventList(int list)
{
    AutomationEventList *l = xt_aelist(list);
    if (!l) return;
    if (xt_ae_current == list) {           /* raylib must not keep a pointer to freed events */
        StopAutomationEventRecording(); xt_ae_recording = 0;
        SetAutomationEventList(NULL); xt_ae_current = 0;
    }
    UnloadAutomationEventList(*l);
    memset(l, 0, sizeof(*l));
}

XT3D_API bool xt3d_ExportAutomationEventList(int list, const char *fileName)
{
    AutomationEventList *l = xt_aelist(list);
    if (!l) return false;
    return ExportAutomationEventList(*l, xt_str(fileName));
}

/* The list raylib records into (0: none, which also stops recording). */
XT3D_API void xt3d_SetAutomationEventList(int list)
{
    AutomationEventList *l = xt_aelist(list);
    if (!l) {
        StopAutomationEventRecording(); xt_ae_recording = 0;
        SetAutomationEventList(NULL); xt_ae_current = 0;
        return;
    }
    SetAutomationEventList(l);
    xt_ae_current = list;
}

/* raylib's StartAutomationEventRecording, only when a list is set (else nothing happens). */
XT3D_API void xt3d_StartAutomationEventRecording(void)
{
    if (!xt_ae_current || !xt_aelist(xt_ae_current)) return;
    StartAutomationEventRecording();
    xt_ae_recording = 1;
}

XT3D_API void xt3d_StopAutomationEventRecording(void)
{
    StopAutomationEventRecording();
    xt_ae_recording = 0;
}

XT3D_API int xt3d_AutomationEventCount(int list)
{
    AutomationEventList *l = xt_aelist(list);
    return l ? (int)l->count : 0;
}

/* One event of a list (0-based): frame,type,p0,p1,p2,p3; "" for a bad index. */
XT3D_API int xt3d_AutomationEventInfo(int list, int index)
{
    AutomationEventList *l = xt_aelist(list);
    if (!l || index < 0 || index >= (int)l->count) return xt_set("");
    AutomationEvent *e = &l->events[index];
    return xt_set("%u,%u,%d,%d,%d,%d", e->frame, e->type, e->params[0], e->params[1], e->params[2], e->params[3]);
}

/* raylib's array sizes (rcore.c defaults, raylib 6.x) for the event numbers PlayAutomationEvent indexes with */
static int xt_ae_safe(const AutomationEvent *e)
{
    const int *p = e->params;
    switch (e->type) {
        case 1: case 2: case 3: case 4: return p[0] >= 0 && p[0] < 512;                     /* keys */
        case 5: case 6: return p[0] >= 0 && p[0] < 8;                                       /* mouse buttons */
        case 7: case 8: return 1;                                                           /* mouse position, wheel */
        case 9: case 10: return p[0] >= 0 && p[0] < 4;                                      /* gamepad (dis)connect */
        case 11: case 12: return p[0] >= 0 && p[0] < 4 && p[1] >= 0 && p[1] < 32;           /* gamepad buttons */
        case 13: return p[0] >= 0 && p[0] < 4 && p[1] >= 0 && p[1] < 8;                     /* gamepad axis */
        case 14: case 15: case 16: return p[0] >= 0 && p[0] < 8;                            /* touch */
        case 17: return 1;                                                                  /* gesture */
        case 18: case 19: case 20: return 1;                                                /* close, maximize, minimize */
        case 21: return p[0] > 0 && p[1] > 0;                                               /* resize */
        case 22: case 23: return 1;                                                         /* screenshot, target fps */
        default: return 0;                                                                  /* none or unknown */
    }
}

/* Play one event of a list (0-based) as raylib's PlayAutomationEvent: it sets raylib's input state, so the
 * next IsKeyDown / IsKeyPressed / mouse calls see it. Nothing happens while recording (as raylib), for a bad
 * index or an event whose numbers are out of range. */
XT3D_API void xt3d_PlayAutomationEvent(int list, int index)
{
    if (!IsWindowReady()) return;
    AutomationEventList *l = xt_aelist(list);
    if (!l || index < 0 || index >= (int)l->count) return;
    if (!xt_ae_safe(&l->events[index])) return;
    PlayAutomationEvent(l->events[index]);
}

/* --- audio streams and sound made in C (round 11 of x1-16, 2 Dec)
 * Samples cross as bytes (LiveCode Data), in the stream's or wave's own sample size: 8-bit unsigned,
 * 16-bit signed, or 32-bit float, channels interleaved. Samples as numbers (-1..1) go through
 * SamplesToData / DataToSamples, because binaryEncode's "f*" wants each number as its own parameter. */

static int xt_sample_bytes(unsigned int sampleSize)
{
    return sampleSize == 8 ? 1 : sampleSize == 16 ? 2 : sampleSize == 32 ? 4 : 0;
}

/* raylib's UpdateAudioStream: frameCount frames of the stream's own sample size and channels. Nothing
 * happens when there are fewer bytes than that (raylib would read past them) or the stream is gone. */
XT3D_API void xt3d_UpdateAudioStream(int stream, const unsigned char *data, int dataLen, int frameCount)
{
    AudioStream *s = xt_AudioStream(stream);
    int sb = xt_sample_bytes(s->sampleSize);
    if (!s->buffer || !sb || !data || frameCount <= 0) return;
    if ((long long)dataLen < (long long)frameCount * sb * (long long)s->channels) return;
    UpdateAudioStream(*s, data, frameCount);
}

XT3D_API int xt3d_AudioStreamInfo(int stream)
{
    AudioStream *s = xt_AudioStream(stream);
    return xt_set("%u,%u,%u", s->sampleRate, s->sampleSize, s->channels);
}

XT3D_API int xt3d_WaveInfo(int wave)
{
    Wave *w = xt_Wave(wave);
    return xt_set("%u,%u,%u,%u", w->frameCount, w->sampleRate, w->sampleSize, w->channels);
}

/* The samples of a wave as bytes, in its own sample size (WaveFormat first to choose it) */
XT3D_API void *xt3d_WaveData(int wave)
{
    Wave *w = xt_Wave(wave);
    int sb = xt_sample_bytes(w->sampleSize);
    xt_bytes_len = 0;
    long long n = (long long)w->frameCount * sb * w->channels;
    if (!w->data || n <= 0 || n > 0x7fffffffLL) return xt_no_bytes;
    unsigned char *p = (unsigned char *)realloc(xt_bytes, (size_t)n);
    if (!p) return xt_no_bytes;
    xt_bytes = p; xt_bytes_cap = (int)n;
    memcpy(xt_bytes, w->data, (size_t)n);
    xt_bytes_len = (int)n;
    return xt_bytes;
}

/* A wave from sample bytes (as raylib's embedded_files_loading builds one from a C array). The bytes are
 * copied into raylib's memory, so UnloadWave frees them. 0 for a bad size or too few bytes. */
XT3D_API int xt3d_WaveFromData(const unsigned char *data, int dataLen, int frameCount, int sampleRate, int sampleSize, int channels)
{
    int sb = xt_sample_bytes((unsigned int)sampleSize);
    if (!sb || frameCount <= 0 || sampleRate <= 0 || channels < 1 || channels > 8 || !data) return 0;
    long long n = (long long)frameCount * sb * channels;
    if (n > 0x7fffffffLL || (long long)dataLen < n) return 0;
    void *p = MemAlloc((unsigned int)n);
    if (!p) return 0;
    memcpy(p, data, (size_t)n);
    Wave w;
    w.frameCount = (unsigned int)frameCount; w.sampleRate = (unsigned int)sampleRate;
    w.sampleSize = (unsigned int)sampleSize; w.channels = (unsigned int)channels; w.data = p;
    return xt_new_Wave(w);
}

/* A number list of samples (-1..1, clamped) as bytes of a sample size: 8 (unsigned), 16 (signed) or 32 (float) */
XT3D_API void *xt3d_SamplesToData(const char *numbers, int sampleSize)
{
    float *f = NULL;
    int count = xt_parse_floats(numbers, &f);
    int sb = xt_sample_bytes((unsigned int)sampleSize);
    xt_bytes_len = 0;
    if (count <= 0 || !sb) { free(f); return xt_no_bytes; }
    int n = count * sb;
    if (n > xt_bytes_cap) {
        unsigned char *p = (unsigned char *)realloc(xt_bytes, (size_t)n);
        if (!p) { free(f); return xt_no_bytes; }
        xt_bytes = p; xt_bytes_cap = n;
    }
    for (int i = 0; i < count; i++) {
        float v = f[i];
        if (v != v) v = 0.0f;                       /* NaN */
        if (sb == 4) { memcpy(xt_bytes + i * 4, &v, 4); continue; }
        if (v > 1.0f) v = 1.0f;
        if (v < -1.0f) v = -1.0f;
        if (sb == 1) xt_bytes[i] = (unsigned char)lrintf(v * 127.0f + 128.0f);
        else { short s = (short)lrintf(v * 32767.0f); memcpy(xt_bytes + i * 2, &s, 2); }
    }
    free(f);
    xt_bytes_len = n;
    return xt_bytes;
}

/* Sample bytes of a sample size (8, 16 or 32) as a number list (-1..1 for 8 and 16 bits) */
XT3D_API void *xt3d_DataToSamples(const unsigned char *data, int dataLen, int sampleSize)
{
    int sb = xt_sample_bytes((unsigned int)sampleSize);
    xt_bytes_len = 0;
    if (!sb || !data || dataLen < sb) return xt_no_bytes;
    int count = dataLen / sb;
    float *f = (float *)malloc(sizeof(float) * (size_t)count);
    if (!f) return xt_no_bytes;
    for (int i = 0; i < count; i++) {
        if (sb == 4) memcpy(&f[i], data + i * 4, 4);
        else if (sb == 2) { short s; memcpy(&s, data + i * 2, 2); f[i] = s / 32767.0f; }
        else f[i] = (data[i] - 128) / 127.0f;
    }
    void *out = xt_list_out(f, count, 0);
    free(f);
    return out;
}

/* Magnitudes of a number list's spectrum: the list's length must be a power of two (2..8192); answers the
 * first half of the bins, each sqrt(re*re + im*im) / length (raylib's spectrum visualizer's numbers, with
 * its Cooley-Tukey FFT). The window (Blackman) and the decibels stay in the script. */
XT3D_API void *xt3d_FFTMagnitudes(const char *numbers)
{
    float *f = NULL;
    int n = xt_parse_floats(numbers, &f);
    xt_bytes_len = 0;
    if (n < 2 || n > 8192 || (n & (n - 1))) { free(f); return xt_no_bytes; }
    float *re = (float *)calloc((size_t)n * 2, sizeof(float));
    if (!re) { free(f); return xt_no_bytes; }
    float *im = re + n;
    memcpy(re, f, sizeof(float) * (size_t)n);
    free(f);
    for (int i = 1, j = 0; i < n - 1; i++) {         /* bit reversal */
        int bit = n >> 1;
        while (j >= bit) { j -= bit; bit >>= 1; }
        j += bit;
        if (i < j) { float t = re[i]; re[i] = re[j]; re[j] = t; t = im[i]; im[i] = im[j]; im[j] = t; }
    }
    for (int len = 2; len <= n; len <<= 1) {
        float angle = -2.0f * PI / len, ur = cosf(angle), ui = sinf(angle);
        for (int i = 0; i < n; i += len) {
            float cr = 1.0f, ci = 0.0f;
            for (int j = 0; j < len / 2; j++) {
                int a = i + j, b = i + j + len / 2;
                float tr = re[b] * cr - im[b] * ci, ti = re[b] * ci + im[b] * cr;
                re[b] = re[a] - tr; im[b] = im[a] - ti;
                re[a] += tr; im[a] += ti;
                float nr = cr * ur - ci * ui;
                ci = cr * ui + ci * ur; cr = nr;
            }
        }
    }
    for (int k = 0; k < n / 2; k++) re[k] = sqrtf(re[k] * re[k] + im[k] * im[k]) / n;
    void *out = xt_list_out(re, n / 2, 0);
    free(re);
    return out;
}

/* --- sound made in C, with the script turning the knobs
 * raylib's audio callbacks run on raylib's own sound thread, ten or so times a second, while the script
 * may be busy: they cannot call into xTalk. So the generator and the effects of raylib's three callback
 * examples are written here, in C, and a script only switches them and sets their numbers. raylib's
 * callbacks get no "user" value, so there is one generator and one of each effect at a time (as in
 * raylib's examples). Knobs are plain numbers the sound thread reads; raylib's own lock makes switching a
 * callback safe (SetAudioStreamCallback / Attach / Detach wait for the sound thread's mixing). */

#define XT_GEN_HISTORY 4096
static volatile int   xt_gen_type = 0;                /* 0 sine, 1 square, 2 triangle, 3 sawtooth */
static volatile int   xt_gen_newfreq = 440;
static int            xt_gen_freq = 440, xt_gen_index = 0;
static unsigned int   xt_gen_rate = 44100, xt_gen_size = 32, xt_gen_channels = 1;
static int            xt_gen_stream = 0;              /* handle and serial of the stream it feeds */
static unsigned int   xt_gen_serial = 0;
static float          xt_gen_history[XT_GEN_HISTORY]; /* the last samples made, for drawing */
static volatile int   xt_gen_pos = 0;

static void xt_gen_callback(void *out, unsigned int frames)
{
    int wl = (int)xt_gen_rate / (xt_gen_freq > 0 ? xt_gen_freq : 440);
    if (wl < 2) wl = 2;
    int type = xt_gen_type, pos = xt_gen_pos;
    for (unsigned int i = 0; i < frames; i++) {
        float v, x = (float)xt_gen_index;
        switch (type) {
            case 1:  v = (xt_gen_index < wl / 2) ? 1.0f : -1.0f; break;
            case 2:  { float h = (float)(wl / 2 > 0 ? wl / 2 : 1);
                       v = (xt_gen_index < wl / 2) ? (-1.0f + 2.0f * x / h) : (1.0f - 2.0f * (x - wl / 2) / h); } break;
            case 3:  v = -1.0f + 2.0f * x / wl; break;
            default: v = sinf(2.0f * PI * x / wl); break;
        }
        for (unsigned int c = 0; c < xt_gen_channels; c++) {
            unsigned int k = i * xt_gen_channels + c;
            if (xt_gen_size == 32) ((float *)out)[k] = v;
            else if (xt_gen_size == 16) ((short *)out)[k] = (short)(v * 32000.0f);
            else ((unsigned char *)out)[k] = (unsigned char)(v * 127.0f + 128.0f);
        }
        xt_gen_history[pos] = v;
        pos = (pos + 1) % XT_GEN_HISTORY;
        if (++xt_gen_index >= wl) {                   /* a new frequency starts with a new wave, as raylib's */
            xt_gen_freq = xt_gen_newfreq;
            wl = (int)xt_gen_rate / (xt_gen_freq > 0 ? xt_gen_freq : 440);
            if (wl < 2) wl = 2;
            xt_gen_index = 0;
        }
    }
    xt_gen_pos = pos;
}

/* Feed an audio stream from the C generator: waveType "sine", "square", "triangle" or "sawtooth" (raylib's
 * audio_stream_callback), frequency 20..12500 Hz; "" or "none" stops it. One stream at a time: setting it on
 * another stream takes it off the first. Calling again on the same stream changes the wave or frequency. */
XT3D_API void xt3d_AudioStreamGenerator(int stream, const char *waveType, int frequency)
{
    if (!IsAudioDeviceReady()) return;
    const char *t = xt_str(waveType);
    int type = !strcmp(t, "sine") ? 0 : !strcmp(t, "square") ? 1 : !strcmp(t, "triangle") ? 2 : !strcmp(t, "sawtooth") ? 3 : -1;
    if (frequency < 20) frequency = 20;
    if (frequency > 12500) frequency = 12500;
    AudioStream *s = xt_AudioStream(stream);
    int same = xt_gen_stream && xt_gen_stream == stream && xt_gen_serial == xt_serial_AudioStream(stream);
    if (xt_gen_stream && !same && xt_gen_serial == xt_serial_AudioStream(xt_gen_stream)) {
        SetAudioStreamCallback(*xt_AudioStream(xt_gen_stream), NULL);   /* off the old stream (if still loaded) */
    }
    if (type < 0 || !s->buffer || !xt_sample_bytes(s->sampleSize) || s->channels < 1) {
        if (same) SetAudioStreamCallback(*s, NULL);
        xt_gen_stream = 0; xt_gen_serial = 0;
        return;
    }
    xt_gen_type = type;
    xt_gen_newfreq = frequency;
    if (!same) {                                      /* a new stream: its format, a fresh wave */
        SetAudioStreamCallback(*s, NULL);             /* the sound thread is out of the callback after this */
        xt_gen_rate = s->sampleRate > 0 ? s->sampleRate : 44100;
        xt_gen_size = s->sampleSize; xt_gen_channels = s->channels;
        xt_gen_freq = frequency; xt_gen_index = 0;
        memset(xt_gen_history, 0, sizeof(xt_gen_history)); xt_gen_pos = 0;
        xt_gen_stream = stream; xt_gen_serial = xt_serial_AudioStream(stream);
        SetAudioStreamCallback(*s, xt_gen_callback);
    }
}

/* The last count samples the generator made (1..4096, oldest first) as a number list, for drawing */
XT3D_API void *xt3d_AudioStreamGeneratorSamples(int count)
{
    static float tmp[XT_GEN_HISTORY];
    if (count < 1) count = 1;
    if (count > XT_GEN_HISTORY) count = XT_GEN_HISTORY;
    int pos = xt_gen_pos;
    for (int i = 0; i < count; i++) tmp[i] = xt_gen_history[(pos - count + i + XT_GEN_HISTORY) % XT_GEN_HISTORY];
    return xt_list_out(tmp, count, 0);
}

/* Effects on a music stream (raylib's audio_stream_effects): processors get the stream as stereo floats */
static float xt_lpf_low[2];
static void xt_effect_lowpass(void *buffer, unsigned int frames)
{
    const float cutoff = 70.0f / 44100.0f;            /* 70 Hz, raylib's numbers */
    const float k = cutoff / (cutoff + 0.1591549431f);
    float *b = (float *)buffer;
    for (unsigned int i = 0; i < frames * 2; i += 2) {
        xt_lpf_low[0] += k * (b[i] - xt_lpf_low[0]);
        xt_lpf_low[1] += k * (b[i + 1] - xt_lpf_low[1]);
        b[i] = xt_lpf_low[0]; b[i + 1] = xt_lpf_low[1];
    }
}

#define XT_DELAY_SIZE (48000 * 2)                       /* one second (device rate x stereo), raylib's size */
static float xt_delay_buf[XT_DELAY_SIZE];
static unsigned int xt_delay_read = 2, xt_delay_write = 0;
static void xt_effect_delay(void *buffer, unsigned int frames)
{
    float *b = (float *)buffer;
    for (unsigned int i = 0; i < frames * 2; i += 2) {
        float l = xt_delay_buf[xt_delay_read++], r = xt_delay_buf[xt_delay_read++];
        if (xt_delay_read >= XT_DELAY_SIZE) xt_delay_read = 0;
        b[i] = 0.5f * b[i] + 0.5f * l;
        b[i + 1] = 0.5f * b[i + 1] + 0.5f * r;
        xt_delay_buf[xt_delay_write++] = b[i];
        xt_delay_buf[xt_delay_write++] = b[i + 1];
        if (xt_delay_write >= XT_DELAY_SIZE) xt_delay_write = 0;
    }
}

static int xt_fx_music[2];                            /* the music each effect is on (0 none), and its serial */
static unsigned int xt_fx_serial[2];
static AudioCallback xt_fx_fn[2] = { xt_effect_lowpass, xt_effect_delay };

/* Turn an effect on a music stream on or off: "lowpass" (70 Hz) or "delay" (one second). Each effect is on
 * one music at a time; turning it on for another takes it off the first. */
XT3D_API void xt3d_MusicStreamEffect(int music, const char *effect, bool enabled)
{
    if (!IsAudioDeviceReady()) return;
    const char *e = xt_str(effect);
    int k = !strcmp(e, "lowpass") ? 0 : !strcmp(e, "delay") ? 1 : -1;
    if (k < 0) return;
    if (xt_fx_music[k]) {                             /* off where it is (if that music is still loaded) */
        Music *old = xt_Music(xt_fx_music[k]);
        if (xt_fx_serial[k] == xt_serial_Music(xt_fx_music[k]) && old->stream.buffer)
            DetachAudioStreamProcessor(old->stream, xt_fx_fn[k]);
        xt_fx_music[k] = 0; xt_fx_serial[k] = 0;
    }
    Music *m = xt_Music(music);
    if (!enabled || !m->stream.buffer) return;
    AttachAudioStreamProcessor(m->stream, xt_fx_fn[k]);
    xt_fx_music[k] = music; xt_fx_serial[k] = xt_serial_Music(music);
}

/* raylib's audio_mixed_processor: every sound mixed together, each sample raised to a power (distortion),
 * and the average volume of each pass kept (the last 400) */
static volatile float xt_mix_exponent = 1.0f;
static float xt_mix_volume[400];
static int xt_mix_on = 0;
static void xt_mixed_process(void *buffer, unsigned int frames)
{
    float *s = (float *)buffer, e = xt_mix_exponent, average = 0.0f;
    if (!frames) return;
    for (unsigned int f = 0; f < frames * 2; f++) {
        float v = s[f];
        s[f] = powf(fabsf(v), e) * (v < 0.0f ? -1.0f : 1.0f);
        average += fabsf(s[f]) / frames;
    }
    memmove(xt_mix_volume, xt_mix_volume + 1, sizeof(float) * 399);
    xt_mix_volume[399] = average;
}

/* Turn the mixed processor on or off, and set its exponent (0.1..10; raylib's keys keep it 0.5..3).
 * Turn it off before CloseAudioDevice: raylib keeps it attached, on every sound, until it is taken off
 * (turned off with no device, it is only made harmless: exponent 1, and comes off at the next call). */
XT3D_API void xt3d_AudioMixedProcessor(bool enabled, float exponent)
{
    if (!IsAudioDeviceReady()) {                      /* raylib keeps it through CloseAudioDevice: make it do nothing */
        if (!enabled) xt_mix_exponent = 1.0f;
        return;
    }
    if (exponent < 0.1f) exponent = 0.1f;
    if (exponent > 10.0f) exponent = 10.0f;
    xt_mix_exponent = exponent;
    if (enabled && !xt_mix_on) { memset(xt_mix_volume, 0, sizeof(xt_mix_volume)); AttachAudioMixedProcessor(xt_mixed_process); xt_mix_on = 1; }
    else if (!enabled && xt_mix_on) { DetachAudioMixedProcessor(xt_mixed_process); xt_mix_on = 0; }
}

/* The last 400 average volumes of the mixed processor, oldest first, as a number list */
XT3D_API int xt3d_AudioMixedVolume(void)
{
    char *p = xt_result;
    int left = XT_RESULT_MAX, n = 0;
    for (int i = 0; i < 400 && left > 16; i++) {
        int w = snprintf(p + n, (size_t)left, i ? ",%.4f" : "%.4f", (double)xt_mix_volume[i]);
        if (w < 0 || w >= left) break;
        n += w; left -= w;
    }
    xt_result_len = n;
    return n;
}

/* ============================================================================================
 * Round 12 of x1-16 (2 Dec): screen recording to GIF, the VR simulator, shapes cut with the stencil buffer.
 * (The log collector of round 12 is beside the log file above: one raylib callback for both.) */

/* --- GIF recording (core_screen_recording): msf_gif.h by Miles Fogle (MIT or public domain, beside this file).
 * The screen is read and encoded here: the pixels never pass through the script. */
#define MSF_GIF_IMPL
#include "msf_gif.h"

static MsfGifState xt_gif;
static int xt_gif_on = 0, xt_gif_w = 0, xt_gif_h = 0;

/* Start recording at the render size (what LoadImageFromScreen reads). False with no window or already recording. */
XT3D_API bool xt3d_GifBegin(void)
{
    if (!IsWindowReady() || xt_gif_on) return false;
    xt_gif_w = GetRenderWidth(); xt_gif_h = GetRenderHeight();
    if (xt_gif_w <= 0 || xt_gif_h <= 0) return false;
    memset(&xt_gif, 0, sizeof(xt_gif));
    if (!msf_gif_begin(&xt_gif, xt_gif_w, xt_gif_h)) return false;
    xt_gif_on = 1;
    return true;
}

/* Add the screen as one frame shown for centiseconds (1..655). Call it at the END of the drawing, before
 * EndDrawing (as raylib's own recorder does, inside EndDrawing): it first draws what raylib still has queued.
 * After EndDrawing the buffer it reads has been swapped and holds an undefined older frame (measured 2 Dec).
 * Skipped (false) when the render size changed since GifBegin: msf_gif trusts the size it began with. */
XT3D_API bool xt3d_GifFrame(int centiseconds)
{
    if (!xt_gif_on || !IsWindowReady()) return false;
    if (GetRenderWidth() != xt_gif_w || GetRenderHeight() != xt_gif_h) return false;
    if (centiseconds < 1) centiseconds = 1;
    if (centiseconds > 655) centiseconds = 655;
    rlDrawRenderBatchActive();
    Image im = LoadImageFromScreen();
    if (!im.data) return false;
    int ok = (im.width == xt_gif_w && im.height == xt_gif_h) &&
             msf_gif_frame(&xt_gif, (uint8_t *)im.data, centiseconds, 16, im.width * 4);
    UnloadImage(im);
    return ok != 0;
}

/* Finish: write the GIF to fileName (empty: throw it away). Answers the bytes written, -1 on failure or when
 * not recording. */
XT3D_API int xt3d_GifEnd(const char *fileName)
{
    if (!xt_gif_on) return -1;
    xt_gif_on = 0;
    MsfGifResult r = msf_gif_end(&xt_gif);
    const char *f = xt_str(fileName);
    int written = -1;
    if (!f[0]) written = 0;
    else if (r.data) {
        FILE *out = fopen(f, "wb");
        if (out) {
            if (fwrite(r.data, 1, r.dataSize, out) == r.dataSize) written = (int)r.dataSize;
            if (fclose(out) != 0) written = -1;
        }
    }
    msf_gif_free(r);
    return written;
}

/* --- VR simulator (core_vr_simulator): the stereo configs live here (handles 1..8). */
#define XT_MAX_VR 8
static VrStereoConfig xt_vr[XT_MAX_VR + 1];
static int xt_vr_used[XT_MAX_VR + 1];

XT3D_API int xt3d_LoadVrStereoConfig(int hResolution, int vResolution, float hScreenSize, float vScreenSize,
    float eyeToScreenDistance, float lensSeparationDistance, float interpupillaryDistance,
    float k0, float k1, float k2, float k3, float ca0, float ca1, float ca2, float ca3)
{
    int h = 0;
    for (int i = 1; i <= XT_MAX_VR; i++) if (!xt_vr_used[i]) { h = i; break; }
    if (!h) return 0;
    VrDeviceInfo d = { 0 };
    d.hResolution = hResolution; d.vResolution = vResolution;
    d.hScreenSize = hScreenSize; d.vScreenSize = vScreenSize;
    d.eyeToScreenDistance = eyeToScreenDistance; d.lensSeparationDistance = lensSeparationDistance;
    d.interpupillaryDistance = interpupillaryDistance;
    d.lensDistortionValues[0] = k0; d.lensDistortionValues[1] = k1;
    d.lensDistortionValues[2] = k2; d.lensDistortionValues[3] = k3;
    d.chromaAbCorrection[0] = ca0; d.chromaAbCorrection[1] = ca1;
    d.chromaAbCorrection[2] = ca2; d.chromaAbCorrection[3] = ca3;
    xt_vr[h] = LoadVrStereoConfig(d);
    xt_vr_used[h] = 1;
    return h;
}

/* leftLensCenter, rightLensCenter, leftScreenCenter, rightScreenCenter, scale, scaleIn: 12 numbers */
XT3D_API int xt3d_VrStereoConfigInfo(int config)
{
    if (config <= 0 || config > XT_MAX_VR || !xt_vr_used[config]) return xt_set("%s", "");
    VrStereoConfig *c = &xt_vr[config];
    char buf[512];
    snprintf(buf, sizeof(buf), "%.6g,%.6g,%.6g,%.6g,%.6g,%.6g,%.6g,%.6g,%.6g,%.6g,%.6g,%.6g",
        (double)c->leftLensCenter[0], (double)c->leftLensCenter[1], (double)c->rightLensCenter[0], (double)c->rightLensCenter[1],
        (double)c->leftScreenCenter[0], (double)c->leftScreenCenter[1], (double)c->rightScreenCenter[0], (double)c->rightScreenCenter[1],
        (double)c->scale[0], (double)c->scale[1], (double)c->scaleIn[0], (double)c->scaleIn[1]);
    return xt_set("%s", buf);
}

XT3D_API void xt3d_BeginVrStereoMode(int config)
{
    if (!IsWindowReady() || config <= 0 || config > XT_MAX_VR || !xt_vr_used[config]) return;
    BeginVrStereoMode(xt_vr[config]);
}

XT3D_API void xt3d_UnloadVrStereoConfig(int config)
{
    if (config <= 0 || config > XT_MAX_VR || !xt_vr_used[config]) return;
    UnloadVrStereoConfig(xt_vr[config]);
    memset(&xt_vr[config], 0, sizeof(xt_vr[config]));
    xt_vr_used[config] = 0;
}

/* --- shapes cut with the stencil buffer (others/gl_scissor_shapes). Five OpenGL 1.1 calls, declared here
 * (windows.h clashes with raylib); opengl32.lib is linked already. The stencil buffer belongs to the window's own
 * framebuffer: drawing into a render texture (an image) is not clipped. */
#if defined(_WIN32)
  #define XT_GLAPI __declspec(dllimport)
  #define XT_GLCALL __stdcall
#else
  #define XT_GLAPI extern
  #define XT_GLCALL
#endif
XT_GLAPI void XT_GLCALL glClear(unsigned int mask);
XT_GLAPI void XT_GLCALL glEnable(unsigned int cap);
XT_GLAPI void XT_GLCALL glDisable(unsigned int cap);
XT_GLAPI void XT_GLCALL glStencilMask(unsigned int mask);
XT_GLAPI void XT_GLCALL glStencilFunc(unsigned int func, int ref, unsigned int mask);
XT_GLAPI void XT_GLCALL glStencilOp(unsigned int fail, unsigned int zfail, unsigned int zpass);
#define XT_GL_STENCIL_BUFFER_BIT 0x0400
#define XT_GL_STENCIL_TEST 0x0B90
#define XT_GL_ALWAYS 0x0207
#define XT_GL_EQUAL 0x0202
#define XT_GL_KEEP 0x1E00
#define XT_GL_REPLACE 0x1E01

static int xt_stencil_on = 0;

/* Draw the mask after this: every pixel drawn marks the shape, nothing shows. */
XT3D_API void xt3d_BeginStencilMask(void)
{
    if (!IsWindowReady()) return;
    rlDrawRenderBatchActive();
    glClear(XT_GL_STENCIL_BUFFER_BIT);
    glEnable(XT_GL_STENCIL_TEST);
    glStencilMask(0xFF);
    rlColorMask(false, false, false, false);
    glStencilFunc(XT_GL_ALWAYS, 1, 0xFF);
    glStencilOp(XT_GL_REPLACE, XT_GL_REPLACE, XT_GL_REPLACE);
    xt_stencil_on = 1;
}

/* Draw after this shows only inside the mask. */
XT3D_API void xt3d_BeginStencilClip(void)
{
    if (!IsWindowReady() || !xt_stencil_on) return;
    rlDrawRenderBatchActive();
    rlColorMask(true, true, true, true);
    glStencilFunc(XT_GL_EQUAL, 1, 0xFF);
    glStencilOp(XT_GL_KEEP, XT_GL_KEEP, XT_GL_KEEP);
}

XT3D_API void xt3d_EndStencilClip(void)
{
    if (!IsWindowReady() || !xt_stencil_on) return;
    rlDrawRenderBatchActive();
    rlColorMask(true, true, true, true);    /* in case the clip step was skipped */
    glDisable(XT_GL_STENCIL_TEST);
    xt_stencil_on = 0;
}


/* --- round 13 (x1-16, the last three examples) -------------------------------------------------------------
 * others/raylib_opengl_interop: three plain OpenGL 1.1 calls (opengl32 exports them; glEnable/glDisable are
 * declared above with the stencil calls).
 * shaders/shaders_rlgl_compute: compute shaders and shader storage buffers (SSBO). The prebuilt raylib 6.2 is an
 * OpenGL 3.3 build: its rlLoadShaderBuffer, rlComputeShaderDispatch... only log "SSBO not enabled". But the window
 * raylib opens is usually newer than it asks for (NVIDIA, AMD, Intel and Mesa answer a 3.3 request with 4.x), so
 * these calls are made here, on the GL functions fetched from the driver at run time, the same GL calls raylib's
 * OpenGL 4.3 build makes. On a card below 4.3 they do nothing and answer 0 / false: xt3d_ComputeSupported() says. */
#include <stddef.h>    /* ptrdiff_t */
XT_GLAPI void XT_GLCALL glDrawArrays(unsigned int mode, int first, int count);
XT_GLAPI const unsigned char * XT_GLCALL glGetString(unsigned int name);
#if defined(_WIN32)
XT_GLAPI void * XT_GLCALL wglGetProcAddress(const char *name);
XT_GLAPI void * XT_GLCALL wglGetCurrentContext(void);
static void *xt_gl_proc(const char *name)
{
    void *f = wglGetProcAddress(name);
    /* wglGetProcAddress answers 0, 1, 2, 3 or -1 for a function it does not have */
    if (f == (void *)0 || f == (void *)1 || f == (void *)2 || f == (void *)3 || f == (void *)-1) return NULL;
    return f;
}
static void *xt_gl_context(void) { return wglGetCurrentContext(); }
#else
extern void *glXGetProcAddressARB(const unsigned char *name);
extern void *glXGetCurrentContext(void);
static void *xt_gl_proc(const char *name) { return glXGetProcAddressARB((const unsigned char *)name); }
static void *xt_gl_context(void) { return glXGetCurrentContext(); }
#endif
#define XT_GL_VERSION 0x1F02
#define XT_GL_RENDERER 0x1F01
#define XT_GL_SHADING_LANGUAGE_VERSION 0x8B8C
#define XT_GL_COMPUTE_SHADER 0x91B9
#define XT_GL_COMPILE_STATUS 0x8B81
#define XT_GL_LINK_STATUS 0x8B82
#define XT_GL_SHADER_STORAGE_BUFFER 0x90D2
#define XT_GL_DYNAMIC_COPY 0x88EA
#define XT_GL_ALL_BARRIER_BITS 0xFFFFFFFFu

typedef unsigned int (XT_GLCALL *xt_PFNCREATESHADER)(unsigned int type);
typedef void (XT_GLCALL *xt_PFNSHADERSOURCE)(unsigned int shader, int count, const char *const *string, const int *length);
typedef void (XT_GLCALL *xt_PFNUINT)(unsigned int id);
typedef void (XT_GLCALL *xt_PFNGETIV)(unsigned int id, unsigned int pname, int *params);
typedef void (XT_GLCALL *xt_PFNGETLOG)(unsigned int id, int bufSize, int *length, char *infoLog);
typedef unsigned int (XT_GLCALL *xt_PFNCREATEPROGRAM)(void);
typedef void (XT_GLCALL *xt_PFNATTACH)(unsigned int program, unsigned int shader);
typedef void (XT_GLCALL *xt_PFNGENBUFFERS)(int n, unsigned int *buffers);
typedef void (XT_GLCALL *xt_PFNBINDBUFFER)(unsigned int target, unsigned int buffer);
typedef void (XT_GLCALL *xt_PFNBUFFERDATA)(unsigned int target, ptrdiff_t size, const void *data, unsigned int usage);
typedef void (XT_GLCALL *xt_PFNBUFFERSUBDATA)(unsigned int target, ptrdiff_t offset, ptrdiff_t size, const void *data);
typedef void (XT_GLCALL *xt_PFNGETBUFFERSUBDATA)(unsigned int target, ptrdiff_t offset, ptrdiff_t size, void *data);
typedef void (XT_GLCALL *xt_PFNDELETEBUFFERS)(int n, const unsigned int *buffers);
typedef void (XT_GLCALL *xt_PFNBINDBUFFERBASE)(unsigned int target, unsigned int index, unsigned int buffer);
typedef void (XT_GLCALL *xt_PFNDISPATCH)(unsigned int x, unsigned int y, unsigned int z);
typedef void (XT_GLCALL *xt_PFNBARRIER)(unsigned int barriers);
typedef const unsigned char *(XT_GLCALL *xt_PFNGETSTRINGI)(unsigned int name, unsigned int index);
XT_GLAPI void XT_GLCALL glGetIntegerv(unsigned int pname, int *data);
#define XT_GL_EXTENSIONS 0x1F03
#define XT_GL_NUM_EXTENSIONS 0x821D

/* an extension of a core-profile context (glGetStringi, OpenGL 3.0) */
static int xt_gl_has_extension(const char *name)
{
    xt_PFNGETSTRINGI getStringi;
    *(void **)&getStringi = xt_gl_proc("glGetStringi");
    if (!getStringi) return 0;
    int n = 0;
    glGetIntegerv(XT_GL_NUM_EXTENSIONS, &n);
    for (int i = 0; i < n; i++) {
        const char *e = (const char *)getStringi(XT_GL_EXTENSIONS, (unsigned int)i);
        if (e && !strcmp(e, name)) return 1;
    }
    return 0;
}

static struct {
    void *context;                         /* the GL context the functions were fetched for */
    int version;                           /* major*10 + minor, e.g. 46 */
    int ok;                                /* every function below found and version >= 4.3 */
    xt_PFNCREATESHADER CreateShader; xt_PFNSHADERSOURCE ShaderSource; xt_PFNUINT CompileShader;
    xt_PFNGETIV GetShaderiv; xt_PFNGETLOG GetShaderInfoLog; xt_PFNUINT DeleteShader;
    xt_PFNCREATEPROGRAM CreateProgram; xt_PFNATTACH AttachShader; xt_PFNUINT LinkProgram;
    xt_PFNGETIV GetProgramiv; xt_PFNGETLOG GetProgramInfoLog; xt_PFNUINT DeleteProgram;
    xt_PFNGENBUFFERS GenBuffers; xt_PFNBINDBUFFER BindBuffer; xt_PFNBUFFERDATA BufferData;
    xt_PFNBUFFERSUBDATA BufferSubData; xt_PFNGETBUFFERSUBDATA GetBufferSubData; xt_PFNDELETEBUFFERS DeleteBuffers;
    xt_PFNBINDBUFFERBASE BindBufferBase; xt_PFNDISPATCH DispatchCompute; xt_PFNBARRIER Barrier;
} xt_gl43;

/* fetch the functions once per GL context (a new window = a new context); answers 1 when compute works */
static int xt_gl43_ready(void)
{
    if (!IsWindowReady()) return 0;
    void *ctx = xt_gl_context();
    if (!ctx) return 0;
    if (ctx == xt_gl43.context) return xt_gl43.ok;
    memset(&xt_gl43, 0, sizeof(xt_gl43));
    xt_gl43.context = ctx;
    const char *v = (const char *)glGetString(XT_GL_VERSION);
    int major = 0, minor = 0;
    if (v) sscanf(v, "%d.%d", &major, &minor);
    xt_gl43.version = major * 10 + minor;
#define XT_GL_GET(field, name) *(void **)&xt_gl43.field = xt_gl_proc(name)
    XT_GL_GET(CreateShader, "glCreateShader"); XT_GL_GET(ShaderSource, "glShaderSource");
    XT_GL_GET(CompileShader, "glCompileShader"); XT_GL_GET(GetShaderiv, "glGetShaderiv");
    XT_GL_GET(GetShaderInfoLog, "glGetShaderInfoLog"); XT_GL_GET(DeleteShader, "glDeleteShader");
    XT_GL_GET(CreateProgram, "glCreateProgram"); XT_GL_GET(AttachShader, "glAttachShader");
    XT_GL_GET(LinkProgram, "glLinkProgram"); XT_GL_GET(GetProgramiv, "glGetProgramiv");
    XT_GL_GET(GetProgramInfoLog, "glGetProgramInfoLog"); XT_GL_GET(DeleteProgram, "glDeleteProgram");
    XT_GL_GET(GenBuffers, "glGenBuffers"); XT_GL_GET(BindBuffer, "glBindBuffer");
    XT_GL_GET(BufferData, "glBufferData"); XT_GL_GET(BufferSubData, "glBufferSubData");
    XT_GL_GET(GetBufferSubData, "glGetBufferSubData"); XT_GL_GET(DeleteBuffers, "glDeleteBuffers");
    XT_GL_GET(BindBufferBase, "glBindBufferBase"); XT_GL_GET(DispatchCompute, "glDispatchCompute");
    XT_GL_GET(Barrier, "glMemoryBarrier");
#undef XT_GL_GET
    /* 4.3, or an older window whose driver has the two extensions (Intel answers a 3.3 request with exactly 3.3,
     * yet its driver runs compute shaders through them) */
    int compute = xt_gl43.version >= 43 ||
        (xt_gl_has_extension("GL_ARB_compute_shader") && xt_gl_has_extension("GL_ARB_shader_storage_buffer_object"));
    xt_gl43.ok = compute && xt_gl43.CreateShader && xt_gl43.ShaderSource && xt_gl43.CompileShader &&
        xt_gl43.GetShaderiv && xt_gl43.GetShaderInfoLog && xt_gl43.DeleteShader && xt_gl43.CreateProgram &&
        xt_gl43.AttachShader && xt_gl43.LinkProgram && xt_gl43.GetProgramiv && xt_gl43.GetProgramInfoLog &&
        xt_gl43.DeleteProgram && xt_gl43.GenBuffers && xt_gl43.BindBuffer && xt_gl43.BufferData &&
        xt_gl43.BufferSubData && xt_gl43.GetBufferSubData && xt_gl43.DeleteBuffers && xt_gl43.BindBufferBase &&
        xt_gl43.DispatchCompute && xt_gl43.Barrier;
    if (!xt_gl43.ok) TraceLog(LOG_WARNING, "XT3D: compute shaders need OpenGL 4.3 (or its compute extensions), this window has %s", v ? v : "no version");
    else if (xt_gl43.version < 43) TraceLog(LOG_INFO, "XT3D: compute shaders through extensions (OpenGL %s)", v);
    return xt_gl43.ok;
}

/* plain OpenGL (others/raylib_opengl_interop): flush raylib's batch first (rlDrawRenderBatchActive) */
XT3D_API void xt3d_glEnable(unsigned int cap) { if (IsWindowReady()) glEnable(cap); }
XT3D_API void xt3d_glDisable(unsigned int cap) { if (IsWindowReady()) glDisable(cap); }
XT3D_API void xt3d_glDrawArrays(unsigned int mode, int first, int count)
{
    if (!IsWindowReady() || first < 0 || count <= 0) return;
    glDrawArrays(mode, first, count);
}

/* the window's OpenGL: version, renderer and shading language version, one a line */
XT3D_API int xt3d_GLVersion(void)
{
    if (!IsWindowReady()) return xt_set("%s", "");
    const char *v = (const char *)glGetString(XT_GL_VERSION);
    const char *r = (const char *)glGetString(XT_GL_RENDERER);
    const char *g = (const char *)glGetString(XT_GL_SHADING_LANGUAGE_VERSION);
    return xt_set("%s\n%s\n%s", v ? v : "", r ? r : "", g ? g : "");
}

XT3D_API bool xt3d_ComputeSupported(void) { return xt_gl43_ready() ? true : false; }

/* rlLoadShader: compile one shader stage (type: RL_VERTEX_SHADER 0x8B31, RL_FRAGMENT_SHADER 0x8B30,
 * RL_COMPUTE_SHADER 0x91B9); answers its id, 0 when it does not compile (the reason goes to raylib's log) */
XT3D_API unsigned int xt3d_rlLoadShader(const char *code, int type)
{
    if (!xt_gl43_ready() || !code || !*code) return 0;
    unsigned int id = xt_gl43.CreateShader((unsigned int)type);
    if (!id) return 0;
    xt_gl43.ShaderSource(id, 1, &code, NULL);
    xt_gl43.CompileShader(id);
    int ok = 0;
    xt_gl43.GetShaderiv(id, XT_GL_COMPILE_STATUS, &ok);
    if (!ok) {
        char log[1024] = { 0 };
        xt_gl43.GetShaderInfoLog(id, (int)sizeof(log) - 1, NULL, log);
        TraceLog(LOG_WARNING, "SHADER: [ID %u] Failed to compile shader code: %s", id, log);
        xt_gl43.DeleteShader(id);
        return 0;
    }
    TraceLog(LOG_INFO, "SHADER: [ID %u] Shader compiled successfully", id);
    return id;
}

/* rlLoadShaderProgramCompute: link a compiled compute shader into a program (for rlEnableShader); 0 on failure */
XT3D_API unsigned int xt3d_rlLoadShaderProgramCompute(unsigned int csId)
{
    if (!xt_gl43_ready() || !csId) return 0;
    unsigned int program = xt_gl43.CreateProgram();
    if (!program) return 0;
    xt_gl43.AttachShader(program, csId);
    xt_gl43.LinkProgram(program);
    int ok = 0;
    xt_gl43.GetProgramiv(program, XT_GL_LINK_STATUS, &ok);
    if (!ok) {
        char log[1024] = { 0 };
        xt_gl43.GetProgramInfoLog(program, (int)sizeof(log) - 1, NULL, log);
        TraceLog(LOG_WARNING, "SHADER: [ID %u] Failed to link compute program: %s", program, log);
        xt_gl43.DeleteProgram(program);
        return 0;
    }
    TraceLog(LOG_INFO, "SHADER: [ID %u] Compute shader program loaded successfully", program);
    return program;
}

XT3D_API void xt3d_rlUnloadShader(unsigned int id) { if (xt_gl43_ready() && id) xt_gl43.DeleteShader(id); }
XT3D_API void xt3d_rlUnloadShaderProgram(unsigned int id) { if (xt_gl43_ready() && id) xt_gl43.DeleteProgram(id); }

/* rlComputeShaderDispatch: run the enabled compute program on groupX x groupY x groupZ work groups. A memory
 * barrier follows (raylib's 4.3 build leaves it out; without one the next pass may read old buffer contents). */
XT3D_API void xt3d_rlComputeShaderDispatch(unsigned int groupX, unsigned int groupY, unsigned int groupZ)
{
    if (!xt_gl43_ready() || !groupX || !groupY || !groupZ) return;
    xt_gl43.DispatchCompute(groupX, groupY, groupZ);
    xt_gl43.Barrier(XT_GL_ALL_BARRIER_BITS);
}

/* rlLoadShaderBuffer: a shader storage buffer of size bytes, filled with zeros (usageHint 0 = RL_DYNAMIC_COPY);
 * answers its GL id, 0 on failure. Up to 256 MB. */
XT3D_API unsigned int xt3d_rlLoadShaderBuffer(unsigned int size, int usageHint)
{
    if (!xt_gl43_ready() || size == 0 || size > 256u * 1024u * 1024u) return 0;
    void *zero = calloc(1, size);
    if (!zero) return 0;
    unsigned int ssbo = 0;
    xt_gl43.GenBuffers(1, &ssbo);
    xt_gl43.BindBuffer(XT_GL_SHADER_STORAGE_BUFFER, ssbo);
    xt_gl43.BufferData(XT_GL_SHADER_STORAGE_BUFFER, (ptrdiff_t)size, zero, usageHint ? (unsigned int)usageHint : XT_GL_DYNAMIC_COPY);
    xt_gl43.BindBuffer(XT_GL_SHADER_STORAGE_BUFFER, 0);
    free(zero);
    return ssbo;
}

XT3D_API void xt3d_rlUnloadShaderBuffer(unsigned int ssboId)
{
    if (xt_gl43_ready() && ssboId) xt_gl43.DeleteBuffers(1, &ssboId);
}

/* rlUpdateShaderBuffer with the data as a number list of 32-bit unsigned whole numbers (GLSL uint), written
 * from byte offset on; a negative number wraps as it does in C (-4 = 4294967292). Answers how many were written. */
XT3D_API int xt3d_rlUpdateShaderBufferUInts(unsigned int id, const char *numbers, unsigned int offset)
{
    if (!xt_gl43_ready() || !id) return 0;
    int n = 0, cap = 256;
    unsigned int *v = (unsigned int *)malloc(sizeof(unsigned int) * (size_t)cap);
    const char *p = numbers ? numbers : "";
    while (v && *p) {
        char *end;
        double d = strtod(p, &end);
        if (end == p) { p++; continue; }
        if (n == cap) {
            unsigned int *w = (unsigned int *)realloc(v, sizeof(unsigned int) * (size_t)cap * 2);
            if (!w) break;
            v = w; cap *= 2;
        }
        long long whole = (long long)d;
        v[n++] = (unsigned int)(whole & 0xFFFFFFFFLL);
        p = end;
    }
    if (v && n > 0) {
        xt_gl43.BindBuffer(XT_GL_SHADER_STORAGE_BUFFER, id);
        xt_gl43.BufferSubData(XT_GL_SHADER_STORAGE_BUFFER, (ptrdiff_t)offset, (ptrdiff_t)n * 4, v);
        xt_gl43.BindBuffer(XT_GL_SHADER_STORAGE_BUFFER, 0);
    }
    free(v);
    return n;
}

/* rlReadShaderBuffer as a number list: count 32-bit unsigned whole numbers from byte offset (1..4194304) */
XT3D_API void *xt3d_rlReadShaderBufferUInts(unsigned int id, int count, unsigned int offset)
{
    xt_bytes_len = 0;
    if (!xt_gl43_ready() || !id || count <= 0 || count > 4194304) return xt_no_bytes;
    unsigned int *v = (unsigned int *)calloc((size_t)count, sizeof(unsigned int));
    if (!v) return xt_no_bytes;
    xt_gl43.BindBuffer(XT_GL_SHADER_STORAGE_BUFFER, id);
    xt_gl43.GetBufferSubData(XT_GL_SHADER_STORAGE_BUFFER, (ptrdiff_t)offset, (ptrdiff_t)count * 4, v);
    xt_gl43.BindBuffer(XT_GL_SHADER_STORAGE_BUFFER, 0);
    void *r = xt_list_out(v, count, 3);
    free(v);
    return r;
}

/* rlBindShaderBuffer: bind an SSBO to binding point index (layout(std430, binding = index) in the shader) */
XT3D_API void xt3d_rlBindShaderBuffer(unsigned int id, unsigned int index)
{
    if (xt_gl43_ready()) xt_gl43.BindBufferBase(XT_GL_SHADER_STORAGE_BUFFER, index, id);
}
