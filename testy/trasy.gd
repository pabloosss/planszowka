extends SceneTree

const Game = preload("res://partia.gd")

func _check_reward(effect: Dictionary) -> void:
	assert(effect.size() == 1)
	var key: String = effect.keys()[0]
	if key == "moneta":
		assert(int(effect[key]) in [-1, 1, 2])
	elif key == "los":
		assert(effect[key] == true)
	else:
		assert(key in Game.STICKERS and int(effect[key]) in [1, 2, 3])

# Na każdym rozdrożu wybieramy kolejną cyfrę liczby zapisanej w bazie
# mieszanej (najpierw 3 możliwości, potem sześć razy po 2).
func _initialize():
	var nodes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://pola.json"))
	var coverage := {}
	var stories := {}
	var pictures := {}
	var rounds := 0
	var shortest := nodes.size()
	var longest := 0
	var paths := 1
	for i in nodes.size():
		var field: Dictionary = nodes[i]
		assert(field.nr == i + 1 and not field.opis.is_empty())
		assert(not field.historia.strip_edges().is_empty() and not stories.has(field.historia))
		stories[field.historia] = true
		var crop: Array = field.kadr
		assert(crop.size() == 5 and not pictures.has(crop))
		assert(crop[0] >= 1 and crop[0] <= 12 and crop[1] >= 0 and crop[2] >= 0 and crop[3] > 0 and crop[4] > 0)
		pictures[crop] = true
		for edge in field.dalej:
			assert(i < edge.pole and edge.pole < nodes.size())
		if field.tryb == "stop":
			assert(field.opcje.size() == field.dalej.size())
			for j in field.dalej.size():
				assert(field.opcje[j].etykieta == field.dalej[j]["wybór"])
				_check_reward(field.opcje[j].efekt)
			paths *= field.opcje.size()
		else:
			assert(field.dalej.size() == (0 if field.tryb == "meta" else 1))
			assert(field.opcje.is_empty())
			if field.tryb in ["mijanie", "postoj"]:
				_check_reward(field.efekt)
			else:
				assert(field.tryb in ["start", "meta"] and field.efekt.is_empty())
	assert(paths == 192)
	for steps in [1, 3, 6]:
		for mask in paths:
			var g := Game.new(nodes, 1)
			var m: int = mask
			var visits := 0
			var roads := PackedStringArray()
			var rolls := 0
			var choices := 0
			var paydays := 0
			while not g.finished:
				assert(visits <= nodes.size() * 3)
				assert(0 <= g.players[0].moneta and g.players[0].moneta < Game.PRICE)
				coverage[g.last_field] = true
				var field: Dictionary = nodes[g.last_field]
				if g.pending:
					if g.exchange:
						g.choose(mask % Game.STICKERS.size())
					else:
						assert(field.tryb == "stop")
						choices += 1
						roads.append(field.opcje[m % field.opcje.size()].etykieta)
						g.choose(m % field.opcje.size())
						m = floori(float(m) / field.opcje.size())
				else:
					if field.tryb == "mijanie":
						paydays += 1
					g.roll(steps)
					rolls += 1
				visits += 1
			coverage[g.last_field] = true
			assert(g.players[0].journey == roads)
			var previous := -1
			var stops := 0
			var passes := 0
			for card in g.players[0].cards:
				assert(card.id > previous and not card.result.is_empty())
				assert(card.result != "Wybierz drogę")
				previous = card.id
				match nodes[card.id].tryb:
					"mijanie": passes += 1
					"stop":
						assert(card.result.begins_with(roads[stops]))
						stops += 1
			assert(stops == 7 and passes == 7 and previous == nodes.size() - 1)
			assert(g.last_field == nodes.size() - 1 and m == 0 and choices == 7)
			if steps == 1:
				assert(paydays == 7 and g.players[0].cards.size() == rolls + 1)
				shortest = mini(shortest, rolls)
				longest = maxi(longest, rolls)
			rounds += 1
	assert(nodes.size() == coverage.size() and shortest == 120 and longest == 150)
	print("OK. Przejścia: ", rounds, ", pokrycie: ", coverage.size(), "/", nodes.size())
	quit()
