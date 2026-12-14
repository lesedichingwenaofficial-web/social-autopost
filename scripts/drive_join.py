#!/usr/bin/env python3
"""Rejoin a PGW Reels Drive handoff: match downloaded parts (any filenames in <dir>) to the manifest by sha256,
join them in order, verify the whole-video sha256, write <out.mp4>, delete the used parts.
Usage: python3 -I scripts/drive_join.py <manifest.json> <out.mp4> <dir with downloaded parts>"""
import json,sys,hashlib,os
m=json.load(open(sys.argv[1])); out=sys.argv[2]; d=sys.argv[3]
by={}
for f in os.listdir(d):
    p=os.path.join(d,f)
    if os.path.isfile(p) and os.path.getsize(p)>100000:
        by[hashlib.sha256(open(p,"rb").read()).hexdigest()]=p
data=b""; used=[]
for part in sorted(m["parts"],key=lambda x:x["order"]):
    p=by.get(part["sha256"])
    if not p: print("MISSING part",part["order"],part["drive_file_id"]); sys.exit(1)
    data+=open(p,"rb").read(); used.append(p)
assert hashlib.sha256(data).hexdigest()==m["video"]["sha256"],"video sha mismatch"
open(out,"wb").write(data); print("video sha256 OK",len(data),"parts",len(used))
for p in used: os.remove(p)
