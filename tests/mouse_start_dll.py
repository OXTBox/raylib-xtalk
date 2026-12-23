"""The mouse taken hold of (xt3d_shim.c, "the mouse taken hold of"): the real DLL, by Windows Python, no IDE, window hidden.

    python tests\\mouse_start_dll.py DLL        exit 1 when a check fails

The person's situation: the pointer is on another window's button when the example starts, then moves a little. The mouse reports are sent to
the hidden window only (WM_MOUSEMOVE); the real pointer is not touched. While raylib holds the mouse Windows gives such a window no reports, so the
"first report" is checked for a new window and after EnableCursor: the same lines of C serve DisableCursor."""
import ctypes as C, os, sys
D = C.CDLL(os.path.abspath(sys.argv[1]))
D.xt3d_ResultByte.restype = C.c_int
D.xt3d_CameraCreate.argtypes = [C.c_float] * 10 + [C.c_int]
bad = []


def text(n):
    return ''.join(chr(D.xt3d_ResultByte(i) & 255) for i in range(n))


def delta():
    return tuple(int(float(v)) for v in text(D.xt3d_GetMouseDelta()).split(','))


def target():
    return [round(float(v), 2) for v in text(D.xt3d_CameraGet(cam)).split(',')[3:6]]


def check(name, got, want):
    if got != want:
        bad.append(name)
    print('%-66s %s' % (name, 'ok' if got == want else 'NOT OK: %r, wanted %r' % (got, want)))


def frame(at=None):
    if at:
        C.windll.user32.PostMessageW(C.c_void_p(win), 0x200, C.c_size_t(0), C.c_ssize_t((at[1] & 0xFFFF) << 16 | (at[0] & 0xFFFF)))
    D.xt3d_BeginDrawing()
    D.xt3d_EndDrawing()


D.xt3d_SetTraceLogLevel(5)
D.xt3d_InitHidden(800, 450, b'xt3d mouse test')
C.windll.user32.FindWindowW.restype = C.c_void_p
win = C.windll.user32.FindWindowW(None, 'xt3d mouse test')
print('version', text(D.xt3d_Version()))
cam = D.xt3d_CameraCreate(10, 10, 10, 0, 0, 0, 0, 1, 0, 45, 0)
frame((-260, 400))                       # the first report: the pointer is left of the window, on the button
D.xt3d_UpdateCamera(cam, 1)
check('a new window: the pointer on another window turns nothing', (delta(), target()), ((0, 0), [0, 0, 0]))
frame((-255, 402))
check('from then on every movement counts', delta(), (5, 2))
D.xt3d_DisableCursor()
check('no movement in the frame that takes the mouse', delta(), (0, 0))
D.xt3d_UpdateCamera(cam, 1)
check('the camera still looks at 0,0,0', target(), [0, 0, 0])
frame()
D.xt3d_UpdateCamera(cam, 1)
check('and in the next frame', target(), [0, 0, 0])
D.xt3d_EnableCursor()
check('no movement in the frame that lets go', delta(), (0, 0))
frame((-260, 400))
D.xt3d_UpdateCamera(cam, 1)
check('the first report after the mouse changed hands turns nothing', (delta(), target()), ((0, 0), [0, 0, 0]))
frame((-250, 400))
check('and then every movement counts', delta(), (10, 0))
D.xt3d_CloseWindow()
sys.exit(1 if bad else print('mouse_start_dll: ALL OK') or 0)
