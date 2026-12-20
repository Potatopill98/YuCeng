shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform float pilot = 0.;
uniform float loss = 0.;
uniform float plush = 0.;
varying vec3 p;
varying vec3 n;
varying vec4 dye;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 dye=INSTANCE_CUSTOM;
}
void fragment(){
 vec3 a=abs(n);
 vec2 st=a.y>.65?p.xz:(a.x>.68?p.zy:p.xy);
 vec3 pat=texture(grime,st*vec2(.8,.31)).rgb;
 float dirt=smoothstep(.42,.78,.64*pat.r+.36*pat.g);
 vec3 ink=dye.rgb;
 float active=step(.001,dye.a);
 float red=step(ink.g*1.63,ink.r);
 ink=mix(ink,mix(vec3(.89,.38,.14),vec3(.35,.83,.71),active),plush*red*.82);
 ALBEDO=mix(ink,ink*vec3(.49,.32,.22),dirt*(1.-active))*(.69+.48*pat.b);
 ROUGHNESS=.27+pat.r*.47;
 METALLIC=.27*(1.-active);
 // Keep the paired route markings steady during a power drop.
 float guide=step(p.y,.09)*step(.54,dye.a);
 float feed=mix(1.-loss*(.93-.78*red),1.,guide);
 EMISSION=ink*max(0.,dye.a)*feed*(.74+.4*pat.b);
 if(dye.a<-.5) {
  float rib=.72+.28*abs(sin(p.y*138.));
  vec3 lens=mix(vec3(1.,.022,.004),vec3(1.,.55,.18),plush);
  ALBEDO=lens*.24;
  EMISSION=lens*(.035+pilot*4.8)*rib;
 }
}
