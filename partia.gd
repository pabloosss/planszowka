extends RefCounted

# Kolejność naklejek jest wspólna dla wyboru za monety i panelu albumu.
const STICKERS := ["serce", "puchar", "gory"]
const NAMES := {"serce": "Bliscy", "puchar": "Sukces", "gory": "Przygoda"}
const PRICE := 3
const BONUS := 2

var board: Array
var players: Array[Dictionary] = []
var active := 0
var remaining := 0
var pending := false
var exchange := false
var finished := false
var last_field := 0
var last_roll := 0
var last_player := 0
var completed_set := false
var log_entries := PackedStringArray()
var turn_cards := 0
var _card: Dictionary

func _init(fields: Array, count: int) -> void:
	board = fields
	for i in count:
		var cards: Array[Dictionary] = [{"id": 0, "result": "Na start +1 moneta."}]
		players.append({"at": 0, "route": 0, "moneta": 1, "serce": 0, "puchar": 0,
			"gory": 0, "done": false, "journey": PackedStringArray(), "cards": cards})

# Trasa jest jednokierunkowa. Aktywacja pola tworzy kartę, a decyzje
# i wymiana monet dopisują wyniki do tej samej karty.
func _open_card(player: Dictionary) -> void:
	_card = {"id": last_field, "result": ""}
	player.cards.append(_card)
	turn_cards += 1

func _record(value: String) -> void:
	if not _card.result.is_empty():
		_card.result += " · "
	_card.result += value

func sets(player: Dictionary) -> int:
	return mini(player.serce, mini(player.puchar, player.gory))

func score(player: Dictionary) -> int:
	return player.serce + player.puchar + player.gory + BONUS * sets(player)

# Podgląd zysku nie zmienia albumu ani nie losuje nagrody.
func gain(player: Dictionary, effect: Dictionary) -> int:
	if effect.get("los", false):
		return 1
	var after := player.duplicate()
	for key in STICKERS:
		after[key] += int(effect.get(key, 0))
	return score(after) - score(player)

# Pamiątka z trasy, bez wpływu na wynik i rozstrzyganie remisów.
func souvenir(player: Dictionary) -> String:
	if player.serce > maxi(player.puchar, player.gory):
		return "Dusza towarzystwa"
	if player.puchar > maxi(player.serce, player.gory):
		return "Mistrz wyzwań"
	if player.gory > maxi(player.serce, player.puchar):
		return "Łowca przygód"
	return "Człowiek renesansu"

func winners() -> Array[int]:
	var result: Array[int] = []
	var best := -1
	var coins := -1
	for i in players.size():
		var points := score(players[i])
		var money := int(players[i].moneta)
		if points > best or (points == best and money > coins):
			best = points
			coins = money
			result.clear()
		if points == best and money == coins:
			result.append(i)
	return result

func roll(steps: int) -> void:
	if pending or finished or steps < 1 or steps > 6:
		return
	last_player = active
	last_roll = steps
	turn_cards = 0
	completed_set = false
	remaining = steps
	log_entries.clear()
	_advance()

func choose(index: int) -> void:
	if not pending or index < 0:
		return
	var field: Dictionary = board[last_field]
	if exchange:
		if index >= STICKERS.size():
			return
		exchange = false
		pending = false
		_collect(STICKERS[index], 1, "Wybrana naklejka • ")
	else:
		if index >= field.opcje.size():
			return
		pending = false
		var option: Dictionary = field.opcje[index]
		# Kierunek zostaje zapisany także przy rzucie kończącym się na rozdrożu.
		players[active].route = index
		players[active].journey.append(option.etykieta)
		_card.result = option.etykieta
		log_entries.append(option.etykieta)
		_apply(option.efekt)
	_advance()

func _advance() -> void:
	# Zamiana monet może przerwać ruch na rozdrożu lub przy wypłacie.
	if pending:
		return
	var player := players[active]
	while remaining > 0:
		last_field = int(board[player.at].dalej[player.route].pole)
		player.route = 0
		player.at = last_field
		remaining -= 1
		var field: Dictionary = board[last_field]
		if field.tryb == "postoj" and remaining > 0:
			continue
		_open_card(player)
		log_entries.append("· " + field.nazwa)
		if field.tryb == "meta":
			_record("Koniec podróży · %d pkt · %s" % [score(player), souvenir(player)])
			player.done = true
			remaining = 0
			break
		if field.tryb == "stop":
			_record("Wybierz drogę")
			pending = true
			return
		_apply(field.efekt)
		if pending:
			return
	for i in players.size():
		active = (active + 1) % players.size()
		if not players[active].done:
			return
	finished = true

func _collect(key: String, amount: int, prefix := "") -> void:
	var player := players[active]
	var before := sets(player)
	var old_score := score(player)
	player[key] += amount
	var count := sets(player) - before
	completed_set = completed_set or count > 0
	var result := "%s ×%d (+%d pkt)" % [NAMES[key], amount, score(player) - old_score]
	log_entries.append(result)
	_record(prefix + result)
	if count > 0:
		_record("W tym +%d pkt za %s" % [BONUS * count, "komplet" if count == 1 else "%d komplety" % count])

func _apply(effect: Dictionary) -> void:
	if effect.get("los", false):
		_collect(STICKERS.pick_random(), 1, "Wylosowano • ")
		return
	for key in STICKERS:
		if effect.has(key):
			_collect(key, int(effect[key]))
			return
	if effect.has("moneta"):
		var player := players[active]
		var amount := maxi(-player.moneta, int(effect.moneta))
		player.moneta += amount
		if amount == 0:
			log_entries.append("Brak monet, nic nie tracisz")
		else:
			log_entries.append("%+d %s" % [amount, "moneta" if absi(amount) == 1 else "monety"])
		_record(log_entries[-1])
		if player.moneta >= PRICE:
			player.moneta -= PRICE
			exchange = true
			pending = true
			log_entries.append("3 monety za naklejkę")
			_record("−%d monety na wymianę" % PRICE)
