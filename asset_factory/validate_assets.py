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
  if any('uri' in v for v in g.get('images',[])+g['buffers']): errors.append('external_data')
  if a['version']==2:
   if len(g['materials'])!=a['material_count'] or a['material_count']>4: errors.append('material_count')
   if len(g['images'])!=a['texture_count'] or a['texture_count']!=1: errors.append('texture_count')
   if hashlib.sha256((ROOT/a['generator']).read_bytes()).hexdigest()!=a['source_hash']: errors.append('source_hash')
   for i,img in enumerate(g['images']):
    view=g['bufferViews'][img['bufferView']]
    start=binary_offset+view.get('byteOffset',0)
    image=data[start:start+view['byteLength']]
    meta=a['textures'][i]
    if hashlib.sha256(image).hexdigest()!=meta['sha256'] or image!=(ROOT/meta['source']).read_bytes(): errors.append('atlas_hash')
    if img['mimeType']!='image/png' or list(struct.unpack_from('>II',image,16))!=meta['size'] or max(meta['size'])>512: errors.append('atlas_format')
    if meta['rgba8_mip_bytes']!=sum(4*(128>>k)**2 for k in range(8)): errors.append('atlas_memory')
   if any('TEXCOORD_0' not in pr['attributes'] for m in g['meshes'] for pr in m['primitives']): errors.append('missing_uv')
   if 'baseColorTexture' not in g['materials'][0]['pbrMetallicRoughness']: errors.append('missing_color')
  elif g.get('images'): errors.append('unexpected_texture')
  names={x.get('name') for x in g.get('nodes',[])}
  if not set(a['sockets'])<=names: errors.append('missing_socket')
  if not (ROOT/a['preview_path']).exists(): errors.append('missing_preview')
  # Compute final glTF world bounds via imported scene in Godot separately.
  a['validation_status']='pass' if not errors else 'fail'
  p.with_suffix('.json').write_text(json.dumps(a,indent=2))
  results.append({'id':a['id'],'status':a['validation_status'],'errors':errors,'triangles':count})
 (ROOT/'ASSET_MANIFEST.json').write_text(json.dumps(manifest,indent=2))
 report={'asset_count':len(results),'passed':sum(x['status']=='pass' for x in results),'checks':['GLB header/version/length','unique identifiers','SHA256','finite node transforms','exported triangle counts','category triangle budgets','material counts','embedded atlas matches source, UV and budget for v2, no textures for v1','socket presence','preview existence'],'limits':['Visual review is recorded separately. Godot import validates runtime compatibility.'], 'results':results}
 (ROOT/'asset_factory/reports/validation.json').write_text(json.dumps(report,indent=2)); print(json.dumps(report,indent=2)); assert report['passed']==len(results)
if __name__=='__main__': validate()
