# hardglowglitchpixel: a look kept as an example (22 Dec 2026)

The first try at painting the keepsake menu look (black letters drawn by their glow) in xRay, kept on the owner's word as an
example of what NOT to get: "intense and ugly". Pictures: `Ugly_Menu_Glow.png`, `Ugly_Title_Glow.png` (the owner's);
what replaced it: `soft_glow_pause_after.png`, `soft_glow_title_after.png`.

## Why it looked like that
- **The pixels:** raylib's default font is an 8-pixel bitmap font. A 36-point menu line at the bench's double size is 72
  pixels: every letter pixel blown up nine times. Every edge is a staircase.
- **The hard glow:** the glow was 24 copies of those blocky words (8 directions x 3 rings), each a little see-through.
  Copies of a staircase are staircases: no blur anywhere, so the glow is a thick blocky rim.

## What replaced it (testbench/xt3d_testBench_lib_mcp.livecodescript, "the menu's soft glow")
- a real bold font (Ebrima Bold, then Segoe UI Bold, Arial Bold) made once at 96 pixels, with mipmaps and trilinear filtering;
- the glow words drawn into their own picture at half the view's size, blurred across and down with the neon's blur.fs,
  then added over the veil, under the black words. Strength / width: the kMenuGlow* constants.

## Seeing it again
In the bench's console line, or `tools/gamebench run`:

    global gMenuGlowStyle
    put "hardglowglitchpixel" into gMenuGlowStyle

then pause a game (Escape). `put empty into gMenuGlowStyle` for the soft look. The code: `xbPaintTextHard`.
