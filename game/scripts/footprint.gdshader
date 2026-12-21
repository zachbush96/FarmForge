shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Coordinates and rounded corners are measured in world metres, as in station_at.
uniform vec2 extent=vec2(1.0);
uniform float corner=.34;
uniform float progress=0.;
uniform float glow=0.;
uniform float approach=0.;
uniform float charge=0.;
uniform bool trade=false;
uniform bool timber=false;
uniform bool sell=false;
uniform vec3 cream:source_color=vec3(1.,.995,.884);
uniform vec3 mint:source_color=vec3(.19,.96,.90);
uniform vec3 dark:source_color=vec3(.07,.24,.245);
uniform vec3 shadow:source_color=vec3(.074,.205,.178);
uniform vec3 gold:source_color=vec3(1.,.796,.274);
uniform vec3 fill:source_color=vec3(.06,.8,.773);

void fragment(){
 vec2 p=(UV*2.-1.)*extent;
 vec2 q=abs(p)-extent+corner;
 float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-corner;
 float edge=max(fwidth(d)*.6,.003);
 float border=.075+glow*.053+approach*.026;
 float line=1.-smoothstep(border-edge,border+edge,-d);
 float keyline=1.-smoothstep(border+.045-edge,border+.045+edge,-d);
 float lit=mix(0.,.32,approach)+glow;
 vec3 base=trade?dark:shadow;
 float opacity=timber?.08:(trade?.55:.30);
 vec3 ink=mix(cream,mint,clamp(lit,0.,1.));
 float full=1.-smoothstep(progress-.009,progress+.009,1.-UV.y);
 if (sell && glow<.01) {
  float arc=abs(p.x)>extent.x-.24?p.y:p.x;
  float space=smoothstep(.2,.24,abs(fract(arc*1.55)-.5));
  float cut=1.-space*smoothstep(.18,.35,length(max(vec2(0.),extent-abs(p)))-.1);
  line*=cut; keyline*=cut;
 }
 if (trade && !timber) base=mix(base,fill,.16+.56*glow);
 base=mix(base,fill,full*.91);
 opacity=mix(opacity,.82,full);
 // The short gold line indicates intent. The larger aqua fill is paid value.
 if (p.y>extent.y-.28 && p.y<extent.y-.155 && abs(p.x)<extent.x*.77 && charge>0. && p.x<extent.x*.77*(charge*2.-1.)) {
  base=gold; opacity=1.;
 }
 ALBEDO=mix(mix(base,shadow,keyline),ink,line);
 ALPHA=(1.-smoothstep(-edge,edge,d))*mix(opacity,1.,keyline);
}
