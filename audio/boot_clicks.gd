extends Node3D
## Shared synthesized boot impacts for uniforms without a chapter footstep bank.
func _clicks(events: Array, secs: float, tail: float, frequency: float) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	var n := int(secs*wave.mix_rate)
	var data := PackedByteArray()
	data.resize(n*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 16010 + int(frequency)
	for i in n:
		var t := float(i)/float(wave.mix_rate)
		var v := 0.0
		for hit in events:
			var d: float = t-float(hit)
			if d>=0.0 and d<tail:
				var envelope := pow(1.0-d/tail,3)
				v += envelope*(sin(TAU*frequency*d)*.52+rng.randf_range(-.39,.39))
		data.encode_s16(i*2,roundi(clampf(v,-1,1)*18500.0))
	wave.data = data
	return wave
