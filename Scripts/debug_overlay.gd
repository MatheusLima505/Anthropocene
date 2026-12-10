class_name DebugOverlay
extends CanvasLayer
## Painel de ferramentas de desenvolvimento. Instanciado apenas em builds de debug.

signal choose_requested(side: String)
signal card_requested(resource_path: String)
signal reset_requested
signal stat_adjust_requested(stat_name: String, amount: float)

const STAT_LABELS := {
	"dinheiro": "Dinheiro",
	"ambiente": "Meio ambiente",
	"energia": "Energia",
	"satisfacao": "Satisfacao",
}

var _panel: PanelContainer
var _performance_label: Label
var _info_label: Label
var _choice_label: Label
var _card_select: OptionButton
var _log_label: Label
var _stat_value_labels: Dictionary = {}
var _snapshot: Dictionary = {}
var _logs: Array[String] = []
var _last_performance_update: int = 0


func _ready() -> void:
	layer = 100
	_build_ui()
	_panel.hide()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_performance_update < 250:
		return
	_last_performance_update = now
	var memory_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	_performance_label.text = "FPS: %d  |  Memoria: %.1f MB" % [
		Engine.get_frames_per_second(),
		memory_mb,
	]


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(14, 138)
	_panel.custom_minimum_size = Vector2(410, 840)
	_panel.size = Vector2(410, 840)
	_panel.scale = Vector2(0.85, 0.85)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.075, 0.09, 0.97)
	panel_style.border_color = Color("67d8c0")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	panel_style.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_panel.add_child(margin)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	margin.add_child(body)

	var header := HBoxContainer.new()
	body.add_child(header)
	var title := Label.new()
	title.text = "DEBUG TOOLS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color("67d8c0"))
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	header.add_child(_make_button("Fechar (F3)", Callable(self, "toggle")))

	_performance_label = Label.new()
	body.add_child(_performance_label)

	_info_label = _make_text_label()
	body.add_child(_info_label)

	_choice_label = _make_text_label()
	body.add_child(_choice_label)

	body.add_child(HSeparator.new())
	var card_title := Label.new()
	card_title.text = "ESCOLHER CARTA PARA TESTAR"
	card_title.add_theme_color_override("font_color", Color("67d8c0"))
	body.add_child(card_title)

	var card_row := HBoxContainer.new()
	body.add_child(card_row)
	_card_select = OptionButton.new()
	_card_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_select.custom_minimum_size.y = 36
	card_row.add_child(_card_select)
	card_row.add_child(_make_button("Carregar", Callable(self, "_request_selected_card")))

	var choice_row := HBoxContainer.new()
	body.add_child(choice_row)
	choice_row.add_child(_make_button("Escolher esquerda (F4)", Callable(self, "_request_choice").bind("left")))
	choice_row.add_child(_make_button("Escolher direita (F5)", Callable(self, "_request_choice").bind("right")))

	body.add_child(_make_button("Reiniciar partida (F6)", Callable(self, "_request_reset")))

	body.add_child(HSeparator.new())
	var stats_title := Label.new()
	stats_title.text = "AJUSTAR ATRIBUTOS"
	stats_title.add_theme_color_override("font_color", Color("67d8c0"))
	body.add_child(stats_title)

	for stat_name in STAT_LABELS:
		var row := HBoxContainer.new()
		body.add_child(row)
		var stat_label := Label.new()
		stat_label.text = STAT_LABELS[stat_name]
		stat_label.custom_minimum_size.x = 125
		stat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(stat_label)
		var value_label := Label.new()
		value_label.custom_minimum_size.x = 46
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value_label)
		_stat_value_labels[stat_name] = value_label
		row.add_child(_make_button("-10%", Callable(self, "_request_stat_adjust").bind(stat_name, -0.1)))
		row.add_child(_make_button("+10%", Callable(self, "_request_stat_adjust").bind(stat_name, 0.1)))

	body.add_child(HSeparator.new())
	var log_header := HBoxContainer.new()
	body.add_child(log_header)
	var log_title := Label.new()
	log_title.text = "EVENTOS RECENTES"
	log_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_title.add_theme_color_override("font_color", Color("67d8c0"))
	log_header.add_child(log_title)
	log_header.add_child(_make_button("Limpar", Callable(self, "clear_log")))

	_log_label = _make_text_label()
	_log_label.custom_minimum_size.y = 110
	body.add_child(_log_label)


func _make_text_label() -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 13)
	return label


func _make_button(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 32
	button.pressed.connect(action)
	return button


func set_card_options(cards: Array[CardData]) -> void:
	_card_select.clear()
	for card in cards:
		if card == null:
			continue
		var filename := card.resource_path.get_file()
		var display_name := card.character_name if not card.character_name.is_empty() else filename
		_card_select.add_item(display_name)
		_card_select.set_item_metadata(_card_select.item_count - 1, card.resource_path)
		_card_select.set_item_tooltip(_card_select.item_count - 1, filename)


func _request_selected_card() -> void:
	if _card_select.item_count == 0 or _card_select.selected < 0:
		return
	var selected_path: String = str(_card_select.get_item_metadata(_card_select.selected))
	if not selected_path.is_empty():
		card_requested.emit(selected_path)


func _request_choice(side: String) -> void:
	choose_requested.emit(side)


func _request_reset() -> void:
	reset_requested.emit()


func _request_stat_adjust(stat_name: String, amount: float) -> void:
	stat_adjust_requested.emit(stat_name, amount)


func toggle() -> void:
	_panel.visible = not _panel.visible


func update_snapshot(snapshot: Dictionary) -> void:
	_snapshot = snapshot.duplicate(true)
	var stats: Dictionary = _snapshot.get("stats", {})
	var used: int = int(_snapshot.get("cards_used", 0))
	var total: int = int(_snapshot.get("cards_total", 0))
	var remaining: int = int(_snapshot.get("cards_left", 0))
	_info_label.text = "Ano: %d  |  Cartas: %d/%d usadas  |  Restantes: %d\nCarta atual: %s\nArquivo: %s" % [
		int(_snapshot.get("year", 0)),
		used,
		total,
		remaining,
		str(_snapshot.get("card_name", "Nenhuma")),
		str(_snapshot.get("card_path", "—")),
	]
	_choice_label.text = "ESQUERDA: %s\nDIREITA: %s" % [
		str(_snapshot.get("left_choice", "—")),
		str(_snapshot.get("right_choice", "—")),
	]
	var current_path := str(_snapshot.get("card_path", ""))
	if not current_path.is_empty():
		for index in range(_card_select.item_count):
			if str(_card_select.get_item_metadata(index)) == current_path:
				_card_select.select(index)
				break
	for stat_name in _stat_value_labels:
		var value: float = float(stats.get(stat_name, 0.0))
		_stat_value_labels[stat_name].text = "%d%%" % roundi(value * 100.0)


func add_log(message: String) -> void:
	var timestamp := Time.get_time_string_from_system()
	_logs.push_front("%s  %s" % [timestamp, message])
	while _logs.size() > 7:
		_logs.pop_back()
	_refresh_log()


func clear_log() -> void:
	_logs.clear()
	_refresh_log()


func _refresh_log() -> void:
	_log_label.text = "\n".join(_logs) if not _logs.is_empty() else "Nenhum evento registrado."
