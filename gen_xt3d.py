#!/usr/bin/env python3
"""gen_xt3d.py - generate the xt3d bridge from raylib.h

  python3 gen_xt3d.py raylib.h

Writes: xt3d_generated.inc (C wrappers, included by xt3d_shim.c),
        xt3d.lcb (LiveCode Builder library), xt3d_raylib_manifest.json

Flattening rules
  scalars and strings ............ passed through
  Vector2/3/4, Rectangle, Matrix,
  Ray, BoundingBox ............... spread into floats
  Color .......................... 4 integers 0-255
  Image, Texture, Model, Sound ... integer handle (0 = invalid)
  struct return values ........... comma-separated string, e.g. "1.5,0,2"
Functions that need raw pointers, arrays, callbacks or varargs are skipped
and listed in the manifest with the reason.
"""
import re, sys, json, itertools

VALUE = {  # by-value math structs: (C field expressions, code per field, printf fmt)
 'Vector2':   (['x','y'],'f'), 'Vector3': (['x','y','z'],'f'),
 'Vector4':   (['x','y','z','w'],'f'), 'Quaternion': (['x','y','z','w'],'f'),
 'Rectangle': (['x','y','width','height'],'f'),
 'Color':     (['r','g','b','a'],'i'),
 'Matrix':    (['m%d'%i for i in range(16)],'f'),
 'Ray':       (['position.x','position.y','position.z','direction.x','direction.y','direction.z'],'f'),
 'BoundingBox':(['min.x','min.y','min.z','max.x','max.y','max.z'],'f'),
}
RES = {'Image':'Image','Texture':'Texture','Texture2D':'Texture','TextureCubemap':'Texture',
 'RenderTexture':'RenderTexture','RenderTexture2D':'RenderTexture','Font':'Font','Mesh':'Mesh',
 'Shader':'Shader','Material':'Material','Model':'Model','ModelAnimation':'ModelAnimation',
 'Wave':'Wave','Sound':'Sound','Music':'Music','AudioStream':'AudioStream',
 'Camera3D':'Camera3D','Camera':'Camera3D','Camera2D':'Camera2D'}
RES_TYPES = sorted(set(RES.values()))
SCALAR = {'int':'i','unsigned int':'u','unsigned char':'i','float':'f','double':'d','bool':'b','long':'l'}
CTYPE  = {'i':'int','u':'unsigned int','f':'float','d':'double','b':'bool','l':'long','s':'const char *','p':'void *','h':'int'}
LCBT   = {'i':'CInt','u':'CUInt','f':'CFloat','d':'CDouble','b':'CBool','l':'CLong','s':'ZStringNative','p':'Pointer','h':'CInt'}
LCBPUB = {'i':'Number','u':'Number','f':'Number','d':'Number','l':'Number','h':'Number','b':'Boolean','s':'String','p':'Pointer','D':'Data'}
SIG    = {'i':'i','u':'i','l':'i','h':'i','f':'f','d':'f','b':'b','s':'s','p':'p','D':'D'}
# 'D' (helpers only) = bytes, a Data value in LiveCode (a binary string in script). As a parameter the C function
# takes two: the bytes and their count (MCDataGetBytePtr / MCDataGetLength, good during the call only); as a
# return the C function returns a pointer and xt3d_BytesLength() tells how many bytes to copy (MCDataCreateWithBytes).
RTYPE  = {'v':'nothing','h':'handle','s':'string','b':'boolean','p':'pointer','D':'data'}
SKIP_NAMES = {'SetWindowIcons':'takes an array of images'}  # pointer-to-resource parameters that are really arrays

# Window guard. Most of raylib dereferences state that InitWindow creates, so a
# call made before the window exists (or after CloseWindow) crashes LiveCode.
# Every wrapper is guarded unless it is listed here as safe without a window:
# it then does nothing and returns 0 / false / "" instead.
# Safe means pure CPU work: files, images in memory, colours, collisions, audio.
# WaitTime is not: it waits on the window library's clock, which stands still with no window (ISSUES 0041).
NO_WINDOW_OK = set('''
 InitWindow IsWindowReady SetConfigFlags SetTraceLogLevel SetRandomSeed GetRandomValue
 SetTargetFPS OpenURL SaveFileText
 FileRename FileRemove FileCopy FileMove FileTextReplace FileTextFindIndex FileExists DirectoryExists
 IsFileExtension IsFileHidden GetFileLength GetFileModTime GetFileExtension GetFileName
 GetFileNameWithoutExt GetDirectoryPath GetPrevDirectoryPath GetWorkingDirectory
 GetApplicationDirectory MakeDirectory ChangeDirectory IsPathFile IsPathDirectory IsPathAbsolute
 IsFileNameValid GetDirectoryFileCount GetDirectoryFileCountEx
 GetSplinePointLinear GetSplinePointBasis GetSplinePointCatmullRom GetSplinePointBezierQuadratic
 GetSplinePointBezierCubic GetCollisionRec
 LoadImage LoadImageRaw IsImageValid UnloadImage ExportImage ExportImageAsCode GenImageText
 GetImageAlphaBorder GetImageColor GetPixelDataSize GetColor Fade
 GetCodepointCount
 GetMeshBoundingBox GetModelBoundingBox ExportMesh ExportMeshAsCode
'''.split())
NO_WINDOW_PREFIX = ('CheckCollision', 'GetRayCollision', 'GenImage', 'Color')
NO_WINDOW_IMAGE_FONT = ('ImageText', 'ImageDrawText')  # Image* functions that need the default font

def needs_window(f):
    n = f['name']
    if f['module'] == 'audio': return False   # raudio has its own device (InitAudioDevice)
    if n in NO_WINDOW_OK or n.startswith(NO_WINDOW_PREFIX): return False
    if n.startswith('Image') and not n.startswith(NO_WINDOW_IMAGE_FONT): return False
    return True

def sigcode(codes):
    out=''
    for k,g in itertools.groupby(SIG[c] for c in codes):
        n=len(list(g)); out += (str(n) if n>1 else '')+k
    return out

def parse(header):
    funcs=[]; module='core'
    for line in header.splitlines():
        m=re.match(r'//\s*(.*?)\s*\(Module: (\w+)\)',line)
        if m: module=m.group(2)
        m=re.match(r'RLAPI\s+(.*?)(\w+)\((.*)\);\s*(?://\s*(.*))?$',line)
        if not m: continue
        ret,name,params,doc=m.group(1).strip(),m.group(2),m.group(3).strip(),(m.group(4) or '').strip()
        plist=[]
        if params!='void':
            for p in params.split(','):
                p=p.strip()
                if p=='...': plist.append(('...','')); continue
                pm=re.match(r'(.*?)(\w+)$',p)
                plist.append((re.sub(r'\s+',' ',pm.group(1)).strip(),pm.group(2)))
        funcs.append(dict(name=name,ret=re.sub(r'\s+',' ',ret),params=plist,doc=doc,module=module))
    return funcs

# These read the font's letters without asking if there are any: a font whose file was missing crashed LiveCode
# (ISSUES 0084). They get raylib's default font then, as raylib's own DrawTextEx does.
FONT_NEEDS_GLYPHS = {'ImageTextEx','ImageDrawTextEx','ImageDrawTextPro','DrawTextCodepoint','GetGlyphAtlasRec'}

# Text drawn as a picture: text that comes out less than a pixel wide or high (size 0, a tiny size) made raylib scale a
# picture to nothing and crash (ISSUES 0084). Nothing is drawn then (a picture call answers 0).
TEXT_AS_IMAGE = {'ImageText':'xt_text_fits(GetFontDefault(), text, fontSize < 10 ? 10 : fontSize, 0)',
                 'ImageDrawText':'xt_text_fits(GetFontDefault(), text, fontSize < 10 ? 10 : fontSize, 0)',
                 'ImageTextEx':'xt_text_fits(xt_glyph_Font(font), text, fontSize, spacing)',
                 'ImageDrawTextEx':'xt_text_fits(xt_glyph_Font(font), text, fontSize, spacing)'}

def flatten(f):
    """returns (cparams[(name,code)], call_args[str], after[str], retcode, retexpr builder) or raises"""
    if f['name'] in SKIP_NAMES: raise ValueError(SKIP_NAMES[f['name']])
    if f['name'] in HELPER_NAMES: raise ValueError('replaced by the xt3d helper of the same name')
    if f['name'].startswith('Text') and f['module']=='text': raise ValueError('string utility; use LiveCode text handling')
    cp=[]; args=[]; after=[]
    for t,n in f['params']:
        if t=='...': raise ValueError('variable arguments')
        base=t.replace('const ','').strip()
        if base in SCALAR: cp.append((n,SCALAR[base])); args.append(n)
        elif base=='char *' and t.startswith('const'): cp.append((n,'s')); args.append(n)
        elif base in VALUE:
            fields,code=VALUE[base]; names=[n+'_'+x.replace('.','_') for x in fields]
            cp += [(x,code) for x in names]
            if base=='Color': args.append('(Color){'+','.join('(unsigned char)'+x for x in names)+'}')
            elif base=='Matrix': args.append('xt_matrix('+','.join(names)+')')
            elif base in('Ray','BoundingBox'): args.append('('+base+'){{%s,%s,%s},{%s,%s,%s}}'%tuple(names))
            else: args.append('('+base+'){'+','.join(names)+'}')
        elif base=='NPatchInfo':
            names=[n+'_'+x for x in ('x','y','width','height','left','top','right','bottom','layout')]
            cp += [(x,'f') for x in names[:4]]+[(x,'i') for x in names[4:]]
            args.append('(NPatchInfo){{%s,%s,%s,%s},%s,%s,%s,%s,%s}'%tuple(names))
        elif base=='Font' and f['name'] in FONT_NEEDS_GLYPHS: cp.append((n,'h')); args.append('xt_glyph_Font(%s)'%n)
        elif base in RES: cp.append((n,'h')); args.append('*xt_%s(%s)'%(RES[base],n))
        elif base.endswith(' *') and base[:-2] in RES and not t.startswith('const'):
            cp.append((n,'h')); args.append('xt_%s(%s)'%(RES[base[:-2]],n))
        elif 'Callback' in base: raise ValueError('callback parameter')
        else: raise ValueError('parameter type '+t)
    r=f['ret']; rb=r.replace('const ','').strip()
    call='%s(%s)'%(f['name'],', '.join(args))
    if f['name'].startswith('Unload') and f['params'] and f['params'][0][0] in RES:
        after.append('xt_free_%s(%s);'%(RES[f['params'][0][0]],f['params'][0][1]))
    if f['name']=='InitWindow': call='if (!IsWindowReady()) '+call  # a second InitWindow would orphan every GPU resource
    if f['name']=='GetFontDefault': rc='h'; body='return xt_default_Font();'   # one handle, the same every call (ISSUES 0038)
    elif r=='void': rc='v'; body=call+';'
    elif rb in SCALAR: rc=SCALAR[rb]; body='return '+call+';'
    elif rb=='char *' and r.startswith('const'): rc='s'; body='return xt_set("%s", xt_str('+call+'));'
    elif r=='void *' and f['name']=='GetWindowHandle': rc='p'; body='return '+call+';'
    elif rb in VALUE:
        fields,code=VALUE[rb]; rc='s'
        fmt=','.join(['%d' if code=='i' else '%.9g']*len(fields))
        cast='(int)' if code=='i' else '(double)'
        body='%s r = %s; return xt_set("%s", %s);'%(rb,call,fmt,', '.join(cast+'r.'+x for x in fields))
    elif rb=='RayCollision':
        rc='s'; body=('RayCollision r = %s; return xt_set("%%d,%%.9g,%%.9g,%%.9g,%%.9g,%%.9g,%%.9g,%%.9g", (int)r.hit, (double)r.distance, '
          '(double)r.point.x,(double)r.point.y,(double)r.point.z,(double)r.normal.x,(double)r.normal.y,(double)r.normal.z);')%call
    elif rb in RES: rc='h'; body='return xt_new_%s(%s);'%(RES[rb],call)
    else: raise ValueError('return type '+r)
    if after:
        if rc!='v': raise ValueError('unload with return')
        body=body+' '+' '.join(after)
    if f['name'] in TEXT_AS_IMAGE: body='if (!%s) { return%s; } %s'%(TEXT_AS_IMAGE[f['name']],'' if rc=='v' else ' 0',body)
    if needs_window(f):
        # no window: do nothing. An Unload still releases the handle number.
        idle={'v':'','s':'xt_set("%s", "")','p':'NULL','b':'false'}.get(rc,'0')
        idle=(' '.join(after)+' ' if after else '')+'return'+(' '+idle if idle else '')+';'
        body='if (!IsWindowReady()) { %s } %s'%(idle,body)
    return cp,rc,body

# rlgl (raylib's low-level layer, rlgl.h beside raylib.h): only these are wrapped, the immediate-mode drawing and
# matrix calls the raylib examples use (round 2, 30 Nov); round 3 (30 Nov late night): framebuffers, texture slots, uniforms,
# vertex arrays; round 6 (1 Dec): blend factors/mode, point mode. Compute shaders are not wrapped: the raylib 6.2 build is OpenGL 3.3, compute needs 4.3.
# Every name here must come out wrapped, or the generator stops (a silently skipped call is a missing handler).
RLGL_WRAP = set('''
 rlMatrixMode rlPushMatrix rlPopMatrix rlLoadIdentity rlTranslatef rlRotatef rlScalef
 rlBegin rlEnd rlVertex2f rlVertex3f rlTexCoord2f rlNormal3f rlColor4ub rlColor4f rlSetTexture
 rlCheckRenderBatchLimit rlDrawRenderBatchActive rlSetMatrixProjection
 rlEnableDepthTest rlDisableDepthTest rlEnableBackfaceCulling rlDisableBackfaceCulling
 rlSetBlendFactorsSeparate rlGetShaderIdDefault
 rlLoadFramebuffer rlEnableFramebuffer rlDisableFramebuffer rlFramebufferAttach rlFramebufferComplete rlUnloadFramebuffer
 rlBindFramebuffer rlBlitFramebuffer rlActiveDrawBuffers rlLoadTextureDepth rlUnloadTexture
 rlEnableShader rlDisableShader rlGetLocationUniform rlSetUniformSampler rlSetUniformMatrix
 rlActiveTextureSlot rlEnableTexture rlDisableTexture
 rlGetMatrixModelview rlGetMatrixProjection rlClearColor rlClearScreenBuffers rlEnableColorBlend rlDisableColorBlend
 rlEnableDepthMask rlDisableDepthMask rlViewport rlGetFramebufferWidth rlGetFramebufferHeight
 rlGetCullDistanceNear rlGetCullDistanceFar rlLoadDrawQuad rlLoadDrawCube
 rlEnableVertexArray rlDisableVertexArray rlSetVertexAttribute rlEnableVertexAttribute
 rlSetBlendFactors rlSetBlendMode rlEnablePointMode rlDisablePointMode
 rlLoadVertexArray rlUnloadVertexArray rlUnloadVertexBuffer rlColor3f rlOrtho rlSetMatrixModelview
'''.split())

# hand-written helpers in xt3d_shim.c: (name, return code, [(param,code)], description)
def P(s): return [(n,c) for n,c in (x.split(':') for x in s.split())] if s else []
CAM3='px:f py:f pz:f tx:f ty:f tz:f ux:f uy:f uz:f fovy:f projection:i'
EXTRA=[
 ('Version','s','', 'Bridge and raylib version string'),
 ('InitHidden','v','width:i height:i title:s','Open the raylib window hidden, for rendering into a LiveCode image'),
 ('CameraCreate','h',CAM3,'Create a 3D camera; returns a camera handle'),
 ('CameraSet','v','camera:h '+CAM3,'Replace every field of a 3D camera'),
 ('CameraGet','s','camera:h','Camera fields as px,py,pz,tx,ty,tz,ux,uy,uz,fovy,projection'),
 ('CameraFree','v','camera:h','Release a 3D camera handle'),
 ('Camera2DCreate','h','offsetX:f offsetY:f targetX:f targetY:f rotation:f zoom:f','Create a 2D camera; returns a handle'),
 ('Camera2DSet','v','camera:h offsetX:f offsetY:f targetX:f targetY:f rotation:f zoom:f','Replace every field of a 2D camera'),
 ('Camera2DFree','v','camera:h','Release a 2D camera handle'),
 ('ImageInfo','s','image:h','width,height,mipmaps,format of an image'),
 ('TextureInfo','s','texture:h','id,width,height,mipmaps,format of a texture'),
 ('RenderTextureGetTexture','h','target:h','Borrowed texture handle for a render texture colour buffer; do not unload'),
 ('ModelInfo','s','model:h','meshCount,materialCount,boneCount of a model'),
 ('ModelGetMesh','h','model:h index:i','Borrowed mesh handle from a model (0-based); do not unload'),
 ('ModelSetTransform','v','model:h '+' '.join('m%d:f'%i for i in range(16)),'Set the local transform matrix of a model'),
 ('ModelGetTransform','s','model:h','Local transform matrix of a model as 16 numbers m0..m15'),
 ('ModelSetMaterialTexture','v','model:h material:i mapType:i texture:h','Set a texture on one of a model\'s materials'),
 ('ModelSetMaterialColor','v','model:h material:i mapType:i r:i g:i b:i a:i','Set a map colour on one of a model\'s materials'),
 ('ModelSetMaterialShader','v','model:h material:i shader:h','Set the shader of one of a model\'s materials'),
 ('MaterialSetColor','v','material:h mapType:i r:i g:i b:i a:i','Set a map colour on a standalone material'),
 ('MaterialSetShader','v','material:h shader:h','Set the shader of a standalone material'),
 ('LoadModelAnimations','s','fileName:s','Load every animation in a file; returns firstHandle,count (handles are consecutive)'),
 ('UnloadModelAnimations','v','firstHandle:h','Unload an animation set returned by LoadModelAnimations'),
 ('ModelAnimationInfo','s','anim:h','name,boneCount,keyframeCount of an animation'),
 ('SetShaderValueFloats','v','shader:h locIndex:i count:i a:f b:f c:f d:f','Set a float, vec2, vec3 or vec4 uniform (count = 1..4)'),
 ('SetShaderValueInt','v','shader:h locIndex:i value:i','Set an int or sampler uniform'),
 ('SetShaderValueV','v','shader:h locIndex:i uniformType:i numbers:s','Set a uniform array from a number list (uniformType = ShaderUniformDataType; count = numbers / components)'),
 ('ShaderSetLocation','v','shader:h locIndex:i location:i','Set shader.locs[locIndex] (ShaderLocationIndex) to a location from GetShaderLocation; the default shader is left alone'),
 ('FontInfo','s','font:h','baseSize,glyphCount,glyphPadding of a font'),
 ('LoadFontEx','h','fileName:s fontSize:i codepoints:s','Load a font with the codepoints of a number list ("" = the default 95 characters)'),
 ('LoadCodepoints','s','text:s','Every codepoint of a UTF-8 text as a number list (up to about 1100)'),
 ('LoadDroppedFiles','s','','Paths of the files dropped on the window since the last call, one a line ("" when none); clears the drop so IsFileDropped is false again'),
 ('FontGlyph','s','font:h index:i','Glyph index of a font: value,offsetX,offsetY,advanceX,recX,recY,recWidth,recHeight ("" outside the font)'),
 ('FontGetTexture','h','font:h','Borrowed texture handle for a font atlas; do not unload'),
 ('LoadFontAtlas','h','fileName:s fontSize:i codepoints:s fontType:i padding:i packMethod:i','A font via LoadFontData + GenImageFontAtlas (fontType 0 default, 1 bitmap, 2 SDF; packMethod 0 simple, 1 skyline)'),
 ('GetRayCollisionModel','s','ray_px:f ray_py:f ray_pz:f ray_dx:f ray_dy:f ray_dz:f model:h','Nearest ray hit over every mesh of a model: hit,distance,px,py,pz,nx,ny,nz'),
 ('RenderTextureExport','b','target:h fileName:s','Save a render texture to an image file, right way up'),
 ('RenderTextureToImageData','p','target:h','Pointer to the frame converted to LiveCode imageData layout (0RGB, top row first)'),
 ('ImageDataSize','i','','Byte count of the buffer last produced by RenderTextureToImageData'),
 ('AlphaDataSize','i','','Byte count of the alpha buffer (one byte per pixel)'),
 ('RenderTextureToAlphaData','p','target:h','Pointer to the frame alpha channel, one byte per pixel, top row first'),
 ('MeshFromText','h','vertices:s texcoords:s indices:s','Build and upload a mesh from number lists: x,y,z per vertex; optional u,v per vertex; optional 0-based triangle indices'),
 ('MeshInfo','s','mesh:h','vertexCount,triangleCount,indexed(0/1) of a mesh'),
 ('SetBackfaceCulling','v','enabled:b','Turn back-face culling on or off for what is drawn next'),
 ('SetCullFace','v','mode:i','Which faces to cull: 0 = front (for inside-out models), 1 = back (normal)'),
 ('SetWireMode','v','enabled:b','Draw what follows as wireframe'),
 ('SetDepthTest','v','enabled:b','Turn depth testing on or off for what is drawn next'),
 ('SetLineWidth','v','width:f','Line width for what is drawn next'),
 ('rlMultMatrixf','v',' '.join('m%d:f'%i for i in range(16)),'rlgl: multiply the current matrix by 16 numbers m0..m15 (raylib field order, as ModelSetTransform)'),
 ('rlVertexList','v','dims:i numbers:s','rlgl: rlVertex2f (dims 2) or rlVertex3f (dims 3) for every 2 or 3 numbers of a list, between rlBegin and rlEnd'),
 ('rlTexturedVertexList','v','numbers:s','rlgl: rlTexCoord2f + rlVertex3f for every 5 numbers u,v,x,y,z of a list, between rlBegin and rlEnd'),
 ('rlLoadTexture','u','width:i height:i format:i mipmapCount:i','rlgl: an empty GPU texture (rlLoadTexture with no data); returns its GL id'),
 ('rlLoadTextureCubemap','u','size:i format:i mipmapCount:i','rlgl: an empty cubemap texture (6 faces of size x size, no data); returns its GL id'),
 ('rlSetUniform','v','locIndex:i numbers:s uniformType:i','rlgl: set a uniform of the enabled shader from a number list (count = numbers / components)'),
 ('rlLoadVertexBuffer','u','numbers:s dynamic:b','rlgl: a vertex buffer of floats from a number list; returns its GL id'),
 ('ShaderGetId','u','shader:h','shader.id, the GL program id (for rlEnableShader, rlGetLocationUniform)'),
 ('RenderTextureFromIds','h','fboId:u colorId:u depthId:u width:i height:i','A render texture handle from GL ids (rlLoadFramebuffer, rlLoadTexture, rlLoadTextureDepth); UnloadRenderTexture frees all three'),
 ('RenderTextureGetDepth','h','target:h','Borrowed texture handle for a render texture depth buffer; do not unload'),
 ('TextureFromId','h','id:u width:i height:i mipmaps:i format:i','A texture handle for a GL texture id; UnloadTexture on it deletes that GL texture (leave it alone if something else frees the id)'),
 ('MeshGetVaoId','u','mesh:h','mesh.vaoId, the GL vertex array id (for rlEnableVertexArray)'),
 ('MeshSetVboId','v','mesh:h index:i id:u','mesh.vboId[index] = id (0..6; 5 = texcoords2) so UnloadMesh frees that buffer'),
 ('BytesLength','i','','Byte count of the most recent bytes result (LoadImageColors)'),
 ('LoadImageColors','D','image:h','Pixels of an image as bytes: r,g,b,a (4 bytes a pixel), top row first (byteToNum to read)'),
 ('ImageFromBytes','h','width:i height:i format:i data:D','A new image from bytes in a PixelFormat (7 = r,g,b,a, 4 bytes a pixel, top row first); 0 if there are too few'),
 ('UpdateTexture','v','texture:h data:D','Replace a texture\'s pixels with bytes in its own format (nothing if there are too few)'),
 ('UpdateTextureRec','v','texture:h x:i y:i width:i height:i data:D','Replace a rectangle of a texture (inside it) with bytes in its format'),
 ('LoadImageAnim','s','fileName:s','Load an animated GIF: returns image,frames ("0,0" if it fails); the image is the first frame, every frame stays in the bridge for UpdateTextureFromImage'),
 ('UpdateTextureFromImage','v','texture:h image:h frame:i','UpdateTexture from an image of the texture\'s size (frame: of a LoadImageAnim image, else 0); converts the format if needed'),
 ('UpdateTextureRecFromImage','v','texture:h x:i y:i image:h','Copy a whole image into a texture at x,y (it must fit inside); converts the format if needed'),
 ('ImageKernelConvolution','v','image:h kernel:s','Apply a square convolution kernel given as a number list (9 numbers = 3x3)'),
 ('MeshGetArray','D','mesh:h which:s','One array of a mesh as a number list (text): vertices, texcoords, texcoords2, normals, tangents, colors (0..255) or indices; empty if the mesh has none'),
 ('MeshFromArrays','h','vertices:s texcoords:s normals:s colors:s indices:s','Build and upload a mesh from number lists as given: x,y,z a vertex; u,v / x,y,z normals / r,g,b,a each "" or one set a vertex; indices "" or 0-based, 3 a triangle'),
 ('GetRayCollisionMeshTriangle','s','ray_px:f ray_py:f ray_pz:f ray_dx:f ray_dy:f ray_dz:f mesh:h '+' '.join('m%d:f'%i for i in range(16)),'GetRayCollisionMesh with the hit triangle: hit,distance,px,py,pz,nx,ny,nz,triangle (0-based, -1 for none)'),
 ('DrawSplineLinear','v','points:s thick:f r:i g:i b:i a:i','Draw spline: Linear, from a number list x,y,x,y... (at least 2 points)'),
 ('DrawSplineBasis','v','points:s thick:f r:i g:i b:i a:i','Draw spline: B-Spline, from a number list x,y,x,y... (at least 4 points)'),
 ('DrawSplineCatmullRom','v','points:s thick:f r:i g:i b:i a:i','Draw spline: Catmull-Rom, from a number list x,y,x,y... (at least 4 points)'),
 ('DrawSplineBezierQuadratic','v','points:s thick:f r:i g:i b:i a:i','Draw spline: Quadratic Bezier [p1, c2, p3, c4...], from a number list x,y,x,y... (at least 3 points)'),
 ('DrawSplineBezierCubic','v','points:s thick:f r:i g:i b:i a:i','Draw spline: Cubic Bezier [p1, c2, c3, p4, c5, c6...], from a number list x,y,x,y... (at least 4 points)'),
 ('DrawLineStrip','v','points:s r:i g:i b:i a:i','Lines sequence from a number list x,y,x,y... (at least 2 points)'),
 ('DrawTriangleFan','v','points:s r:i g:i b:i a:i','Triangle fan (first point is the centre) from a number list x,y,x,y... (at least 3 points)'),
 ('DrawTriangleStrip','v','points:s r:i g:i b:i a:i','Triangle strip from a number list x,y,x,y... (at least 3 points)'),
 ('ComputeCRC32','u','data:D','CRC32 of bytes (a number)'),
 ('ComputeMD5','s','data:D','MD5 of bytes as hex text: 4 words %08X as raylib prints them (not the usual MD5 byte order)'),
 ('ComputeSHA1','s','data:D','SHA1 of bytes as hex text (5 words %08X)'),
 ('ComputeSHA256','s','data:D','SHA256 of bytes as hex text (8 words %08X)'),
 ('EncodeDataBase64','s','data:D','Base64 text of bytes ("" past about 6100 bytes)'),
 ('DecodeDataBase64','D','text:s','The bytes of a Base64 text'),
 ('MusicSetLooping','v','music:h looping:b','Set music.looping (music streams loop by default)'),
 ('MusicIsLooping','b','music:h','music.looping'),
 ('ModelSetMaterialValue','v','model:h material:i mapType:i value:f','Set maps[mapType].value of one of a model\'s materials (metalness, roughness...)'),
 ('MaterialSetValue','v','material:h mapType:i value:f','Set maps[mapType].value of a standalone material'),
 ('LoadTransforms','h','numbers:s','A transform set for DrawMeshInstanced from a number list, 16 numbers a matrix (m0..m15 as ModelSetTransform); 0 on bad input'),
 ('TransformsCount','i','transforms:h','Matrices in a transform set'),
 ('UnloadTransforms','v','transforms:h','Free a transform set'),
 ('DrawMeshInstanced','v','mesh:h material:h transforms:h instances:i','Draw a mesh once per matrix of a transform set (instances <= 0: all); its shader reads the matrix from the instanceTransform attribute'),
 ('ModelBones','D','model:h','Every bone of a model, a line each: name,parent (parent -1 for a root); empty with no skeleton'),
 ('ModelBindPose','s','model:h bone:i','One bone of a model\'s bind pose (0-based): tx,ty,tz, qx,qy,qz,qw, sx,sy,sz; empty for a bad bone'),
 ('ModelAnimationPose','s','anim:h frame:i bone:i','One bone of an animation keyframe pose (frame clamped to the keyframes): tx,ty,tz, qx,qy,qz,qw, sx,sy,sz; empty for a bad bone'),
 ('ModelAnimationPoses','D','anim:h frame:i','Every bone of an animation keyframe pose, a line of 10 numbers each (tx,ty,tz, qx,qy,qz,qw, sx,sy,sz; frame clamped)'),
 ('ModelGetMaterial','h','model:h index:i','Material handle copied from a model (0-based) for DrawMesh; take it once, never unload it'),
 ('ModelSetBoneMatrix','v','model:h bone:i '+' '.join('m%d:f'%i for i in range(16)),'Set model.boneMatrices[bone] to 16 numbers m0..m15 (inverse bind times posed bone matrix); the skinning on the next draw uses it'),
 ('LoadAutomationEventList','h','fileName:s','An automation event list from a .rae text file, or a new empty one ("" file name); 0 when 16 are loaded'),
 ('UnloadAutomationEventList','v','list:h','Free an automation event list (stops recording into it first)'),
 ('ExportAutomationEventList','b','list:h fileName:s','Save an automation event list as a .rae text file'),
 ('SetAutomationEventList','v','list:h','The list raylib records into (0: none, which also stops recording)'),
 ('StartAutomationEventRecording','v','','Start recording input into the list set with SetAutomationEventList (nothing when none is set)'),
 ('StopAutomationEventRecording','v','','Stop recording automation events'),
 ('AutomationEventCount','i','list:h','Number of events in an automation event list'),
 ('AutomationEventInfo','s','list:h index:i','One event (0-based): frame,type,p0,p1,p2,p3; empty for a bad index'),
 ('PlayAutomationEvent','v','list:h index:i','Play one event of a list (0-based) into raylib\'s input state; skipped while recording or when its numbers are out of range'),
 ('UpdateAudioStream','v','stream:h data:D frameCount:i','Feed frameCount frames to an audio stream as bytes in its own sample size and channels (8-bit unsigned, 16-bit signed, 32-bit float); nothing if there are too few bytes'),
 ('AudioStreamInfo','s','stream:h','sampleRate,sampleSize,channels of an audio stream'),
 ('WaveInfo','s','wave:h','frameCount,sampleRate,sampleSize,channels of a wave'),
 ('WaveData','D','wave:h','The samples of a wave as bytes in its own sample size, channels interleaved (WaveFormat first to choose it)'),
 ('WaveFromData','h','data:D frameCount:i sampleRate:i sampleSize:i channels:i','A wave from sample bytes (copied; UnloadWave frees them); 0 for a bad size or too few bytes'),
 ('SamplesToData','D','numbers:s sampleSize:i','A number list of samples (-1..1) as bytes of a sample size: 8 (unsigned), 16 (signed) or 32 (float)'),
 ('DataToSamples','D','data:D sampleSize:i','Sample bytes of a sample size (8, 16 or 32) as a number list (-1..1 for 8 and 16 bits)'),
 ('FFTMagnitudes','D','numbers:s','Spectrum of a number list whose length is a power of two (2..8192): the first half of the bins, each magnitude / length, as a number list'),
 ('AudioStreamGenerator','v','stream:h waveType:s frequency:i','Feed an audio stream from a sound maker in C (its callback): "sine", "square", "triangle" or "sawtooth" at 20..12500 Hz; "" stops it; one stream at a time'),
 ('AudioStreamGeneratorSamples','D','count:i','The last count samples (1..4096) the C sound maker made, oldest first, as a number list (for drawing)'),
 ('MusicStreamEffect','v','music:h effect:s enabled:b','Turn a C effect (a stream processor) on a music stream on or off: "lowpass" (70 Hz) or "delay" (one second); one music each at a time'),
 ('AudioMixedProcessor','v','enabled:b exponent:f','A C processor on everything the audio device mixes: each sample raised to exponent (0.1..10), the average volume kept; turn it off before CloseAudioDevice'),
 ('AudioMixedVolume','s','','The last 400 average volumes of the mixed processor, oldest first, as a number list'),
 ('TraceLogCapture','v','enabled:b','Start or stop collecting raylib\'s log lines for xt3d_TraceLogLines (works before the window opens; stopping empties them); shares raylib\'s one log callback with SetTraceLogFile'),
 ('TraceLogLines','s','','raylib\'s log lines collected since the last call, oldest first, one per line as level TAB text (levels: 1 trace, 2 debug, 3 info, 4 warning, 5 error, 6 fatal; -1 = lines dropped, more than 200 between calls)'),
 ('GifBegin','b','','Start recording the window to a GIF at its render size (msf_gif, in C); false with no window or already recording'),
 ('GifFrame','b','centiseconds:i','Add the screen as one GIF frame shown for centiseconds; call it at the end of the drawing, before EndDrawing; false (skipped) when not recording or the window size changed since GifBegin'),
 ('GifEnd','i','fileName:s','Finish the GIF recording and write it to fileName (empty: throw it away); answers the bytes written, -1 on failure'),
 ('LoadVrStereoConfig','h','hResolution:i vResolution:i hScreenSize:f vScreenSize:f eyeToScreenDistance:f lensSeparationDistance:f interpupillaryDistance:f k0:f k1:f k2:f k3:f ca0:f ca1:f ca2:f ca3:f','A VR stereo config from a VR device given as numbers (k0..k3 lens distortion, ca0..ca3 chromatic aberration); answers a config handle (0: 8 loaded already)'),
 ('VrStereoConfigInfo','s','config:h','leftLensCenter, rightLensCenter, leftScreenCenter, rightScreenCenter, scale, scaleIn of a VR config as 12 numbers (for the distortion shader)'),
 ('BeginVrStereoMode','v','config:h','Begin stereo rendering with a VR config (EndVrStereoMode ends it)'),
 ('UnloadVrStereoConfig','v','config:h','Unload a VR config'),
 ('BeginStencilMask','v','','Begin a shape clip: what is drawn next only marks the shape (the window\'s stencil buffer), nothing shows'),
 ('BeginStencilClip','v','','After BeginStencilMask and the mask drawing: what is drawn next shows only inside the shape'),
 ('EndStencilClip','v','','End the shape clip (window only: drawing into a render texture is not clipped)'),
 ('glEnable','v','cap:u','Plain OpenGL glEnable (e.g. 34370 = GL_PROGRAM_POINT_SIZE); call rlDrawRenderBatchActive first'),
 ('glDisable','v','cap:u','Plain OpenGL glDisable'),
 ('glDrawArrays','v','mode:u first:i count:i','Plain OpenGL glDrawArrays from the bound vertex array (mode 0 = GL_POINTS, 1 lines, 4 triangles); count must not pass the end of its buffers'),
 ('GLVersion','s','','The window\'s OpenGL version, renderer and shading language version, one a line'),
 ('ComputeSupported','b','','True when the window\'s OpenGL (4.3 or newer) runs compute shaders and shader storage buffers (the rl compute calls; done in the bridge, the raylib 6.2 build is OpenGL 3.3)'),
 ('rlLoadShader','u','code:s type:i','rlgl: compile one shader stage from code (type 35633 vertex, 35632 fragment, 37305 = RL_COMPUTE_SHADER); its id, 0 when it does not compile (reason in raylib\'s log); needs OpenGL 4.3'),
 ('rlLoadShaderProgramCompute','u','csId:u','rlgl: link a compiled compute shader into a program for rlEnableShader; 0 on failure'),
 ('rlUnloadShader','v','id:u','rlgl: unload a shader stage made with xt3d_rlLoadShader'),
 ('rlUnloadShaderProgram','v','id:u','rlgl: unload a program made with xt3d_rlLoadShaderProgramCompute'),
 ('rlComputeShaderDispatch','v','groupX:u groupY:u groupZ:u','rlgl: run the enabled compute program on groupX x groupY x groupZ work groups (a memory barrier follows)'),
 ('rlLoadShaderBuffer','u','size:u usageHint:i','rlgl: a shader storage buffer (SSBO) of size bytes filled with zeros (usageHint 0 = RL_DYNAMIC_COPY); its GL id, 0 on failure'),
 ('rlUnloadShaderBuffer','v','ssboId:u','rlgl: unload a shader storage buffer'),
 ('rlUpdateShaderBufferUInts','i','id:u numbers:s offset:u','rlgl: rlUpdateShaderBuffer with a number list of 32-bit unsigned whole numbers (GLSL uint; negatives wrap as in C) from byte offset; answers how many were written'),
 ('rlReadShaderBufferUInts','D','id:u count:i offset:u','rlgl: rlReadShaderBuffer as a number list: count 32-bit unsigned whole numbers from byte offset'),
 ('rlBindShaderBuffer','v','id:u index:u','rlgl: bind a shader storage buffer to binding point index (layout(std430, binding = index))'),
 ('ResultLength','i','','Length in bytes of the most recent text result (diagnostic)'),
 ('ResultByte','i','index:i','One byte of the most recent text result, 0-based (diagnostic)'),
 ('SetTraceLogFile','b','fileName:s','Send raylib\'s log messages to a text file (empty name: back to the console); works before the window opens'),
 ('HandleCount','i','typeName:s','Number of live handles of a type such as "Model" or "Texture"'),
]

HELPER_NAMES={e[0] for e in EXTRA}

def main():
    hdr=open(sys.argv[1] if len(sys.argv)>1 else 'raylib.h').read()
    ver=re.search(r'RAYLIB_VERSION\s+"([^"]+)"',hdr).group(1)
    funcs=parse(hdr); entries=[]; inc=[]
    import os
    rlgl_path=os.path.join(os.path.dirname(os.path.abspath(sys.argv[1] if len(sys.argv)>1 else 'raylib.h')),'rlgl.h')
    rl_funcs=[f for f in parse(open(rlgl_path).read()) if f['name'] in RLGL_WRAP]
    seen=set()
    for f in rl_funcs:
        f['module']='rlgl'
    rl_funcs=[f for f in rl_funcs if not (f['name'] in seen or seen.add(f['name']))]   # first declaration only
    funcs += rl_funcs
    for f in funcs:
        e=dict(raylib=f['name'],module=f['module'],description=f['doc'],
               c_prototype='%s %s(%s)'%(f['ret'],f['name'],', '.join((t+' '+n).strip() for t,n in f['params']) or 'void'))
        try:
            cp,rc,body=flatten(f)
        except ValueError as ex:
            e.update(status='skipped',reason=str(ex)); entries.append(e); continue
        cname='xt3d_'+f['name']
        inc.append('XT3D_API %s %s(%s) { %s }'%(('int' if rc=='s' else CTYPE.get(rc,'void')) if rc!='v' else 'void',cname,
                   ', '.join(CTYPE[c]+(' ' if not CTYPE[c].endswith('*') else '')+n for n,c in cp) or 'void',body))
        e.update(status='wrapped',xt3d=cname,needs_window=needs_window(f),signature=sigcode([c for _,c in cp]),returns=SIG.get(rc,''),
                 params=[dict(name=n,type=LCBPUB[c],handle=(c=='h')) for n,c in cp],
                 returns_type=RTYPE.get(rc,'number'),
                 _lcb=(cp,rc))
        entries.append(e)
    missing=[n for n in sorted(RLGL_WRAP) if not any(e.get('raylib')==n and e['status']=='wrapped' for e in entries)]
    if missing: sys.exit('gen_xt3d: rlgl calls not wrapped: '+' '.join(missing))
    for name,rc,ps,doc in EXTRA:
        cp=P(ps)
        entries.append(dict(raylib=None,module='xt3d',description=doc,status='helper',xt3d='xt3d_'+name,
            signature=sigcode([c for _,c in cp]),returns=SIG.get(rc,''),
            params=[dict(name=n,type=LCBPUB[c],handle=(c=='h')) for n,c in cp],
            returns_type=RTYPE.get(rc,'number'),_lcb=(cp,rc)))
    open('xt3d_generated.inc','w').write('/* generated by gen_xt3d.py from raylib %s - do not edit */\n'%ver+'\n'.join(inc)+'\n')
    # ---- LCB
    L=['-- generated by gen_xt3d.py from raylib %s - do not edit'%ver,'library org.xtalk.raylibxtalk','',
       'metadata title is "raylib-xtalk (xt3d)"','metadata author is "xAction"','metadata version is "0.2.1"','',
       'use com.livecode.foreign','',
       '-- Bytes (Data) in and out: the engine\'s own Data calls, as LiveCode\'s and OXT\'s extensions use them',
       'private foreign handler MCDataCreateWithBytes(in pBytes as Pointer, in pCount as LCUIndex, out rData as Data) returns CBool binds to "<builtin>"',
       'private foreign handler MCDataGetBytePtr(in pData as Data) returns Pointer binds to "<builtin>"',
       'private foreign handler MCDataGetLength(in pData as Data) returns LCUIndex binds to "<builtin>"','',
       '-- Text results: the C side writes into its own buffer and returns the length;',
       '-- this reads the bytes back one at a time. No C string ever crosses the boundary.',
       'private handler xtResult(in pLength as Number) returns String',
       '\tvariable tOut as String','\tvariable tIndex as Number','\tvariable tCode as Number',
       '\tput "" into tOut',
       '\tput 0 into tIndex',
       '\trepeat while tIndex < pLength',
       '\t\tunsafe','\t\t\tput _xt3d_ResultByte(tIndex) into tCode','\t\tend unsafe',
       '\t\tput the char with code tCode after tOut',
       '\t\tadd 1 to tIndex',
       '\tend repeat','\treturn tOut','end handler','']
    for e in entries:
        if '_lcb' not in e: continue
        cp,rc=e['_lcb']; nm=e['xt3d']; priv='_'+nm
        fp=', '.join(('in p%d as Pointer, in p%dLen as CInt'%(i,i)) if c=='D' else 'in p%d as %s'%(i,LCBT[c]) for i,(n,c) in enumerate(cp))
        fr='nothing' if rc=='v' else ('CInt' if rc=='s' else ('Pointer' if rc=='D' else LCBT[rc]))
        L.append('private foreign handler %s(%s) returns %s binds to "c:xt3d>%s!cdecl"'%(priv,fp,fr,nm))
        pp=', '.join('in p%s as %s'%(n[0].upper()+n[1:],LCBPUB[c]) for n,c in cp)
        pr='nothing' if rc=='v' else LCBPUB[rc]
        callargs=', '.join(('MCDataGetBytePtr(p%s), MCDataGetLength(p%s)'%(((n[0].upper()+n[1:]),)*2)) if c=='D' else 'p%s'%(n[0].upper()+n[1:]) for n,c in cp)
        L.append('public handler %s(%s) returns %s'%(nm,pp,pr))
        if rc=='D':
            L += ['\tvariable tPtr as Pointer','\tvariable tData as Data','\tunsafe','\t\tput %s(%s) into tPtr'%(priv,callargs),
                  '\t\tMCDataCreateWithBytes(tPtr, _xt3d_BytesLength(), tData)','\tend unsafe','\treturn tData']
        elif rc=='s':
            L += ['\tvariable tLength as Number','\tunsafe','\t\tput %s(%s) into tLength'%(priv,callargs),'\tend unsafe','\treturn xtResult(tLength)']
        else:
            L.append('\tunsafe')
            L.append(('\t\t%s(%s)' if rc=='v' else '\t\treturn %s(%s)')%(priv,callargs))
            L.append('\tend unsafe')
        L.append('end handler'); L.append('')
    L += ['-- Frame transfer: copies the latest converted frame into a Data value for "set the imageData of image"',

          'public handler xt3d_RenderTextureImageData(in pTarget as Number) returns Data',
          '\tvariable tPtr as Pointer','\tvariable tData as Data',
          '\tunsafe',
          '\t\tput _xt3d_RenderTextureToImageData(pTarget) into tPtr',
          '\t\tMCDataCreateWithBytes(tPtr, _xt3d_ImageDataSize(), tData)','\tend unsafe','\treturn tData','end handler','',
          'public handler xt3d_RenderTextureAlphaData(in pTarget as Number) returns Data',
          '\tvariable tPtr as Pointer','\tvariable tData as Data',
          '\tunsafe',
          '\t\tput _xt3d_RenderTextureToAlphaData(pTarget) into tPtr',
          '\t\tMCDataCreateWithBytes(tPtr, _xt3d_AlphaDataSize(), tData)','\tend unsafe','\treturn tData','end handler','','end library','']
    open('xt3d.lcb','w').write('\n'.join(L))
    for e in entries: e.pop('_lcb',None)
    enums={}
    for m in re.finditer(r'typedef enum \{(.*?)\}\s*(\w+);',hdr,re.S):
        vals={}; cur=-1
        for ln in m.group(1).splitlines():
            ln=ln.split('//')[0].strip().rstrip(',')
            if not ln: continue
            if '=' in ln: k,v=[x.strip() for x in ln.split('=')]; cur=int(v,0)
            else: k=ln; cur+=1
            vals[k]=cur
        enums[m.group(2)]=vals
    colors={m.group(1):[int(x) for x in m.group(2).split(',')] for m in re.finditer(r'#define (\w+)\s+CLITERAL\(Color\)\{\s*([\d, ]+)\}',hdr)}
    n=lambda s: sum(1 for e in entries if e['status']==s)
    json.dump(dict(raylib_version=ver,counts=dict(raylib_functions=len(funcs),wrapped=n('wrapped'),skipped=n('skipped'),helpers=n('helper')),
        conventions=dict(handles='Images, textures, models, sounds, cameras etc. are positive integers; 0 means invalid',
            colors='Four integers 0-255: r,g,b,a', vectors='Spread into separate numbers',
            struct_returns='Comma-separated string', signature='s=string i=integer f=number b=boolean p=pointer D=bytes (LiveCode Data: a binary string); digit = repeat count'),
        functions=entries,enums=enums,colors=colors),open('xt3d_raylib_manifest.json','w'),indent=1)
    print('raylib',ver,'functions',len(funcs),'wrapped',n('wrapped'),'skipped',n('skipped'),'helpers',n('helper'))
if __name__=='__main__': main()
