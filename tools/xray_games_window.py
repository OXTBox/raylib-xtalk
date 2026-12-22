#!/usr/bin/env python3
"""xray_games_window.py - tg-03: every Vibecode3D game in the REAL xRay (LiveCode + xt3d.dll), in the games bench window.

    python3 tools/xray_games_window.py [--seconds 10] [--out FILE] [--shots DIR] [--redo] [NAMES...]

Drives the games bench standalone (xt3d_Bench_LibMCP.exe, LIB_MCP port 8770) through tools/gamebench, which
starts it when it is not running. THE BENCH IS A WINDOW ON THE SCREEN: run this only when the owner has said so.
Nothing on his screen is pictured: `snap` is LiveCode's snapshot of the bench stack itself.

For each game (NAMES, or every Vibecode3D_Play_<Name>.livecodescript in LIB_GAMES/Vibecode3D_Games):
  gNoMouse true and lockCursor false (mouse-look games leave the pointer alone), xbPlayGame <Name>;
  title card: pictured, then PLAY (xbTitlePlay); then --seconds of play: every half second the keys of
  the games survey (Return, Space, W held, left, right) through the game's own <Prefix>.TestKeys when it
  has one, and rawKeyDown to the card for each press; a picture of the game; the pause screen
  (xbTogglePause): pictured; resumed; one more second; xbStopGame.
  Errors: the info field ("stopped by an error"), new lines in the LIB_MCP error log, a call that does not
  answer in 25 s (hang: the bench is left as it is and the run stops, so a person can look).
  At the end gNoMouse goes back to false.

One JSON line per game in --out (default ~/projects/logs/xray_window_<date>/games.jsonl); a game already in
it is skipped unless --redo. Pictures: <shots>/<Name>_title.png, _game.png, _pause.png (C:/LIB_MCP/xray_shots).
"""
import argparse
import json
import os
import re
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GB = os.path.join(HERE, 'tools', 'gamebench')
LCMCP = os.path.join(HERE, '..', 'LIB_MCP', 'tools', 'lcmcp')
GAMES = os.path.normpath(os.path.join(HERE, '..', 'LIB_GAMES', 'Vibecode3D_Games'))
SHOTS_WIN = 'C:/LIB_MCP/xray_shots'
SHOTS_WSL = '/mnt/c/LIB_MCP/xray_shots'


class Hang(Exception):
    pass


def gb(*args, timeout=25):
    try:
        p = subprocess.run([GB] + list(args), capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        raise Hang(' '.join(args)[:120])
    if p.returncode == 3:      # gamebench: a bench runs but does not answer; it will not start a second one
        raise Hang('gamebench: ' + p.stderr.strip()[:100])
    return (p.stdout + p.stderr).strip()


def run(code, timeout=25):
    return gb('run', code, timeout=timeout)


def ev(expr, timeout=25):
    return gb('eval', expr, timeout=timeout)


def errors_count():
    out = subprocess.run([LCMCP, 'errors', '500'], capture_output=True, text=True).stdout
    return out.count('\n'), out


def game_names():
    names = []
    for f in sorted(os.listdir(GAMES)):
        m = re.match(r'Vibecode3D_Play_(.+)\.livecodescript$', f)
        if m:
            names.append(m.group(1))
    return names


def prefix_of(name):
    src = open(os.path.join(GAMES, 'Vibecode3D_Play_%s.livecodescript' % name), encoding='utf-8', errors='replace').read()
    m = re.search(r'^\s*on\s+([A-Za-z0-9_]+)\.TestKeys\b', src, re.M | re.I)
    return m.group(1) if m else ''


def keys_at(t):
    """the survey's play by half-second tick t: (held keys, presses)"""
    held, press = [], []
    if t == 4:
        press.append('65293')                 # Return
    if t == 5 or (t >= 6 and t % 2 == 0):
        press.append('32')                    # Space
    if t >= 6:
        held.append('119')                    # W
    if 8 <= t < 11:
        held.append('65361')                  # left
    if 13 <= t < 16:
        held.append('65363')                  # right
    return held, press


def info():
    return ev('field "info"')


def snap(path_win):
    return gb('snap', path_win)


def one(name, seconds, shots):
    r = {'game': name, 'result': 'ok', 'why': '', 'stats': '', 'title': False, 'pause': False,
         'keys': 'testkeys' if prefix_of(name) else 'rawKeyDown', 'shots': []}
    prefix = prefix_of(name)
    n0, _ = errors_count()
    t0 = time.time()
    out = run('global gNoMouse\nput true into gNoMouse\nset the lockCursor to false\n'
              'xbPlayGame "%s"\nput the result into tR\nif tR is not empty then put "RESULT:" && tR' % name, timeout=60)
    if 'RESULT:' in out:
        r['result'] = 'no-start'
        r['why'] = out.split('RESULT:', 1)[1].strip()[:300]
        return r
    time.sleep(1.5)
    # the loading screen first, then the title card when the game has its own
    for _ in range(12):
        s = ev('xbLoadingBusy() & "," & xbTitleShown()')
        if s.startswith('false'):
            break
        time.sleep(0.5)
    if ev('xbTitleShown()') == 'true':
        r['title'] = True
        time.sleep(0.7)
        snap('%s/%s_title.png' % (SHOTS_WIN, name))
        r['shots'].append(name + '_title.png')
        run('xbTitlePlay')
        time.sleep(0.5)
    held_before = []
    for t in range(int(seconds * 2)):
        held, press = keys_at(t)
        code = 'set the defaultStack to "xt3dTestBenchLibMCP"\n'
        if prefix:
            code += 'dispatch "%s.TestKeys" to this card with "%s"\n' % (prefix, ','.join(held) or '0')
        for c in press + [h for h in held if h not in held_before]:
            code += 'dispatch "rawKeyDown" to this card with %s\n' % c
        held_before = held
        run(code)
        i = info()
        if 'stopped by an error' in i:
            r['result'] = 'error'
            r['why'] = i[:600]
            break
        if ' ended.' in i.split('\n')[0]:
            r['result'] = 'ended'
            r['why'] = i.split('\n')[0]
            break
        if t == int(seconds):
            snap('%s/%s_game.png' % (SHOTS_WIN, name))
            r['shots'].append(name + '_game.png')
        time.sleep(0.5)
    if r['result'] == 'ok':
        if prefix:
            run('set the defaultStack to "xt3dTestBenchLibMCP"\ndispatch "%s.TestKeys" to this card with "0"' % prefix)
        r['stats'] = ev('xbGameStats()')
        run('xbTogglePause')
        time.sleep(2.5)
        r['pause'] = ev('xbPaused()') == 'true'
        snap('%s/%s_pause.png' % (SHOTS_WIN, name))
        r['shots'].append(name + '_pause.png')
        run('xbTogglePause')
        time.sleep(1.0)
        i = info()
        if 'stopped by an error' in i:
            r['result'] = 'error'
            r['why'] = 'after the pause: ' + i[:600]
    run('xbStopGame')
    log = ev('field "log"')
    r['raylib_warnings'] = [ln for ln in log.split('\n') if 'WARNING' in ln or 'ERROR' in ln][-5:]
    n1, txt = errors_count()
    if n1 != n0:
        r['error_log'] = txt.strip().split('\n')[-(n1 - n0):][:12]
        if r['result'] == 'ok':
            r['result'] = 'logged'
    r['wall_s'] = round(time.time() - t0, 1)
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('names', nargs='*')
    ap.add_argument('--seconds', type=float, default=10)
    ap.add_argument('--out')
    ap.add_argument('--redo', action='store_true')
    a = ap.parse_args()
    out = a.out or os.path.expanduser('~/projects/logs/xray_window_%s/games.jsonl' % time.strftime('%Y-%m-%d'))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    os.makedirs(SHOTS_WSL, exist_ok=True)
    done = set()
    if os.path.exists(out) and not a.redo:
        for ln in open(out):
            try:
                done.add(json.loads(ln)['game'])
            except (ValueError, KeyError):
                pass
    names = a.names or game_names()
    if gb('ping', timeout=120).startswith('OK') is False:
        sys.exit('the games bench does not answer')
    try:
        for name in names:
            if name in done:
                continue
            try:
                r = one(name, a.seconds, SHOTS_WIN)
            except Hang as h:
                # a long stall is not a hang: wait up to 90 s more for an answer
                t1 = time.time()
                back = False
                while time.time() - t1 < 90:
                    try:
                        if gb('eval', '1', timeout=10) == '1':
                            back = True
                            break
                    except Hang:
                        pass
                    time.sleep(2)
                if back:
                    r = {'game': name, 'result': 'stall', 'why': 'no answer for %d s to: %s' % (25 + round(time.time() - t1), h),
                         'stats': ev('xbGameStats()'), 'info': info()[:300]}
                    run('xbStopGame')
                    with open(out, 'a') as f:
                        f.write(json.dumps(r) + '\n')
                    print(name, 'STALL', r['why'][:80], flush=True)
                    continue
                r = {'game': name, 'result': 'hang', 'why': 'no answer in 115 s to: ' + str(h)}
                with open(out, 'a') as f:
                    f.write(json.dumps(r) + '\n')
                print(name, 'HANG: the bench is left as it is', flush=True)
                break
            with open(out, 'a') as f:
                f.write(json.dumps(r) + '\n')
            print('%-22s %-8s %s %s' % (name, r['result'], r.get('stats', ''), r['why'][:100].replace('\n', ' ')), flush=True)
    finally:
        try:
            run('global gNoMouse\nput false into gNoMouse')
        except Hang:
            print('gNoMouse NOT set back: the bench does not answer', flush=True)


if __name__ == '__main__':
    main()
