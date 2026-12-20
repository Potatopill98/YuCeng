extends RefCounted
## Original Vorbis streams are part of the existing *.bin export filter.
static func clip(path:String, repeat:bool) -> AudioStreamOggVorbis:
	var sound:=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://"+path+".bin"))
	if sound:sound.loop=repeat
	return sound
