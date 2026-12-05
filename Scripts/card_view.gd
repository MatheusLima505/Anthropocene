class_name CardView
extends Control

@export_dir var portraits_folder: String = "res://Assets/Portraits"
var _pool: Array[Texture2D] = []
## Desenha a carta e cuida do arrasto (swipe).
## Nao conhece o GameState: so avisa com choice_committed("left" ou "right").

signal choice_committed(side: String)
signal preview_changed(side: String, strength: float)  # side "" = esconder previa

const DRAG_THRESHOLD := 140.0   # distancia (px) para confirmar a escolha
const MAX_ROTATION_DEG := 12.0  # inclinacao maxima durante o arrasto

var card_data: CardData

var _home_position: Vector2
var _drag_start_x: float = 0.0
var _dragging: bool = false
var _locked: bool = true
var _tween: Tween

@onready var character_label: Label = $Panel/Margin/VBox/CharacterLabel
@onready var portrait: TextureRect = $Panel/Margin/VBox/Portrait
@onready var text_label: Label = $Panel/Margin/VBox/TextLabel
@onready var choice_preview: Label = $Panel/ChoicePreview


func _ready() -> void:
	pivot_offset = size / 2.0
	resized.connect(func(): pivot_offset = size / 2.0)
	choice_preview.modulate.a = 0.0
	_load_portraits()


## O Main chama isto depois do primeiro frame, quando o layout ja se assentou.
func capture_home() -> void:
	_home_position = position


func set_card(data: CardData) -> void:
	card_data = data
	_locked = true
	character_label.text = data.character_name
	text_label.text = data.text
	portrait.texture = _pick_portrait(data)


func animate_in() -> void:
	_kill_tween()
	position = _home_position + Vector2(0.0, 80.0)
	rotation = 0.0
	modulate.a = 0.0
	choice_preview.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "position:y", _home_position.y, 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.3)
	await _tween.finished
	_locked = false


func animate_out(side: String) -> void:
	var dir := 1.0 if side == "right" else -1.0
	_kill_tween()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "position:x", _home_position.x + dir * 900.0, 0.25) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "rotation", deg_to_rad(20.0) * dir, 0.25)
	_tween.tween_property(self, "modulate:a", 0.0, 0.25)
	await _tween.finished


func _gui_input(event: InputEvent) -> void:
	if _locked or card_data == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_kill_tween()
			_dragging = true
			_drag_start_x = get_viewport().get_mouse_position().x
		elif _dragging:
			_dragging = false
			_release()
	elif event is InputEventMouseMotion and _dragging:
		_update_drag()


func _update_drag() -> void:
	var dx := get_viewport().get_mouse_position().x - _drag_start_x
	position = _home_position + Vector2(dx, 0.0)
	var strength := clampf(dx / DRAG_THRESHOLD, -1.0, 1.0)
	rotation = deg_to_rad(MAX_ROTATION_DEG) * strength
	_update_preview(strength)
	preview_changed.emit("left" if strength < 0.0 else "right", absf(strength))


func _update_preview(strength: float) -> void:
	var choice: ChoiceData = card_data.left if strength < 0.0 else card_data.right
	choice_preview.text = choice.label if choice != null else ""
	choice_preview.horizontal_alignment = \
		HORIZONTAL_ALIGNMENT_LEFT if strength < 0.0 else HORIZONTAL_ALIGNMENT_RIGHT
	choice_preview.modulate.a = absf(strength)


func _release() -> void:
	var dx := position.x - _home_position.x
	if absf(dx) >= DRAG_THRESHOLD:
		_locked = true
		preview_changed.emit("", 0.0)
		choice_committed.emit("right" if dx > 0.0 else "left")
	else:
		_return_home()


func _return_home() -> void:
	_kill_tween()
	preview_changed.emit("", 0.0)
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "position", _home_position, 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "rotation", 0.0, 0.2)
	_tween.tween_property(choice_preview, "modulate:a", 0.0, 0.2)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()

func _load_portraits() -> void:
	for file in DirAccess.get_files_at(portraits_folder):
		if not file.ends_with(".import"):
			continue
		var res: Resource = load(portraits_folder.path_join(file.trim_suffix(".import")))
		if res is Texture2D:
			_pool.append(res)

func _pick_portrait(data: CardData) -> Texture2D:
	if not _pool.is_empty():
		return _pool.pick_random()
	return data.portrait
