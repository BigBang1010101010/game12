"""Reescribe las imagenes JPEG de un .glb con Blender (libjpeg estandar) para que Godot las lea.
Uso: blender-python tools/glb_imagenes.py archivo.glb [calidad]"""
import bpy, sys, json, struct, os, tempfile
F = sys.argv[1]; Q = int(sys.argv[2]) if len(sys.argv) > 2 else 88
b = open(F, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); bo = 20 + n + 8; blen = struct.unpack('<I', b[20 + n:24 + n])[0]; bin_ = b[bo:bo + blen]
sc = bpy.context.scene; sc.render.image_settings.file_format = 'JPEG'; sc.render.image_settings.quality = Q; tmp = tempfile.mkdtemp()
nuevos = {}
for i, im in enumerate(j.get('images', [])):
    if im.get('mimeType') != 'image/jpeg': continue
    v = j['bufferViews'][im['bufferView']]; o = v.get('byteOffset', 0); src = os.path.join(tmp, f'{i}.jpg'); open(src, 'wb').write(bin_[o:o + v['byteLength']])
    img = bpy.data.images.load(src); dst = os.path.join(tmp, f'{i}_n.jpg'); img.save_render(dst, scene=sc); nuevos[im['bufferView']] = open(dst, 'rb').read()
# rearma el buffer
out = bytearray(); 
for k, v in enumerate(j['bufferViews']):
    o = v.get('byteOffset', 0); datos = nuevos.get(k, bin_[o:o + v['byteLength']])
    while len(out) % 4: out += b'\0'
    v['byteOffset'] = len(out); v['byteLength'] = len(datos); out += datos
while len(out) % 4: out += b'\0'
j['buffers'][0]['byteLength'] = len(out)
js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * ((4 - len(js) % 4) % 4)
total = 12 + 8 + len(js) + 8 + len(out)
open(F, 'wb').write(struct.pack('<III', 0x46546C67, 2, total) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(out), 0x004E4942) + bytes(out))
print('imagenes reescritas', len(nuevos))
