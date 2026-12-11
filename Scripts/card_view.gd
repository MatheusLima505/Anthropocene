class_name CardView
extends Control

@export_dir var portraits_folder: String = "res://Assets/Portraits"
@export var glossary_hover_delay: float = 1.0
var _pool: Array[Texture2D] = []
var _glossary_timer: Timer
var _glossary_label: Label
var _glossary_panel: PanelContainer
var _hover_ring: Control
var _hover_ring_position: Vector2 = Vector2.ZERO
var _hover_progress: float = 0.0
var _hovered_term: String = ""
## Desenha a carta e cuida do arrasto (swipe).
## Nao conhece o GameState: so avisa com choice_committed("left" ou "right").

signal choice_committed(side: String)
signal preview_changed(side: String, strength: float)  # side "" = esconder previa

const DRAG_THRESHOLD := 140.0
const MAX_ROTATION_DEG := 12.0

var card_data: CardData
var _home_anchor: Vector2 = Vector2.ZERO
var _home_offset: Vector2 = Vector2.ZERO
var _drag_start_x: float = 0.0
var _dragging: bool = false
var _locked: bool = true
var _tween: Tween

@onready var character_label: Label = $Panel/Margin/VBox/CharacterLabel
@onready var portrait: TextureRect = $Panel/Margin/VBox/Portrait
@onready var text_label: RichTextLabel = $Panel/Margin/VBox/TextLabel
@onready var special_effect_panel: PanelContainer = $Panel/Margin/VBox/SpecialEffectPanel
@onready var special_effect_label: Label = $Panel/Margin/VBox/SpecialEffectPanel/EffectVBox/EffectDescription
@onready var choice_effect_separator: HSeparator = $Panel/Margin/VBox/SpecialEffectPanel/EffectVBox/ChoiceEffectSeparator
@onready var choice_effect_title: Label = $Panel/Margin/VBox/SpecialEffectPanel/EffectVBox/ChoiceEffectTitle
@onready var choice_effect_description: Label = $Panel/Margin/VBox/SpecialEffectPanel/EffectVBox/ChoiceEffectDescription
@onready var choice_preview: Label = $Panel/ChoicePreview

var _has_card_effect_descriptions: bool = false


func _ready() -> void:
	pivot_offset = size / 2.0
	resized.connect(func(): pivot_offset = size / 2.0)
	# Titulos longos devem quebrar linha, nunca ultrapassar a largura da carta.
	character_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	character_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	character_label.clip_text = false
	choice_preview.modulate.a = 0.0
	_setup_special_effect_panel()
	_load_portraits()
	_setup_glossary_popup()
	text_label.meta_hover_started.connect(_on_term_hover_started)
	text_label.meta_hover_ended.connect(_on_term_hover_ended)
	text_label.mouse_exited.connect(_on_text_mouse_exited)


func _setup_glossary_popup() -> void:
	_hover_ring = Control.new()
	_hover_ring.custom_minimum_size = Vector2(28, 28)
	_hover_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_ring.draw.connect(_draw_hover_ring)
	_hover_ring.hide()
	add_child(_hover_ring)

	_glossary_timer = Timer.new()
	_glossary_timer.one_shot = true
	_glossary_timer.wait_time = glossary_hover_delay
	add_child(_glossary_timer)
	_glossary_timer.timeout.connect(_show_glossary_popup)

	# Um painel normal evita a medicao instavel do popup na primeira exibicao.
	# top_level faz a posicao ser relativa ao viewport, independente da carta.
	_glossary_panel = PanelContainer.new()
	_glossary_panel.top_level = true
	_glossary_panel.z_index = 100
	_glossary_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glossary_panel.custom_minimum_size = Vector2(282, 0)
	var popup_style := StyleBoxFlat.new()
	popup_style.bg_color = Color("202b35")
	popup_style.border_color = Color("67d8c0")
	popup_style.set_border_width_all(2)
	popup_style.set_corner_radius_all(12)
	popup_style.set_content_margin_all(16)
	_glossary_panel.add_theme_stylebox_override("panel", popup_style)
	_glossary_label = Label.new()
	_glossary_label.custom_minimum_size = Vector2(250, 0)
	_glossary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_glossary_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glossary_label.add_theme_color_override("font_color", Color("eaf4f3"))
	_glossary_label.add_theme_font_size_override("font_size", 17)
	_glossary_panel.add_child(_glossary_label)
	add_child(_glossary_panel)
	_glossary_panel.hide()


func _show_glossary_popup() -> void:
	if _hovered_term.is_empty() or card_data == null:
		return
	var requested_term := _hovered_term
	var explanation: String = str(card_data.glossary.get(requested_term, ""))
	if explanation.is_empty():
		return

	_glossary_label.text = explanation
	_glossary_panel.reset_size()
	# Espera o Label recalcular a altura com a largura fixa antes de exibir.
	await get_tree().process_frame
	if _hovered_term != requested_term or card_data == null:
		return
	_glossary_panel.size = _glossary_panel.get_combined_minimum_size()

	var mouse_position := get_global_mouse_position()
	var popup_position := mouse_position + Vector2(18, 18)
	var viewport_size := get_viewport_rect().size
	if popup_position.x + _glossary_panel.size.x > viewport_size.x:
		popup_position.x = mouse_position.x - _glossary_panel.size.x - 18
	if popup_position.y + _glossary_panel.size.y > viewport_size.y:
		popup_position.y = mouse_position.y - _glossary_panel.size.y - 18
	_glossary_panel.position = popup_position
	_glossary_panel.show()



func _draw_hover_ring() -> void:
	var center := _hover_ring.size / 2.0
	var radius := 10.0
	_hover_ring.draw_arc(center, radius, 0.0, TAU, 48, Color("52616c"), 3.0, true)
	_hover_ring.draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * _hover_progress, 48, Color("67d8c0"), 3.0, true)

func _process(_delta: float) -> void:
	if _hovered_term.is_empty():
		return
	_hover_progress = clampf(1.0 - (_glossary_timer.time_left / glossary_hover_delay), 0.0, 1.0)
	_update_hover_ring_position()
	_hover_ring.queue_redraw()


func _update_hover_ring_position() -> void:
	# O anel e filho deste controle: use coordenadas locais e mantenha-o
	# acima e a direita da ponta do cursor.
	_hover_ring.position = get_local_mouse_position() + Vector2(12.0, -28.0)


func _on_term_hover_started(meta: Variant) -> void:
	_hovered_term = str(meta)
	_hover_progress = 0.0
	_hover_ring.show()
	_update_hover_ring_position()
	_hover_ring.queue_redraw()
	_glossary_timer.start()


func _on_term_hover_ended(_meta: Variant) -> void:
	_hide_glossary_hover()


func _on_text_mouse_exited() -> void:
	_hide_glossary_hover()


func _hide_glossary_hover() -> void:
	_hovered_term = ""
	_hover_progress = 0.0
	_hover_ring.hide()
	_glossary_timer.stop()
	if _glossary_panel.visible:
		_glossary_panel.hide()


## Indica se os controles de debug podem aplicar uma escolha sem arrastar a carta.
func can_accept_debug_choice() -> bool:
	return not _locked and not _dragging and card_data != null


func is_animation_in_progress() -> bool:
	return _tween != null and _tween.is_running()


func is_dragging() -> bool:
	return _dragging


## Aplica uma escolha solicitada pelo painel de debug, respeitando o bloqueio da carta.
func commit_debug_choice(side: String) -> bool:
	if not can_accept_debug_choice() or (side != "left" and side != "right"):
		return false
	_locked = true
	_clear_decision_effect_preview()
	preview_changed.emit("", 0.0)
	choice_committed.emit(side)
	return true


## Guarda os valores relativos as ancoras, nao a posicao absoluta da janela.
## Assim o centro acompanha qualquer redimensionamento do viewport.
func capture_home() -> void:
	_home_anchor = Vector2(anchor_left, anchor_top)
	_home_offset = Vector2(offset_left, offset_top)


func _get_home_position() -> Vector2:
	var parent_control := get_parent_control()
	if parent_control == null:
		return position
	return Vector2(
		parent_control.size.x * _home_anchor.x + _home_offset.x,
		parent_control.size.y * _home_anchor.y + _home_offset.y
	)


func set_card(data: CardData) -> void:
	card_data = data
	_locked = true
	character_label.text = data.character_name
	_clear_decision_effect_preview()

	# Efeitos gerais da carta e efeitos da decisao escolhida usam secoes separadas.
	var effect_descriptions: Array[String] = []
	for effect in data.special_effects:
		if effect == null:
			continue
		var description := effect.descricao.strip_edges()
		if not description.is_empty():
			effect_descriptions.append("• " + description)

	special_effect_label.text = "\n".join(effect_descriptions)
	_has_card_effect_descriptions = not effect_descriptions.is_empty()
	special_effect_panel.visible = _has_card_effect_descriptions

	_render_card_text(data.text, data.glossary)
	portrait.texture = _pick_portrait(data)


func _setup_special_effect_panel() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("202b35")
	panel_style.border_color = Color("67d8c0")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(8)
	panel_style.set_content_margin_all(10)
	special_effect_panel.add_theme_stylebox_override("panel", panel_style)
	special_effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	special_effect_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _render_card_text(source_text: String, glossary: Dictionary) -> void:
	text_label.clear()
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.scroll_active = false
	var terms: Array = glossary.keys()
	terms.sort_custom(func(a, b): return str(a).length() > str(b).length())
	var remaining := source_text
	var rendered := ""
	while not remaining.is_empty():
		var match_start := -1
		var match_term := ""
		for term in terms:
			var term_text := str(term)
			var idx := remaining.find(term_text)
			if idx >= 0 and (match_start == -1 or idx < match_start):
				match_start = idx
				match_term = term_text
		if match_start == -1:
			rendered += remaining
			break
		rendered += remaining.substr(0, match_start)
		rendered += "[color=#67d8c0][url=" + match_term.c_escape() + "]" + match_term.c_escape() + "[/url][/color]"
		remaining = remaining.substr(match_start + match_term.length())
	text_label.append_text(rendered)


func animate_in() -> void:
	_kill_tween()
	var home_position := _get_home_position()
	position = home_position + Vector2(0.0, 80.0)
	rotation = 0.0
	modulate.a = 0.0
	choice_preview.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "position:y", home_position.y, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.3)
	await _tween.finished
	_locked = false


func animate_out(side: String) -> void:
	var dir := 1.0 if side == "right" else -1.0
	var home_position := _get_home_position()
	_kill_tween()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "position:x", home_position.x + dir * 900.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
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
	position = _get_home_position() + Vector2(dx, 0.0)
	var strength := clampf(dx / DRAG_THRESHOLD, -1.0, 1.0)
	rotation = deg_to_rad(MAX_ROTATION_DEG) * strength
	_update_preview(strength)
	preview_changed.emit("left" if strength < 0.0 else "right", absf(strength))


func _update_preview(strength: float) -> void:
	var choice: ChoiceData = card_data.left if strength < 0.0 else card_data.right
	choice_preview.text = choice.label if choice != null else ""
	choice_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if strength < 0.0 else HORIZONTAL_ALIGNMENT_RIGHT
	choice_preview.modulate.a = absf(strength)
	_update_decision_effect_preview(choice)


## Mostra a explicacao dos efeitos da decisao para a qual a carta esta sendo arrastada.
func _update_decision_effect_preview(choice: ChoiceData) -> void:
	var descriptions: Array[String] = []
	if choice != null:
		for effect in choice.special_effects:
			if effect == null:
				continue
			var description := effect.descricao.strip_edges()
			if not description.is_empty():
				descriptions.append("• " + description)

	var has_descriptions := not descriptions.is_empty()
	choice_effect_description.text = "\n".join(descriptions)
	choice_effect_separator.visible = has_descriptions
	choice_effect_title.visible = has_descriptions
	choice_effect_description.visible = has_descriptions
	special_effect_panel.visible = _has_card_effect_descriptions or has_descriptions


## Esconde a explicacao da decisao quando o jogador para de arrastar.
func _clear_decision_effect_preview() -> void:
	choice_effect_description.text = ""
	choice_effect_separator.hide()
	choice_effect_title.hide()
	choice_effect_description.hide()
	special_effect_panel.visible = _has_card_effect_descriptions


func _release() -> void:
	var dx := position.x - _get_home_position().x
	if absf(dx) >= DRAG_THRESHOLD:
		_locked = true
		_clear_decision_effect_preview()
		preview_changed.emit("", 0.0)
		choice_committed.emit("right" if dx > 0.0 else "left")
	else:
		_return_home()


func _return_home() -> void:
	var home_position := _get_home_position()
	_kill_tween()
	_clear_decision_effect_preview()
	preview_changed.emit("", 0.0)
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "position", home_position, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
	# Uma imagem definida no recurso sempre tem prioridade.
	if data.portrait != null:
		return data.portrait
	# Sem imagem específica, sorteia uma das imagens em Assets/Portraits.
	if not _pool.is_empty():
		return _pool.pick_random()
	return null
