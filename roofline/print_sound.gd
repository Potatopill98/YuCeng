extends SceneTree
## Small, deterministic close Foley and a distant pump bearing. Offline only.
const RATE:=22050
const LABELS:=["motor","sole","mesh","pin","wool","hall","roller","stop","cloth","reply","catch"]
const LENGTH:=[5.7,.263,.322,.44,.32,.398,.556,.537,1.423,1.961,.794]
func _initialize()->void:
	for i in LABELS.size():
		var item:=wave(i)
		if ResourceSaver.save(item,"res://roofline/audio/"+LABELS[i]+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1);return
		print(LABELS[i]," ",item.data.size())
	quit()

func wave(id:int)->AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=71791+id*289
	var time:float=LENGTH[id]
	var n:=roundi(RATE*time)
	var blend:=3704 if id==0 else 0
	var peak:=.001
	var curve:=PackedFloat32Array()
	curve.resize(n+blend)
	var low:=.0
	var grit:=.0
	var high:=.0
	var last:=.0
	for i in curve.size():
		var t:=float(i)/RATE
		var noise:=rng.randf_range(-1.,1.)
		low=lerpf(low,noise,.013)
		grit=lerpf(grit,noise,.262)
		high=noise-last
		last=noise
		var v:=.0
		match id:
			0:
				v=.131*sin(TAU*t*49.258)+.022*sin(TAU*t*98.52+.59*sin(.41*t))+.43*low+.007*grit
				v+=.071*sin(TAU*t*53.423)*(.612+.317*sin(1.412*t))
				v+=.011*sin(TAU*t*324.52+.62*sin(.19*t))
			1,2,3,5,7,10:
				var bass:float=[.0,83.,112.,338.,.0,62.,.0,182.,.0,.0,53.][id]
				for j in 2:
					var u:=t-.008-j*(.062 if id!=10 else .221)
					if u<.0:continue
					var ring:=sin(TAU*u*bass)+.21*sin(TAU*u*bass*1.936)
					v+=(.432-.216*j)*ring*exp(-u*(21.2 if id!=10 else 8.41))
					v+=.316*grit*exp(-u*39.)+.051*high*exp(-u*48.)
					if id in [3,7,2]:v+=.123*sin(TAU*u*bass*3.717)*exp(-u*23.)
					if id==5:v+=.421*low*exp(-u*9.6)+.161*grit*exp(-u*8.17)
					if id==10:v+=.309*grit*sin(u*54.)*exp(-u*5.32)
			4,6:
				var motion:=sin(t*PI/time)
				v=(.317*low+.213*grit+.014*high)*motion
				if id==6:
					v+=motion*(.071*sin(TAU*t*143.64+.513*sin(t*51.24))+.066*sin(TAU*t*314.))*exp(-fposmod(t,.163)*4.35)
			8,9:
				for j in (1 if id==8 else 6):
					var u:=t-.041-j*.079
					if u<.0:continue
					var f:=smoothstep(.0,.068,u)*(1.-smoothstep(.391,1.093,u))
					v+=f*(.461*low+.122*grit+.007*high)*(.522+.279*sin(17.8*u+j*.947))
					v+=.178*sin(TAU*u*(286.-j*12.))*exp(-u*39.)
					v+=.044*sin(TAU*u*121.)*f*exp(-u*4.)
		if id!=0:v*=smoothstep(.0,.004,t)*(1.-smoothstep(time-.046,time,t))
		curve[i]=v
		peak=maxf(peak,absf(v))
	var raw:=PackedByteArray()
	raw.resize(n*2)
	for i in n:
		var v:=curve[i]
		if i<blend:v=lerpf(curve[n+i],v,smoothstep(.0,float(blend),float(i)))
		raw.encode_s16(i*2,roundi(v*24192./peak))
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=RATE
	clip.data=raw
	if id==0:
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clip.loop_end=n
	return clip
