extends SceneTree
## Development-only 2x supersampled relief. A worn heel, one missing lug
## and a diamond-shaped nail are shared by the wearer and the other trail.
const W:=120
const H:=224
func stamp(x:float,y:float)->float:
	x+=.083*sin(y*4.83)
	var boot:=pow(absf(x*.995),3.5)+pow(absf((y-.302)/.302),2.48)<1.
	var heel:=pow(absf(x*1.174),4.)+pow(absf((y-.841)/.158),3.)<1.
	var arch:=absf(x+.19)<.397 and y>.508 and y<.796
	if not boot and not heel and not arch:return 0.
	var border:=pow(absf(x*1.149),3.5)+pow(absf((y-.302)/.275),2.48)>1.
	if heel:
		if x>.37 and y>.825 and y<.92:return .02
		if absf(x)<.635 and y>.73 and y<.947:
			if absf(x)+absf(y-.841)*5.65<.42:return 0.
			if absf(y-.877)<.018:return .12
		return .963
	if arch and not boot:
		return .84 if absf(x+.19)<.173 else .13
	if border:return .977
	if y<.101:return .82
	if absf(x)>.63 and (x<0. or y<.381):return .18
	return .98 if fposmod(y+.122*absf(x),.143)>.039 else .07
func _initialize()->void:
	var im:=Image.create(W,H,false,Image.FORMAT_L8)
	var gen:=RandomNumberGenerator.new()
	gen.seed=812
	for y in H:
		for x in W:
			var amount:=0.
			for sx in 2:
				for sy in 2:
					amount+=stamp(2.0*(x+.5*sx)/W-1.,(y+.5*sy)/H)*.25
			amount*=gen.randf_range(.801,1.)
			im.set_pixel(x,y,Color(amount,amount,amount))
	im.generate_mipmaps()
	var relief:=ImageTexture.create_from_image(im)
	var result:=ResourceSaver.save(relief,"res://wallrain/tread.res",ResourceSaver.FLAG_COMPRESS)
	print("TREAD ",result," ",relief.get_size())
	quit(result)
