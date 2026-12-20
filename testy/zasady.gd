extends SceneTree
const Game=preload("res://partia.gd")

func edge(to):
	return {"pole":to}
func effect(d):
	return {"etykieta":"test","efekt":d}
func field(trigger, change, next, options=[]):
	return {"nazwa":"spec","tryb":trigger,"efekt":change,"dalej":next,"opcje":options}

func _initialize():
	var demo=[
		field("start",{},[edge(1)]),
		field("postoj",{"kasa":777},[edge(2)]),
		field("mijanie",{"oslona":true},[edge(3)]),
		field("stop",{},[edge(4),edge(5)],[effect({"pensja":10}),effect({"pensja":2, "kasa":-9})]),
		field("mijanie",{"kasa":-11},[edge(6)]),
		field("mijanie",{"los":[-9,-3]},[edge(6)]),
		field("mijanie",{"wyplata":true},[edge(7)]),
		field("postoj",{},[edge(8)],[effect({"kasa":-5,"gwiazdki":2}),effect({"kasa":2})]),
		field("postoj",{"kasa":-99},[edge(9)]),
		field("meta",{},[])]
	var s=Game.new(demo,1)
	var p=s.players[0]
	s.roll(-1)
	assert(s.last_field==0)
	s.roll(3)
	assert(s.pending and p.at==3 and p.cash==20 and p.shield and s.remaining==0)
	s.choose(-1)
	s.roll(2)
	assert(s.pending and p.at==3)
	s.choose(1)
	assert(not s.pending and p.at==3 and p.route==1 and p.cash==11 and p.shield)
	s.roll(3)
	assert(s.pending and p.at==7 and p.route==0 and p.cash==13 and not p.shield)
	s.choose(0)
	assert(not s.pending and p.cash==8 and p.stars==2 and s.score(p)==18)
	s.roll(1)
	assert(p.cash==-91)
	s.roll(6)
	assert(s.finished and p.at==9 and s.remaining==0)
	s.roll(1)
	assert(p.at==9)
	s=Game.new(demo,2)
	s.roll(5)
	s.choose(0)
	assert(s.players[0].cash==30 and s.active==1 and s.players[0].at==6)
	s.roll(4)
	s.choose(1)
	assert(s.active==0 and s.players[1].at==5)
	s.roll(6)
	assert(s.players[0].done and not s.finished and s.active==1)
	s.roll(1)
	assert(s.active==1)
	s.roll(6)
	assert(s.finished and s.players[1].done)
	print("Branch, overrun, shield, salary, skip, score, turns PASS")
	quit()
