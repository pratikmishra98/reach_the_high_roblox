"""Convert the Polyfork tower's linear vertex colors into a Roblox-ready color atlas.

Usage: python3 tools/prepare_farm_tower.py source.glb output.glb palette.png
The opaque tower and translucent glazing are separate, static meshes.
"""
import json
import math
from pathlib import Path
import struct
import sys
import zlib

source, output, palette_file = map(Path, sys.argv[1:])
raw = source.read_bytes()
json_len = struct.unpack_from("<I", raw, 12)[0]
doc = json.loads(raw[20:20+json_len])
binary = raw[28+json_len:]


def accessor(index):
    acc = doc["accessors"][index]
    view = doc["bufferViews"][acc["bufferView"]]
    fmt = {5126: "f", 5123: "H", 5125: "I"}[acc["componentType"]]
    count = {"SCALAR": 1, "VEC3": 3}[acc["type"]]
    fmt = "<" + fmt*count
    stride = view.get("byteStride", struct.calcsize(fmt))
    start = view.get("byteOffset", 0)+acc.get("byteOffset", 0)
    return [struct.unpack_from(fmt, binary, start+i*stride) for i in range(acc["count"])]


def srgb(v):
    return round(255*max(0,min(1,12.92*v if v<=.0031308 else 1.055*v**(1/2.4)-.055)))


groups = {0: {"p": [], "n": [], "c": [], "i": []},
          1: {"p": [], "n": [], "c": [], "i": []}}


def visit(index, parent=(0,0,0)):
    node = doc["nodes"][index]
    assert not any(k in node for k in ("matrix", "rotation", "scale")), node
    offset = tuple(a+b for a,b in zip(parent,node.get("translation",(0,0,0))))
    if "mesh" in node:
        for p in doc["meshes"][node["mesh"]]["primitives"]:
            g = groups[p.get("material",0)]
            base = len(g["p"])
            attrs=p["attributes"]
            g["p"].extend(tuple(a+b for a,b in zip(v,offset)) for v in accessor(attrs["POSITION"]))
            g["n"].extend(accessor(attrs["NORMAL"]))
            g["c"].extend(accessor(attrs["COLOR_0"]))
            g["i"].extend(base+n for n, in accessor(p["indices"]))
    for child in node.get("children",[]):
        visit(child,offset)


for index in doc["scenes"][doc.get("scene",0)]["nodes"]:
    visit(index)
for group in groups.values():
    assert len(group["i"])%3==0 and len(group["i"])//3<20000
    assert len(group["p"])<65536

colors=list(dict.fromkeys(tuple(srgb(v) for v in col) for col in groups[0]["c"]))
grid=math.ceil(math.sqrt(len(colors)))
# Power-of-two texture with 16-pixel tiles and generous filtering padding.
grid=2**math.ceil(math.log2(max(1,grid)))
size=grid*16
lookup={col:i for i,col in enumerate(colors)}
rows=bytearray()
for y in range(size):
    rows.append(0)
    for x in range(size):
        index=min(len(colors)-1,(y//16)*grid+x//16)
        rows.extend(colors[index])


def chunk(kind,data):
    return struct.pack(">I",len(data))+kind+data+struct.pack(">I",zlib.crc32(kind+data))


png=b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",size,size,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(rows))+chunk(b"IEND",b"")
palette_file.write_bytes(png)

dest={"asset":{"version":"2.0","generator":"Reach the High tower atlas"},
      "scene":0,"scenes":[{"nodes":[0,1]}],"nodes":[],"meshes":[],
      "accessors":[],"bufferViews":[],"buffers":[],
      "materials":[{"name":"FarmTowerPalette","pbrMetallicRoughness":{"baseColorTexture":{"index":0},"metallicFactor":0,"roughnessFactor":.85}},
                   {"name":"FarmGlassTint","pbrMetallicRoughness":{"baseColorFactor":[*groups[1]["c"][0],.55],"metallicFactor":0,"roughnessFactor":.25},"alphaMode":"BLEND","doubleSided":True}],
      "images":[],"textures":[{"source":0,"sampler":0}],
      "samplers":[{"magFilter":9729,"minFilter":9729,"wrapS":33071,"wrapT":33071}]}
buf=bytearray()


def view(data,target=None):
    while len(buf)%4: buf.append(0)
    item={"buffer":0,"byteOffset":len(buf),"byteLength":len(data)}
    if target: item["target"]=target
    buf.extend(data)
    dest["bufferViews"].append(item)
    return len(dest["bufferViews"])-1


def write_acc(values,component,kind,target,bounds=False):
    fmt="H" if component==5123 else "f"
    count={"SCALAR":1,"VEC2":2,"VEC3":3}[kind]
    flat=[v for t in values for v in t]
    assert len(flat)==len(values)*count
    item={"bufferView":view(struct.pack("<"+fmt*len(flat),*flat),target),
          "componentType":component,"count":len(values),"type":kind}
    if bounds:
        item["min"]=[min(c) for c in zip(*values)]
        item["max"]=[max(c) for c in zip(*values)]
    dest["accessors"].append(item)
    return len(dest["accessors"])-1


for index,name in enumerate(("FarmTower","FarmGlass")):
    g=groups[index]
    attrs={"POSITION":write_acc(g["p"],5126,"VEC3",34962,True),
           "NORMAL":write_acc(g["n"],5126,"VEC3",34962)}
    if index==0:
        uv=[]
        for col in g["c"]:
            n=lookup[tuple(srgb(v) for v in col)]
            uv.append(((n%grid+.5)/grid,(n//grid+.5)/grid))
        attrs["TEXCOORD_0"]=write_acc(uv,5126,"VEC2",34962)
    dest["meshes"].append({"name":name,"primitives":[{"attributes":attrs,"indices":write_acc([(i,) for i in g["i"]],5123,"SCALAR",34963),"material":index}]})
    dest["nodes"].append({"name":name,"mesh":index})
    print(name,"triangles",len(g["i"])//3,"bounds",[(min(c),max(c)) for c in zip(*g["p"])])
dest["images"].append({"name":"FarmTowerPalette","mimeType":"image/png","bufferView":view(png)})
while len(buf)%4:buf.append(0)
dest["buffers"]=[{"byteLength":len(buf)}]
encoded=json.dumps(dest,separators=(",",":")).encode()
encoded+=b" "*((-len(encoded))%4)
total=12+8+len(encoded)+8+len(buf)
output.write_bytes(struct.pack("<4sII",b"glTF",2,total)+struct.pack("<I4s",len(encoded),b"JSON")+encoded+struct.pack("<I4s",len(buf),b"BIN\0")+buf)
print(f"Palette: {len(colors)} colors, {size}x{size}; GLB {total} bytes")
