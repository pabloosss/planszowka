extends RefCounted

# Symulator trasy. Kwoty w tysiącach złotych, pozycje to indeksy w pola.json.
const START := 20
const STAR := 5

var board: Array
var players: Array[Dictionary] = []
var active := 0
var remaining := 0
var pending := false
var finished := false
var last_field := 0
var log_entries := PackedStringArray()

func _init(fields: Array, count: int) -> void:
	board = fields
	for i in count:
		players.append({"at": 0, "route": 0, "cash": START, "salary": 0, "stars": 0,
			"shield": false, "done": false})

func score(player: Dictionary) -> int:
	return player.cash + STAR * player.stars

func roll(steps: int) -> void:
	if pending or finished or steps < 1 or steps > 6:
		return
	remaining = steps
	log_entries = PackedStringArray(["Gracz %d wyrzuca %d." % [active + 1, steps]])
	_advance()

func choose(index: int) -> void:
	if not pending:
		return
	var field: Dictionary = board[last_field]
	if index < 0 or index >= field.opcje.size():
		return
	pending = false
	var option: Dictionary = field.opcje[index]
	log_entries.append(option.etykieta)
	_apply(option.efekt, false)
	if field.tryb == "stop":
		# Przy dokładnym trafieniu ta decyzja obowiązuje po następnym rzucie.
		players[active].route = index
	_advance()

func _advance() -> void:
	var player := players[active]
	while remaining > 0:
		last_field = int(board[player.at].dalej[player.route].pole)
		player.route = 0
		player.at = last_field
		remaining -= 1
		var field: Dictionary = board[last_field]
		if field.tryb == "postoj" and remaining > 0:
			continue
		log_entries.append("· " + field.nazwa)
		if field.tryb == "meta":
			player.done = true
			remaining = 0
			break
		if not field.opcje.is_empty():
			pending = true
			return
		_apply(field.efekt, true)
	for i in players.size():
		active = (active + 1) % players.size()
		if not players[active].done:
			return
	finished = true

func _covered(amount: int, auto_shield: bool) -> int:
	if amount < 0 and auto_shield and players[active].shield:
		players[active].shield = false
		log_entries.append("osłona pokrywa stratę")
		return 0
	return amount

func _apply(effect: Dictionary, auto_shield: bool) -> void:
	var player := players[active]
	var amount := _covered(int(effect.get("kasa", 0)), auto_shield)
	if effect.has("los"):
		var dice := randi_range(1, 6)
		log_entries.append("(los %d)" % dice)
		amount += _covered(int(effect.los[0 if dice <= 3 else 1]), auto_shield)
	if effect.get("wyplata", false):
		amount += player.salary
	if amount != 0:
		player.cash += amount
		log_entries.append("%+d tys." % amount)
	if effect.has("pensja"):
		player.salary += int(effect.pensja)
		log_entries.append("pensja %+d tys." % int(effect.pensja))
	if effect.has("gwiazdki"):
		player.stars += int(effect.gwiazdki)
		log_entries.append("gwiazdki %+d" % int(effect.gwiazdki))
	if effect.get("oslona", false):
		log_entries.append("osłona aktywna" if player.shield else "nowa osłona")
		player.shield = true
