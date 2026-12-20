extends SceneTree
## Offline CPU scanline raster. R = exact chair, G = coat, B = planted shoes.
## Only the upper body and the interval between thigh and hem are articulated.
const Chair:=preload("res://ghostlamp/chair.gd")
const F:=preload("res://ghostlamp/focus.gd")
const SX:=768
const SY:=672
var pixels:=PackedByteArray()

func fill(shape:PackedVector2Array,channel:int)->void:
	for j in SY:
		var crosses:=PackedFloat32Array()
		var y:=(j+.5)/SY
		for i in shape.size():
			var a:=shape[i-1]
			var b:=shape[i]
			if (a.y<=y and b.y>y) or (b.y<=y and a.y>y):
				crosses.append(lerpf(a.x,b.x,(y-a.y)/(b.y-a.y)))
		crosses.sort()
		for k in range(1,crosses.size(),2):
			var start:=maxi(0,ceili(crosses[k-1]*SX-.5))
			var end:=mini(SX,ceili(crosses[k]*SX-.5))
			for x in range(start,end):pixels[(j*SX+x)*3+channel]=255

func silhouette(xs:Array,channel:int)->void:
	var verts:=PackedVector2Array()
	for k in range(0,xs.size(),2):
		verts.append(Chair.project(F.SEAT+Vector3(xs[k],xs[k+1],.0)))
	fill(verts,channel)

func _initialize()->void:
	pixels.resize(SX*SY*3)
	for b in Chair.pieces():
		var verts:=PackedVector2Array()
		for x in [-.5,.5]:
			for y in [-.5,.5]:
				for z in [-.5,.5]:
					var p:Vector3=F.SEAT+b[0]+Basis.from_euler(b[4])*(Vector3(x,y,z)*b[1])
					verts.append(Chair.project(p))
		fill(Geometry2D.convex_hull(verts),0)
	# A lamplighter's oversize work coat, cap and a slightly turned head.
	silhouette([-.209,.435,-.215,.487,-.203,.511,-.196,.646,-.202,.728,-.216,.811,-.234,.853,-.227,.974,-.211,1.007,-.175,1.026,-.115,1.049,
		-.126,1.072,-.087,1.082,-.082,1.12,-.096,1.161,-.107,1.207,-.099,1.236,-.124,1.258,-.126,1.309,-.104,1.329,-.096,1.352,-.074,1.368,
		-.019,1.379,.025,1.374,.067,1.354,.091,1.329,.12,1.324,.171,1.309,.177,1.292,.119,1.281,.107,1.267,.106,1.228,.129,1.201,.112,1.194,
		.115,1.181,.104,1.173,.108,1.161,.096,1.138,.051,1.133,.054,1.105,.084,1.102,.101,1.079,.096,1.061,.177,1.044,.221,1.015,.246,.97,.261,.897,.258,.852,
		.237,.761,.214,.693,.201,.581,.219,.458,.159,.443,.136,.459,.076,.445,-.019,.452,-.136,.428],1)
	silhouette([-.191,1.002,-.226,.991,-.257,.916,-.263,.841,-.294,.735,-.296,.631,-.29,.574,-.291,.518,-.282,.456,-.258,.426,-.232,.426,-.227,.453,-.23,.497,-.207,.516,-.214,.562,-.229,.603,-.212,.691,-.168,.859],1)
	silhouette([.21,.987,.266,.916,.274,.843,.287,.784,.31,.698,.302,.646,.308,.565,.304,.528,.319,.488,.314,.45,.282,.412,.264,.423,.262,.47,.249,.486,.252,.527,.236,.548,.243,.622,.232,.704,.195,.828],1)
	silhouette([-.174,.57,-.218,.509,-.208,.377,-.221,.287,-.212,.19,-.237,.092,-.296,.042,-.298,.004,-.1,.003,-.082,.094,-.088,.178,-.064,.328,-.017,.468,.012,.518,-.015,.577],2)
	silhouette([.174,.56,.207,.509,.2,.449,.214,.34,.194,.291,.213,.221,.21,.12,.237,.071,.293,.048,.303,.006,.09,.004,.084,.066,.094,.151,.063,.244,.063,.34,.021,.409,-.039,.533,-.034,.572],2)
	var img:=Image.create_from_data(SX,SY,false,Image.FORMAT_RGB8,pixels)
	img.generate_mipmaps()
	var mask:=ImageTexture.create_from_image(img)
	var saved:=ResourceSaver.save(mask,"res://ghostlamp/cast.res",ResourceSaver.FLAG_COMPRESS)
	print("shadow matrix ",SX," x ",SY," save=",saved)
	quit(0 if saved==OK else 1)
