extends ColorRect

const Game = preload("res://partia.gd")
const MAX_ZOOM := 6.0
const STEP := 1.2
const LIGHT := Color("fffdf5")
const INK := Color("133747")
const TEAL := Color("06695c")
const SOFT := Color("e6eee6")
const NAMES := Game.NAMES
const PASTELS := {"serce": Color("ffd8de"), "puchar": Color("ffe9ab"), "gory": Color("d4ebff"), "moneta": Color("fbeac2")}
const ICONS := {
	"serce": preload("res://ikony/serce.svg"),
	"puchar": preload("res://ikony/puchar.svg"),
	"gory": preload("res://ikony/gory.svg"),
	"moneta": preload("res://ikony/moneta.svg"),
	"los": preload("res://ikony/los.svg"),
	"pech": preload("res://ikony/pech.svg"),
	"wyplata": preload("res://ikony/wyplata.svg"),
	"meta": preload("res://ikony/meta.svg"),
	"start": preload("res://ikony/start.svg"),
	"wybor": preload("res://ikony/wybor.svg"),
}
const ACCENT := Color("ffcd60")
const MUTED := Color("496373")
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
var album_owner := -1
var album_index := 0
var count := 1
var fitted_size: Vector2
var zoom := 1.0
var touches := {}
var press := Vector2.ZERO
var tapping := false

func _ready() -> void:
	# Zarezerwowane miejsce zapobiega zmianom szerokości kadru podczas przewijania.
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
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
		panel.size = Vector2(clampf(size.x * 0.32, 326, 446), size.y)
		frame.size = Vector2(size.x - panel.size.x, size.y)
		panel.position = Vector2(frame.size.x, 0)
	else:
		frame.size = Vector2(size.x, minf(size.y * 0.49, size.x * 0.76))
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

func _style(bg: Color, pad := 8, radius := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(pad)
	return style

func _card(parent: Control, bg: Color, pad := 9) -> PanelContainer:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", _style(bg, pad))
	parent.add_child(box)
	return box

func _row(parent: Control, gap := 6) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row

func _stack(parent: Control, gap := 3) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", gap)
	parent.add_child(v)
	return v

func _text(parent: Control, value: String, pixels := 16, color := INK, center := false) -> Label:
	var item := Label.new()
	item.text = value
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.add_theme_font_size_override("font_size", pixels)
	item.add_theme_color_override("font_color", color)
	if center:
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if pixels >= 19:
		item.add_theme_color_override("font_outline_color", color)
		item.add_theme_constant_override("outline_size", 1)
	parent.add_child(item)
	return item

func _icon(parent: Control, key: String, pixels := 30) -> void:
	var icon := TextureRect.new()
	icon.texture = ICONS[key]
	if key in ["start", "wybor"]:
		icon.self_modulate = INK
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(pixels, pixels)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(icon)

func _button(parent: Control, title: String, action: Callable, bg := SOFT, icon_key := "") -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(0, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 18 if bg == ACCENT else 16)
	if ICONS.has(icon_key):
		b.icon = ICONS[icon_key]
		if icon_key in ["start", "wybor"]:
			for state in ["normal", "hover", "pressed"]:
				b.add_theme_color_override("icon_" + state + "_color", INK)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 32)
		b.add_theme_constant_override("h_separation", 8)
	for state in ["normal", "hover", "pressed"]:
		var shade := bg
		if state == "hover":
			shade = bg.lightened(0.14)
		elif state == "pressed":
			shade = bg.darkened(0.1)
		b.add_theme_stylebox_override(state, _style(shade))
		b.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", INK)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _select(id: int, center := false) -> void:
	album_owner = -1
	selected = id
	if center:
		move_map(_point(id), frame.size / 2)
	_refresh()

func _effect_key(effect: Dictionary) -> String:
	for key in ICONS:
		if effect.has(key):
			return key
	return ""

func _artwork(field: Dictionary) -> AtlasTexture:
	var crop: Array = field.get("kadr", [])
	if crop.size() != 5:
		return null
	var file := "res://karty/%02d.webp" % int(crop[0])
	if not ResourceLoader.exists(file):
		return null
	var sheet := load(file) as Texture2D
	if not sheet:
		return null
	var region := Rect2(crop[1], crop[2], crop[3], crop[4])
	if not region.has_area() or not Rect2(Vector2.ZERO, sheet.get_size()).encloses(region):
		return null
	var art := AtlasTexture.new()
	art.atlas = sheet
	art.region = region
	art.filter_clip = true
	return art

func _illustration(parent: Control, field: Dictionary) -> void:
	var art := _artwork(field)
	if not art:
		_icon(_card(parent, LIGHT), field.ikona, 72)
		return
	var picture := TextureRect.new()
	picture.name = "Ilustracja"
	picture.texture = art
	picture.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
	# Ostatnie ilustracje są kwadratowe. W trakcie ruchu nie zasłaniaj nimi nagrody.
	if game and album_owner < 0 and art.get_width() < 1.4 * art.get_height():
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.custom_minimum_size.y = 210
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)

# Karta w podglądzie pokazuje zasadę, a w albumie zapis konkretnego zdarzenia.
func _postcard(field: Dictionary, result := "", owner := -1, roll := 0) -> void:
	var key: String = field.ikona
	var border := _stack(_card(info, INK, 4), 0)
	var body := _stack(_card(border, PASTELS.get(key, SOFT), 10), 6)
	var header := _row(body)
	_icon(header, key, 29)
	_text(header, "%03d   /   %s" % [field.nr, field.typ.to_upper()], 14, INK)
	var tag := "PODGLĄD" if owner < 0 else "GRACZ %d" % (owner + 1)
	if roll:
		tag += "  ·  RZUT %d" % roll
	var chip := _text(_card(header, LIGHT, 4), tag, 12, TEAL, true)
	chip.autowrap_mode = TextServer.AUTOWRAP_OFF
	chip.get_parent().size_flags_horizontal = Control.SIZE_SHRINK_END
	_illustration(body, field)
	_text(body, field.nazwa, 21)
	if not field.get("historia", "").is_empty():
		_text(body, field.historia, 15)
	var reward := _stack(_card(body, LIGHT), 2)
	if owner < 0:
		_text(reward, TRIGGERS[field.tryb], 13, TEAL)
		_text(reward, field.opis, 15)
	else:
		_text(reward, result if not result.is_empty() else field.opis, 16, TEAL)

func _field_info() -> void:
	var node: Dictionary = fields[selected]
	_postcard(node)
	if node.tryb == "stop":
		for i in node.dalej.size():
			var next := int(node.dalej[i].pole)
			var option: Dictionary = node.opcje[i]
			var icon := _effect_key(option.efekt)
			_button(info, "%s   →   %03d\n%s" % [option.etykieta, fields[next].nr, option.opis], _select.bind(next, true), PASTELS.get(icon, SOFT), icon)
	elif not node.dalej.is_empty():
		var next := int(node.dalej[0].pole)
		_button(info, "Dalej   →   pole %03d" % fields[next].nr, _select.bind(next, true))
	else:
		_button(info, "Wróć na start", _select.bind(0, true))

func _open_album(owner: int, index := -1) -> void:
	album_owner = owner
	var cards: Array = game.players[owner].cards
	album_index = cards.size() - 1 if index < 0 else clampi(index, 0, cards.size() - 1)
	selected = cards[album_index].id
	move_map(_point(selected), frame.size / 2)
	_refresh()

func _gallery() -> void:
	var player := game.players[album_owner]
	var cards: Array = player.cards
	var record: Dictionary = cards[album_index]
	var row := _row(info)
	_button(row, "← Wyniki" if game.finished else "← Gra", _select.bind(game.last_field, true), ACCENT)
	_text(row, "Gracz %d   ·   %d/%d" % [album_owner + 1, album_index + 1, cards.size()], 15, TEAL, true)
	var nav := _row(info)
	_button(nav, "‹ Wstecz", _open_album.bind(album_owner, album_index - 1)).disabled = album_index == 0
	_button(nav, "Dalej ›", _open_album.bind(album_owner, album_index + 1)).disabled = album_index == cards.size() - 1
	_postcard(fields[record.id], record.result, album_owner)
	_text(info, "Wszystkie zebrane karty", 15, TEAL)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	info.add_child(grid)
	for i in cards.size():
		var node: Dictionary = fields[cards[i].id]
		var key: String = node.ikona
		var bg: Color = ACCENT if i == album_index else PASTELS.get(key, SOFT)
		var btn := _button(grid, "%03d" % node.nr, _open_album.bind(album_owner, i), bg, key)
		btn.add_theme_constant_override("icon_max_width", 18)
		btn.add_theme_constant_override("h_separation", 3)
		btn.add_theme_font_size_override("font_size", 13)
		btn.tooltip_text = node.nazwa

func _refresh() -> void:
	for child in info.get_children():
		info.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	overlay.queue_redraw()
	if game and album_owner >= 0:
		_gallery()
	elif game:
		_game_ui()
	else:
		_text(info, "Album życia", 28)
		_text(info, "Wybierz liczbę graczy", 15, TEAL)
		var row := _row(info)
		for i in range(1, 5):
			_button(row, str(i), _start.bind(i), ACCENT)
		_field_info()
		_collection({})
		_text(info, "Każda naklejka daje 1 pkt. Za komplet trzech różnych dostajesz jeszcze 2 pkt.", 15)
		var coins := _row(_card(info, SOFT))
		_icon(coins, "moneta", 24)
		_text(coins, "Za 3 monety wybierasz naklejkę.", 15)
		_text(info, "Stuknij w pole. Przybliż kółkiem lub dwoma palcami. Stuknij dwa razy, aby oddalić.", 14, MUTED)
	_button(info, "Pokaż całą planszę", fit_map)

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

func _collection(p: Dictionary) -> void:
	var row := _row(info)
	var sets := game.sets(p) if not p.is_empty() else 0
	var missing := PackedStringArray()
	for key in Game.STICKERS:
		var col := _stack(_card(row, PASTELS[key], 5), 1)
		var head := _row(col, 2)
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		_icon(head, key, 31)
		if not p.is_empty():
			var n: int = p[key]
			var total := _text(head, str(n), 21, INK)
			total.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			total.autowrap_mode = TextServer.AUTOWRAP_OFF
			if n == sets:
				missing.append(NAMES[key])
		_text(col, NAMES[key], 13, INK, true)
	if not p.is_empty():
		var label := "Do kompletu    " + " + ".join(missing) if missing.size() < 3 else "Nowy komplet"
		_text(info, "Komplety  %d   ·   %s" % [sets, label], 14, TEAL)

func _score_card(p: Dictionary) -> void:
	var line := _row(_card(info, INK, 10))
	var title := _stack(line)
	var badge := _card(line, COLORS[game.active], 2)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.custom_minimum_size = Vector2(6, 12)
	line.move_child(badge, 0)
	_text(title, "GRACZ %d   /   POLE %03d" % [game.active + 1, fields[p.at].nr], 13, LIGHT)
	_text(title, "%d pkt" % game.score(p), 27, ACCENT)
	var purse := _row(line, 4)
	_icon(purse, "moneta", 26)
	var coins := _text(purse, "%d/3" % p.moneta, 19, LIGHT)
	coins.autowrap_mode = TextServer.AUTOWRAP_OFF
	_collection(p)

func _offer(index: int, name: String, effect: Dictionary, p: Dictionary) -> void:
	var key := _effect_key(effect)
	var caption := name
	if key == "moneta":
		caption += "   ·   +%d %s" % [effect.moneta, "moneta" if effect.moneta == 1 else "monety"]
		if p.moneta + effect.moneta >= Game.PRICE:
			caption += " → wybór"
	elif key in Game.STICKERS:
		if not game.exchange:
			caption += "   ·   %s ×%d" % [NAMES[key], effect[key]]
		caption += "   +%d pkt" % game.gain(p, effect)
	else:
		caption += "   ·   Niespodzianka"
	_button(info, caption, _choose.bind(index), PASTELS.get(key, SOFT), key)

func _decide(p: Dictionary) -> void:
	if game.exchange:
		_text(info, "Za 3 monety wybierz naklejkę", 19)
		for i in Game.STICKERS.size():
			var key: String = Game.STICKERS[i]
			_offer(i, NAMES[key], {key: 1}, p)
	else:
		var node: Dictionary = fields[game.last_field]
		_text(info, node.nazwa, 19)
		for i in node.opcje.size():
			var option: Dictionary = node.opcje[i]
			_offer(i, option.etykieta, option.efekt, p)
	if game.remaining:
		_text(info, "Po wyborze ruszasz dalej o %d %s." % [game.remaining, "pole" if game.remaining == 1 else "pola" if game.remaining <= 4 else "pól"], 14, MUTED)

func _summary() -> void:
	var best := game.winners()
	_text(info, "Twój album" if count == 1 else "Wspólna wygrana" if best.size() > 1 else "Wygrywa gracz %d" % (best[0] + 1), 24)
	for i in count:
		var p := game.players[i]
		var row := _stack(_card(info, ACCENT if i in best else SOFT))
		_text(row, "Gracz %d   ·   %d pkt" % [i + 1, game.score(p)], 21)
		_text(row, game.souvenir(p), 18, INK)
		_text(row, "Komplety %d    ·    Monety %d" % [game.sets(p), p.moneta], 15)
		_text(row, " › ".join(p.journey), 14, INK)
		_button(row, "Zobacz karty gracza %d   ·   %d" % [i + 1, p.cards.size()], _open_album.bind(i), LIGHT)
		if i in best:
			_collection(p)
	if count > 1:
		_text(info, "Przy remisie punktowym decydują monety. Jeśli też jest ich tyle samo, wygrywacie razem.", 14, MUTED)
	_button(info, "Zagraj ponownie", _start.bind(count), ACCENT)

func _last_card() -> void:
	var owner: int = game.last_player
	var cards: Array = game.players[owner].cards
	var record: Dictionary = cards.back()
	if game.completed_set:
		_text(_card(info, ACCENT, 4), "Nowy komplet dla gracza %d!" % (owner + 1), 15, INK, true)
	_postcard(fields[record.id], record.result, owner, game.last_roll)
	if game.turn_cards > 1:
		_text(info, "Wcześniej w tym ruchu", 14, TEAL)
		for i in range(cards.size() - game.turn_cards, cards.size() - 1):
			var previous: Dictionary = fields[cards[i].id]
			_button(info, "%s   ›   %s" % [previous.nazwa, cards[i].result], _open_album.bind(owner, i), SOFT, previous.ikona)

func _game_ui() -> void:
	if game.finished and selected == game.last_field:
		_summary()
	elif not game.finished:
		var player := game.players[game.active]
		_score_card(player)
		if game.pending:
			_decide(player)
		else:
			var controls := _row(info)
			_button(controls, "Rzuć kostką", _roll, ACCENT)
			_button(controls, "Karty   %d" % player.cards.size(), _open_album.bind(game.active))
	if selected == game.last_field:
		_last_card()
	else:
		_button(info, "Wróć do wyników" if game.finished else "Wróć do ostatniej karty", _select.bind(game.last_field, true))
		_field_info()
	if not game.finished:
		if game.pending:
			_button(info, "Moje karty   %d" % game.players[game.active].cards.size(), _open_album.bind(game.active))
		for i in count:
			if i != game.active:
				var p := game.players[i]
				var pos := "Meta" if p.done else "%03d" % fields[p.at].nr
				_button(info, "Gracz %d   ·   %s   ·   %d pkt   ·   Karty %d" % [i + 1, pos, game.score(p), p.cards.size()], _open_album.bind(i))
	var row := _row(info)
	if not game.finished:
		_button(row, "Mój pionek", _select.bind(game.players[game.active].at, true))
	_button(row, "Zakończ", _exit_game)
