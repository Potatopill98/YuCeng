extends "res://tests/office.gd"

func run(root):
	g=root
	r=g.game
	started=Time.get_ticks_msec()
	r.room_port=29583
	r.is_local=true
	g.lan=true
	var host="--host" in g.args
	var total=4 if "--four" in g.args else 2
	if host: g.chapter=4
	else:
		g.joining=true
		g.address="127.0.0.1"
	g.begin(1 if host else 2)
	while not r.ready_to_play or r.peers.size()!=total or not r.courtyard: await frame()
	check(g.in_yard and r.active(),"both peers entered courtyard")
	var mate=0
	for id in r.peers:
		if r.peers[id].slot==1: mate=id
	await last_two_floors(host,total,mate,false)
	g.stop_audio()
	r.shutdown()
	print("LATE LAN TESTS FAILED ",errors)
	get_tree().quit(errors)
