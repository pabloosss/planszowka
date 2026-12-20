extends SceneTree

const Game = preload("res://partia.gd")

func field(mode: String, effect: Dictionary, next: Array, options := []) -> Dictionary:
	var edges := []
	for i in next:
		edges.append({"pole": i})
	return {"nazwa": "Test", "tryb": mode, "efekt": effect, "dalej": edges, "opcje": options}

func _initialize():
	var demo := [
		field("start", {}, [1]),
		field("postoj", {"gory": 1}, [2]),
		field("mijanie", {"moneta": 1}, [3]),
		field("stop", {}, [4, 5], [
			{"etykieta": "A", "efekt": {"serce": 1}},
			{"etykieta": "B", "efekt": {"moneta": 2}}]),
		field("postoj", {"moneta": -1}, [6]),
		field("postoj", {"moneta": -1}, [6]),
		field("mijanie", {"moneta": 1}, [7]),
		field("postoj", {"serce": 1}, [8]),
		field("postoj", {"gory": 1}, [9]),
		field("postoj", {"los": true}, [10]),
		field("meta", {}, [])]
	# Wybór na końcu ruchu, reszta z czterech monet i podgląd kompletu.
	var g := Game.new(demo, 1)
	var p: Dictionary = g.players[0]
	g.roll(-1)
	g.roll(7)
	assert(g.last_roll == 0 and p.moneta == 1 and g.score(p) == 0)
	g.roll(3)
	assert(g.pending and not g.exchange and p.moneta == 2 and p.gory == 0)
	g.choose(-1)
	g.choose(2)
	g.roll(1)
	assert(g.pending and p.at == 3 and g.remaining == 0 and g.last_roll == 3)
	g.choose(1)
	assert(g.exchange and g.pending and p.route == 1 and p.moneta == 1)
	g.choose(3)
	assert(g.exchange and g.score(p) == 0)
	g.choose(1)
	assert(not g.pending and p.puchar == 1 and p.route == 1)
	g.roll(3)
	assert(p.at == 7 and p.moneta == 2 and p.serce == 1)
	assert(g.gain(p, {"gory": 1}) == 3 and p.gory == 0)
	g.roll(1)
	assert(g.completed_set and g.sets(p) == 1 and g.score(p) == 5)
	g.roll(1)
	assert(not g.completed_set and g.score(p) == 6)
	g.roll(6)
	assert(g.finished and p.at == 10 and g.remaining == 0)

	# Dwie przerwy w jednym ruchu i kolejność tur po dotarciu do mety.
	g = Game.new(demo, 2)
	g.roll(6)
	assert(g.pending and g.remaining == 3)
	g.choose(0)
	assert(g.pending and g.exchange and g.remaining == 1 and g.active == 0)
	g.choose(2)
	assert(g.active == 1 and g.last_player == 0 and g.players[0].at == 7)
	assert(g.players[0].moneta == 0 and g.players[0].serce == 2 and g.players[0].gory == 1)
	g.roll(4)
	g.choose(1)
	assert(g.exchange and g.remaining == 1)
	g.choose(0)
	assert(g.active == 0 and g.players[1].at == 5 and g.players[1].moneta == 0)
	g.roll(6)
	assert(g.players[0].done and not g.finished and g.active == 1)
	g.roll(2)
	assert(g.active == 1 and g.players[1].at == 7)
	g.roll(6)
	assert(g.finished and g.players[1].done)
	assert(g.players[0].journey == PackedStringArray(["A"]))
	assert(g.players[1].journey == PackedStringArray(["B"]))
	assert(g.souvenir({"serce": 3, "puchar": 0, "gory": 2}) == "Dusza towarzystwa")
	assert(g.souvenir({"serce": 2, "puchar": 3, "gory": 1}) == "Mistrz wyzwań")
	assert(g.souvenir({"serce": 2, "puchar": 2, "gory": 4}) == "Łowca przygód")
	assert(g.souvenir({"serce": 3, "puchar": 3, "gory": 1}) == "Człowiek renesansu")

	# Brak długu, nagroda wielokrotna, dogrywka monetami i pełny remis.
	g = Game.new(demo, 4)
	p = g.players[0]
	p.moneta = 0
	p.at = 3
	g.roll(1)
	assert(p.moneta == 0)
	p.puchar = 3
	p.serce = 2
	assert(g.gain(p, {"gory": 3}) == 7)
	p.gory = 3
	assert(g.score(p) == 12 and g.winners() == [0])
	g.players[1].serce = 12
	assert(g.winners() == [1])
	g.players[2].puchar = 12
	assert(g.winners() == [1, 2])
	print("OK. Komplet, wymiana, wynik i tury.")
	quit()
