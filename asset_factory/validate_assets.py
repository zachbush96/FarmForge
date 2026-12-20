import json,struct,hashlib,math
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
def validate():
 manifest=json.loads((ROOT/'ASSET_MANIFEST.json').read_text()); results=[]; ids=set()
 for a in manifest['assets']:
  errors=[]; p=ROOT/a['path']; data=p.read_bytes(); magic,version,size=struct.unpack_from('<III',data); n,kind=struct.unpack_from('<II',data,12); g=json.loads(data[20:20+n]); binary_offset=20+n+8
  if magic!=0x46546c67 or version!=2 or size!=len(data): errors.append('invalid_glb_header')
  if a['id'] in ids: errors.append('duplicate_id')
  ids.add(a['id'])
  if hashlib.sha256(data).hexdigest()!=a['sha256']: errors.append('hash_mismatch')
  for node in g.get('nodes',[]):
   for k in ['translation','rotation','scale','matrix']:
    if any(not math.isfinite(v) for v in node.get(k,[])): errors.append('invalid_transform')
  count=sum(g['accessors'][pr['indices']]['count']//3 for m in g['meshes'] for pr in m['primitives'])
  if count!=a['triangle_count']: errors.append('triangle_metadata_mismatch')
  budget={'crops':500,'resources':300,'environment':1000,'buildings':8000,'equipment':6000}[a['category']]
  if count>budget: errors.append('triangle_budget')
  if len(g.get('materials',[]))>8: errors.append('material_budget')
  if g.get('images'): errors.append('unexpected_texture')
  names={x.get('name') for x in g.get('nodes',[])}
  if not set(a['sockets'])<=names: errors.append('missing_socket')
  if not (ROOT/a['preview_path']).exists(): errors.append('missing_preview')
  # Compute final glTF world bounds via imported scene in Godot separately.
  a['validation_status']='pass' if not errors else 'fail'
  p.with_suffix('.json').write_text(json.dumps(a,indent=2))
  results.append({'id':a['id'],'status':a['validation_status'],'errors':errors,'triangles':count})
 (ROOT/'ASSET_MANIFEST.json').write_text(json.dumps(manifest,indent=2))
 report={'asset_count':len(results),'passed':sum(x['status']=='pass' for x in results),'checks':['GLB header/version/length','unique identifiers','SHA256','finite node transforms','exported triangle counts','category triangle budgets','material counts','no textures','socket presence','preview existence'],'limits':['Visual review is recorded separately. Godot import validates runtime compatibility.'], 'results':results}
 (ROOT/'asset_factory/reports/validation.json').write_text(json.dumps(report,indent=2)); print(json.dumps(report,indent=2)); assert report['passed']==len(results)
if __name__=='__main__': validate()
