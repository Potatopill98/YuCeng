extends Node3D

var actor
var angle = -.36
var zoom = 0.
var motion = 0
var lit = false
var stage_lights

func build(g):
	actor = g.make_figure(0)
	position = Vector3(-1.42,0,-1.05)
	actor.position = position
	actor.number.hide()
	actor.hide()
	actor.demo = 0
	stage_lights = Node3D.new()
	add_child(stage_lights)
	g.level.light(stage_lights,Vector3(-1.2,2.23,1.54),"fff2d9",3.08,4.5).shadow_enabled=true
	g.level.light(stage_lights,Vector3(1.08,1.98,-1.3),"b3e6ff",2.64,3.5)
	hide()

func toggle(g):
	visible = not visible
	g.level.props.desktop.visible = not visible
	actor.visible = visible
	if not visible: g.menu_camera()

func update(g,dt):
	angle += Input.get_axis("ui_left","ui_right")*dt*2.2
	actor.rotation.y = angle
	actor.beam_light.visible = lit
	actor.demo = motion
	var flight=fmod(actor.time,1.56) if motion==4 else 0.
	actor.position.y=maxf(0.,4.45*flight-7.9*flight*flight)
	actor.animate(dt,g.level,false,false,0.,1. if motion==3 else 0.,actor.position.y>.01)
	g.cam.position = position+Vector3(0,1.04+.4*zoom,3.03-1.69*zoom)
	g.cam.look_at(position+Vector3(-.34+.19*zoom,.91+.49*zoom,0))
	if motion==4:
		g.cam.position.z+=.65
		g.cam.look_at(position+Vector3(-.34+.19*zoom,1.19+.4*zoom,0))
	g.cam.fov = 41.

func handle(g,ev):
	if ev is InputEventMouseMotion:
		g.pointer = g.hud.to_sheet(ev.position)
		if ev.button_mask&MOUSE_BUTTON_MASK_LEFT: angle += ev.relative.x*.011
	if ev is InputEventMouseButton and ev.pressed:
		match ev.button_index:
			MOUSE_BUTTON_WHEEL_UP: zoom = minf(1.,zoom+.2)
			MOUSE_BUTTON_WHEEL_DOWN: zoom = maxf(0.,zoom-.2)
			MOUSE_BUTTON_LEFT:
				if g.hud.exit_preview(g.hud.to_sheet(ev.position)): toggle(g)
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_ESCAPE,KEY_V: toggle(g)
			KEY_SPACE: motion = (motion+1)%5
			KEY_F: lit = not lit
