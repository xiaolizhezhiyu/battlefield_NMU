"""Regenerate the ground distance field and planting positions from Sculta footprints."""
import ast, json, random, math
from pathlib import Path
import cv2
import numpy as np
from shapely import Polygon, Point, union_all, prepare

root = Path(__file__).resolve().parents[1]
out = root/'Godot'/'landscape'
groups = {k:[] for k in ['water','sport','campus_ground','building','paving']}
for line in (root/'Model/nmu-jiangning-v2.sculta').read_text('utf-8-sig').splitlines():
    name, _, code = line.partition(' = ')
    key = 'building' if name.endswith(('_glazing','_roof')) else next((k for k in groups if name.startswith(k)),None)
    if not key: continue
    obj = ast.parse(code.split(' | ')[0], mode='eval').body
    poly = Polygon(ast.literal_eval(obj.args[0]),ast.literal_eval(obj.keywords[0].value) if obj.keywords else []).buffer(0)
    groups[key].append(poly)
g = {k:union_all(v) for k,v in groups.items()}
road = g['paving']
free = g['campus_ground'].buffer(-4).difference(union_all([g['building'].buffer(2),g['water'].buffer(1),road,g['sport'],Point(19,24).buffer(5)]))
rng = random.Random(37)
items, taken = [], {}
def plant(x,y,kind,h):
    radius = (0.32 if kind==3 else 0.21)*h
    i,j = int(x//8),int(y//8)
    for u in range(i-1,i+2):
        for v in range(j-1,j+2):
            for a,b,r in taken.get((u,v),[]):
                if (x-a)**2+(y-b)**2 < (r+radius)**2: return
    taken.setdefault((i,j),[]).append((x,y,radius))
    items.append([kind,round(x,2),round(-y,2),round(h,2),round(rng.uniform(0,6.28),3)])
trees,bush = free.buffer(-2.2),free.buffer(-0.65)
prepare(trees)
prepare(bush)
for bounds,spacing in [(road.buffer(2.7).boundary,10),(g['water'].buffer(5).boundary,12)]:
    for edge in getattr(bounds,'geoms',[bounds]):
        kind=rng.choice([0,1,2,4])
        for n in range(4,int(edge.length),spacing):
            p=edge.interpolate(n+rng.uniform(-1,1))
            if trees.contains(p) and rng.random()<0.8: plant(p.x,p.y,kind,rng.uniform(6,10))
for _ in range(430):
    x,y = rng.uniform(-550,610),rng.uniform(-615,630)
    kind = rng.choice([0,0,1,1,2,4])
    for j in range(13):
        p = Point(rng.gauss(x,11),rng.gauss(y,11))
        if trees.contains(p): plant(p.x,p.y,kind,rng.uniform(4.8,12))
for kind,x,z,h,angle in items[::3]:
    for _ in range(5):
        p = Point(rng.gauss(x,3.2),rng.gauss(-z,3.2))
        if bush.contains(p): plant(p.x,p.y,3,rng.uniform(0.65,2.0))
print('trees, total',sum(i[0]!=3 for i in items),len(items))
(out/'planting.json').write_text(json.dumps(items,separators=(',',':')),encoding='utf8')
# Scalar spatial data, 4 samples per metre, with negative Y mapped to positive Z.
def raster(shape):
    buf = np.zeros((5120,5120), np.uint8)
    for part in getattr(shape,'geoms',[shape]):
        rings=[np.rint((np.array(r.coords)*[1,-1]+640)*4-0.5).astype('int32') for r in [part.exterior,*part.interiors]]
        cv2.fillPoly(buf,rings,255)
    return buf
dist = cv2.distanceTransform(raster(road),cv2.DIST_L2,5)
# R = road edge distance, G = grass allowed, B = unused.
(out/'zones.png').write_bytes(cv2.imencode('.png',cv2.merge([np.zeros_like(dist,dtype='uint8'),raster(free.buffer(-0.22)),np.minimum(dist*32,255).astype('uint8')]))[1].tobytes())
