extends ColorRect

const Game = preload("res://partia.gd")
const MAX_ZOOM := 6.0
const STEP := 1.2
const LIGHT := Color("fff7dc")
const ACCENT := Color("ffcd60")
const MUTED := Color("b5d4de")
const MINT := Color("78e6bd")
const COLORS := [Color("2477df"), Color("d63a31"), Color("008563"), Color("9946b8")]
const TRIGGERS := {
	"start": "Na początku gry",
	"stop": "Wybierz drogę, zachowasz resztę ruchu",
	"meta": "Koniec drogi",
	"mijanie": "Przy wejściu, także w trakcie ruchu",
	"postoj": "Tylko gdy skończysz tu ruch",
}

@onready var frame: Control = $Kadr
@onready var map: TextureRect = $Kadr/Mapa
@onready var panel: ColorRect = $Panel
@onready var scroll: ScrollContainer = $Panel/Przewijanie
@onready var info: VBoxContainer = $Panel/Przewijanie/Opis
var overlay := Control.new()
var fields: Array
var game: Game
var selected := 0
var count := 1
var fitted_size: Vector2
var zoom := 1.0
var touches := {}
var press := Vector2.ZERO
var tapping := false

func _ready() -> void:
	fields = JSON.parse_string(FileAccess.get_file_as_string("res://pola.json"))
	frame.add_child(overlay)
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_markers)
	frame.gui_input.connect(_map_input)
	resized.connect(_layout)
	_layout()
	_refresh()

func _layout() -> void:
	if size.x >= 760 and size.x >= size.y:
		panel.size = Vector2(clampf(size.x * 0.30, 308, 446), size.y)
		frame.size = Vector2(size.x - panel.size.x, size.y)
		panel.position = Vector2(frame.size.x, 0)
	else:
		frame.size = Vector2(size.x, minf(size.y * 0.55, size.x * 0.76))
		panel.position = Vector2(0, frame.size.y)
		panel.size = Vector2(size.x, size.y - frame.size.y)
	fit_map()

func fit_map() -> void:
	touches.clear()
	tapping = false
	zoom = 1.0
	var native := map.texture.get_size()
	fitted_size = native * minf(frame.size.x / native.x, frame.size.y / native.y)
	map.size = fitted_size
	map.position = (frame.size - map.size) * 0.5
	overlay.queue_redraw()

func move_map(from: Vector2, to: Vector2, factor := 1.0) -> void:
	var next := clampf(zoom * factor, 1.0, MAX_ZOOM)
	var ratio := next / zoom
	zoom = next
	map.size = fitted_size * zoom
	var space := frame.size - map.size
	var center := space.max(Vector2.ZERO) * 0.5
	var target := to - (from - map.position) * ratio
	map.position = target.clamp(space.min(Vector2.ZERO) + center, center)
	overlay.queue_redraw()

func _map_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and event.double_click:
				fit_map()
			elif event.pressed:
				press = event.position
				tapping = true
			else:
				_release(event.position)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / STEP
			move_map(event.position, event.position, step)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag(event.position, event.relative)
	elif event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			if not event.canceled and touches.has(event.index):
				_release(event.position)
			touches.erase(event.index)
		elif event.double_tap:
			fit_map()
		elif touches.size() < 2:
			press = event.position
			tapping = touches.is_empty()
			touches[event.index] = event.position
	elif event is InputEventScreenDrag and touches.has(event.index):
		var prev: Vector2 = touches[event.index]
		touches[event.index] = event.position
		if touches.size() == 1:
			_drag(event.position, event.position - prev)
		else:
			var ids := touches.keys()
			var other: Vector2 = touches[ids[1] if ids[0] == event.index else ids[0]]
			var scale_by: float = event.position.distance_to(other) / maxf(prev.distance_to(other), 1.0)
			move_map((prev + other) / 2, (event.position + other) / 2, scale_by)

func _drag(pos: Vector2, delta: Vector2) -> void:
	if tapping and pos.distance_to(press) < 6.0:
		return
	tapping = false
	move_map(Vector2.ZERO, delta)

func _release(pos: Vector2) -> void:
	if tapping and pos.distance_to(press) < 6.0:
		var nearest := maxf(13, 35 * map.size.x / map.texture.get_width())
		var hit := -1
		for i in fields.size():
			var distance := _point(i).distance_to(pos)
			if distance < nearest:
				hit = i
				nearest = distance
		if hit >= 0:
			_select(hit)
	tapping = false

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode in [KEY_HOME, KEY_R]:
		fit_map()

func _point(id: int) -> Vector2:
	return map.position + Vector2(fields[id].x, fields[id].y) * map.size / map.texture.get_size()

func _draw_markers() -> void:
	var radius := maxf(14, 33 * map.size.x / map.texture.get_width())
	overlay.draw_arc(_point(selected), radius, 0, TAU, 48, Color("173243"), 6, true)
	overlay.draw_arc(_point(selected), radius, 0, TAU, 48, ACCENT, 3, true)
	if not game:
		return
	var groups := {}
	for i in game.players.size():
		var at: int = game.players[i].at
		if not groups.has(at):
			groups[at] = []
		groups[at].append(i)
	for at in groups:
		var ids: Array = groups[at]
		for idx in ids.size():
			var i: int = ids[idx]
			var p := _point(at)
			if ids.size() > 1:
				var margin := Vector2(29, 29)
				if frame.get_rect().has_point(p) and frame.size.x > 58 and frame.size.y > 58:
					p = p.clamp(margin, frame.size - margin)
				p += Vector2.from_angle(PI + idx * TAU / ids.size()) * 15
			overlay.draw_circle(p, 14, ACCENT if i == game.active else LIGHT, true, -1, true)
			overlay.draw_circle(p, 11, COLORS[i], true, -1, true)
			overlay.draw_string(ThemeDB.fallback_font, p + Vector2(-10, 5), str(i+1), HORIZONTAL_ALIGNMENT_CENTER, 20, 15, Color.WHITE)

func _text(value: String, pixels := 16, color := LIGHT) -> void:
	var item := Label.new()
	item.text = value
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size", pixels)
	item.add_theme_color_override("font_color", color)
	info.add_child(item)

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	info.add_child(row)
	return row

func _button(parent: Control, title: String, action: Callable, primary := false) -> void:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(0, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 16)
	var bg := StyleBoxFlat.new()
	bg.bg_color = ACCENT if primary else Color("285068")
	bg.set_corner_radius_all(9)
	bg.content_margin_left = 6
	bg.content_margin_right = 6
	bg.content_margin_top = 7
	bg.content_margin_bottom = 7
	for state in ["normal", "hover", "pressed"]:
		var style := bg.duplicate() as StyleBoxFlat
		if state != "normal":
			style.bg_color = bg.bg_color.lightened(0.13)
		b.add_theme_stylebox_override(state, style)
		b.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", Color("18354a") if primary else LIGHT)
	b.pressed.connect(action)
	parent.add_child(b)

func _select(id: int, center := false) -> void:
	selected = id
	if center:
		move_map(_point(id), frame.size / 2)
	_refresh()

func _field_info() -> void:
	var node: Dictionary = fields[selected]
	var title := "PODGLĄD" if game else "POLE"
	_text("%s %03d   /   %s" % [title, node.nr, node.etap.to_upper()], 14, ACCENT)
	_text(node.nazwa, 25)
	_text("%s   ·   %s" % [node.typ, TRIGGERS[node.tryb]], 15, MINT)
	if node.tryb == "stop":
		for i in node.dalej.size():
			var next := int(node.dalej[i].pole)
			var option: Dictionary = node.opcje[i]
			_button(info, "%s   →   %03d\n%s" % [option.etykieta, fields[next].nr, option.opis], _select.bind(next, true))
	else:
		_text(node.opis)
		if not node.dalej.is_empty():
			var next := int(node.dalej[0].pole)
			_button(info, "Następne pole   →   %03d" % fields[next].nr, _select.bind(next, true))
	if node.dalej.is_empty():
		_button(info, "Wróć na start", _select.bind(0, true))

func _refresh() -> void:
	for child in info.get_children():
		info.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	overlay.queue_redraw()
	if game:
		_game_ui()
	else:
		_field_info()
		info.add_child(HSeparator.new())
		_text("Wskaż pole na mapie. Przybliż kółkiem lub dwoma palcami. Stuknij dwa razy, aby oddalić.", 14, MUTED)
		_text("ZAGRAJ   /   WYBIERZ LICZBĘ GRACZY", 14, MINT)
		var row := _row()
		for i in range(1, 5):
			_button(row, str(i), _start.bind(i), i == 1)
	_button(info, "Pokaż całą planszę", fit_map)
	_text("Grajcie na zmianę. Każda gwiazdka daje 5 tys. zł na mecie. Dodatkowy rzut przy ryzyku nie rusza pionka. Osłona pokrywa najbliższą stratę z pola bez wyboru. Ujemne saldo nie przerywa gry.", 14, MUTED)

func _start(n: int) -> void:
	count = n
	game = Game.new(fields, n)
	_select(0, true)

func _exit_game() -> void:
	game = null
	_select(0, true)

func _roll() -> void:
	game.roll(randi_range(1, 6))
	_select(game.last_field, true)

func _choose(i: int) -> void:
	game.choose(i)
	_select(game.last_field, true)

func _game_ui() -> void:
	if game.finished:
		var best := game.score(game.players[0])
		for p in game.players:
			best = maxi(best, game.score(p))
		_text("Wynik końcowy", 24, ACCENT)
		for i in count:
			var score := game.score(game.players[i])
			var win := "   ★" if best == score and count > 1 else ""
			_text("Gracz %d    %d tys. zł%s" % [i + 1, score, win], 18, MINT if best == score else LIGHT)
		_text("Saldo + 5 tys. zł za każdą gwiazdkę. Najwyższy wynik wygrywa, równy oznacza remis.", 14, MUTED)
		_button(info, "Zagraj ponownie", _start.bind(count), true)
	else:
		var player: Dictionary = game.players[game.active]
		_text("Gracz %d    ·    %d tys. zł" % [game.active + 1, player.cash], 21, ACCENT)
		_text("Pensja %d tys.   ·   Gwiazdki %d   ·   Osłona %s" % [player.salary, player.stars, "tak" if player.shield else "nie"], 14, LIGHT)
		if game.pending:
			var node: Dictionary = fields[game.last_field]
			var status := "Do przejścia %d" % game.remaining if game.remaining else "Koniec ruchu"
			_text("Pole %03d    ·    %s" % [node.nr, status], 14, MUTED)
			_text(node.nazwa, 18, MINT)
			for i in node.opcje.size():
				var option: Dictionary = node.opcje[i]
				_button(info, "%s\n%s" % [option.etykieta, option.opis], _choose.bind(i))
		else:
			_button(info, "Rzuć kostką", _roll, true)
	if not game.log_entries.is_empty():
		_text(" ".join(game.log_entries), 15, MUTED)
	if not game.finished and count > 1:
		for i in count:
			if i != game.active:
				var p: Dictionary = game.players[i]
				var pos := "Meta" if p.done else "Pole %03d" % fields[p.at].nr
				_text("%d   ·   %s   ·   %d tys. zł   ·   %d ★" % [i + 1, pos, p.cash, p.stars], 15, MUTED)
	var row := _row()
	if not game.finished:
		var pos: int = game.players[game.active].at
		_button(row, "Pokaż pionek", _select.bind(pos, true))
	_button(row, "Zakończ test", _exit_game)
	if not game.pending or selected != game.last_field:
		info.add_child(HSeparator.new())
		_field_info()
