extends SceneTree
## Offline narrow-band pressure and spatial impulse bank. All carriers and
## filters are local; no audio inputs, filesystem lookups or external clips.
const HZ:=22050
const NAMES:=["rocker","stop","detent","brine","drain","relief","suction","bolt","screen","open","motor","breath"]
const DURATION:=[.198,.351,.352,.368,.514,.826,1.683,.536,.672,.412,3.17,4.284]
func _initialize()->void:
	var bytes:=0
	for i in NAMES.size():
		var out:=make(i)
		bytes+=out.data.size()
		if ResourceSaver.save(out,"res://watermark/audio/"+NAMES[i]+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(2);return
	print("WM_AUDIO count=",NAMES.size()," pcm=",bytes)
	quit()
func make(id:int)->AudioStreamWAV:
	var n:=roundi(HZ*float(DURATION[id]))
	var overlap:=3929 if id>=10 else 0
	var seq:=PackedFloat32Array()
	seq.resize(n+overlap)
	var r:=RandomNumberGenerator.new()
	r.seed=525612+187*id
	var slow:=0.
	var mid:=0.
	var prev:=0.
	var peak:=.001
	for i in seq.size():
		var t:=float(i)/HZ
		var z:=r.randf_range(-1.,1.)
		var hi:=z-prev
		prev=z
		slow=lerpf(slow,z,.022)
		mid=lerpf(mid,z,.161)
		var s:=0.
		match id:
			11:
				s=.213*slow+.037*mid+.037*sin(TAU*48.11*t)*(.934+.063*sin(2.8*t))
				s+=.014*sin(TAU*96.26*t+.282*sin(13.5*t))+.011*sin(TAU*152.*t)
			10:
				var beating:=.659+.196*sin(58.58*t)+.066*sin(117.16*t)
				s=(.444*slow+.068*mid+.039*sin(TAU*123.5*t)+.147*sin(TAU*61.775*t))*beating
				s+=.032*sin(TAU*246.91*t+.262*sin(133.42*t))
			3,4:
				var f:=372. if id==3 else 246.
				s=.449*sin(TAU*(f*t+766.*t*t))*exp(-t*24.)
				s+=.151*sin(TAU*(f*.473*t-196.*t*t))*exp(-t*11.)
				s+=.302*mid*exp(-t*38.)+.251*slow*exp(-t*14.)
			6:
				var a:=sin(PI*i/n)
				s=(.329*slow+.161*mid+.047*hiss(t))*a*(.715+.151*sin(t*41.4))
				s+=.075*sin(TAU*(65.*t-9.*t*t+.054*sin(78.*t)))*a*a
			5,8:
				var a:=sin(PI*i/n)
				s=(.188*mid+.356*slow+.016*hi)*a
				s+=.057*sin(TAU*((161. if id==8 else 344.)*t-84.*t*t+.17*sin(48.*t)))*a
				s+=.028*sin(TAU*87.3*t)*a
			_:
				var f:float=[157.,119.,604.,.0,.0,.0,.0,82.,.0,269.][id]
				var rate:=32.3 if id==0 else 19.46
				for hit in 3:
					var a:=t-float([.0,.031,.083][hit])
					if a<0.:continue
					var impulse:=exp(-a*rate)/(1.+hit*.627)
					s+=impulse*(.184*sin(TAU*a*f)+.105*sin(TAU*a*f*1.673)+.5*mid+.541*slow+.043*hi)
		if id<10:
			if i>863:s+=.188*seq[i-863]
			if i>1748:s+=.111*seq[i-1748]
			s*=smoothstep(0.,.002,t)*(1.-smoothstep(float(n)/HZ-.033,float(n)/HZ,t))
		seq[i]=s
		peak=maxf(peak,absf(s))
	var b:=PackedByteArray()
	b.resize(2*n)
	for i in n:
		var v:=seq[i]
		if i<overlap:v=lerpf(seq[n+i],v,smoothstep(.0,float(overlap),float(i)))
		b.encode_s16(2*i,roundi(22891.*v/peak))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.data=b
	stream.mix_rate=HZ
	if overlap>0:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_end=n
	return stream
func hiss(t:float)->float:
	return sin(TAU*(447.*t+154.*t*t)+sin(21.*t)*4.6)
