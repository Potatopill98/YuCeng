shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture,filter_linear,repeat_disable;
uniform bool cotton=false;
uniform float danger=0.;
uniform float fade=0.;
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 v=uv-.5;
 float grain=fract(52.982*fract(dot(FRAGCOORD.xy+mod(TIME*1600.,256.),vec2(.06711,.005837))));
 float edge=dot(v,v);
 vec3 c=texture(screen,uv).rgb;
 if(cotton){
  c*=1.-smoothstep(.12,.62,edge)*.28;
  c+=vec3(.115,.074,.029)*danger*smoothstep(.02,.46,edge);
  COLOR=vec4(mix(c,vec3(.97,.86,.71),fade*.74),1.);
 }else{
 c*=1.-smoothstep(.06,.59,edge)*.69;
 c+=vec3(.19,-.12,-.11)*danger*smoothstep(.01,.5,edge);
 c+=(grain-.5)*(.023+danger*.04);
 COLOR=vec4(max(c*max(1.-fade,0.),vec3(0.)),1.);
 }
}
