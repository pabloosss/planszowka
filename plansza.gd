extends ColorRect

const MAX_ZOOM := 6.0
const STEP := 1.2

@onready var map: TextureRect = $Mapa
var fitted_size: Vector2
var zoom := 1.0
var touches := {}

func _ready() -> void:
	resized.connect(fit_map)
	fit_map()

func fit_map() -> void:
	touches.clear()
	zoom = 1.0
	var native := map.texture.get_size()
	fitted_size = native * minf(size.x / native.x, size.y / native.y)
	map.size = fitted_size
	map.position = (size - map.size) * 0.5

# Zachowaj punkt mapy pod kursorem lub między palcami.
func move_map(from: Vector2, to: Vector2, factor := 1.0) -> void:
	var next := clampf(zoom * factor, 1.0, MAX_ZOOM)
	var ratio := next / zoom
	zoom = next
	map.size = fitted_size * zoom
	var space := size - map.size
	var center := space.max(Vector2.ZERO) * 0.5
	var target := to - (from - map.position) * ratio
	map.position = target.clamp(space.min(Vector2.ZERO) + center, center)

func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			fit_map()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / STEP
			move_map(event.position, event.position, step)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		move_map(Vector2.ZERO, event.relative)
	elif event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			touches.erase(event.index)
		elif event.double_tap:
			fit_map()
		elif touches.size() < 2:
			touches[event.index] = event.position
	elif event is InputEventScreenDrag and touches.has(event.index):
		var prev: Vector2 = touches[event.index]
		touches[event.index] = event.position
		if touches.size() == 1:
			move_map(prev, event.position)
		else:
			var ids := touches.keys()
			var other: Vector2 = touches[ids[1] if ids[0] == event.index else ids[0]]
			var scale_by: float = event.position.distance_to(other) / maxf(prev.distance_to(other), 1.0)
			move_map((prev + other) / 2, (event.position + other) / 2, scale_by)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and event.keycode in [KEY_HOME, KEY_R]:
		fit_map()
