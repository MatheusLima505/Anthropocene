extends Control
## Raiz da GameScene. Liga as pecas: pede carta ao Deck, mostra no CardView,
## aplica a escolha no GameState e atualiza as barras quando ele avisa.

const GameFinishedScene := preload("res://Scenes/GameFinished.tscn")

@export_file("*.tscn") var menu_scene: String = "res://Scenes/main_scene.tscn"

var game_finished: GameFinished

@export_dir var cards_folder: String = "res://Data/Cards"
@export var debug_tools_enabled: bool = true

var _debug_overlay: DebugOverlay
var _choice_in_progress: bool = false

const GAME_OVER_MESSAGES := {
	"dinheiro_low": "Os cofres esvaziaram. A cidade faliu.",
	"dinheiro_high": "Voce acumulou tanto dinheiro que virou alvo de todos.",
	"ambiente_low": "O meio ambiente colapsou.",
	"ambiente_high": "A natureza tomou conta de tudo e ninguem mais vive aqui.",
	"energia_low": "A energia acabou. A cidade ficou no escuro.",
	"energia_high": "A rede sobrecarregou e explodiu.",
	"satisfacao_low": "O povo se revoltou contra voce.",
	"satisfacao_high": "O povo te adora tanto que ninguem mais trabalha.",
}

const DOT_MIN_SIZE := 8.0
const DOT_MAX_SIZE := 22.0
const DOT_FULL_EFFECT := 0.2    # efeito a partir do qual o ponto fica no tamanho maximo
const DOT_SHOW_STRENGTH := 0.25 # quanto arrastar (0 a 1) antes dos pontos aparecerem

var deck := Deck.new()
var _current_card: CardData
var _dots: Dictionary = {}

# Modificadores preparados por efeitos especiais para a proxima escolha.
var _next_choice_multiplier: float = 1.0
var _next_choice_bonus: Dictionary = {}

@onready var game_state: Node = $GameState
@onready var card_view: CardView = $CardView
@onready var game_over_panel: Control = $GameOverPanel
@onready var game_over_label: Label = $GameOverPanel/VBox/GameOverLabel
@onready var restart_button: Button = $GameOverPanel/VBox/RestartButton
@onready var bars: Dictionary = {
	"dinheiro": $StatusBar/MoneyBar,
	"ambiente": $StatusBar/EnvironmentBar,
	"energia": $StatusBar/EnergyBar,
	"satisfacao": $StatusBar/SatisfactionBar,
}


func _ready() -> void:
	_create_dots()
	game_state.stats_changed.connect(_on_stats_changed)
	game_state.game_over.connect(_on_game_over)
	card_view.choice_committed.connect(_on_choice_committed)
	card_view.preview_changed.connect(_on_preview_changed)
	restart_button.pressed.connect(_on_restart_pressed)
	game_over_panel.hide()
	deck.load_cards(cards_folder)
	game_finished = GameFinishedScene.instantiate()
	add_child(game_finished)
	game_finished.restart_pressed.connect(_on_restart_pressed)
	game_finished.menu_pressed.connect(_on_menu_pressed)
	_setup_debug_tools()
	# Espera um frame para o layout se assentar antes de guardar a posicao da carta.
	await get_tree().process_frame
	card_view.capture_home()
	# O GameState ja emitiu stats_changed no _ready dele (antes de conectarmos).
	_update_bars(game_state.stats, false)
	await _show_next_card()


func _show_next_card() -> void:
	_current_card = deck.next_card()
	if _current_card == null:
		_refresh_debug_snapshot()
		if deck.cards.is_empty():
			push_error("Sem cartas! Confira a pasta: " + cards_folder)
			_debug_log("ERRO: nenhuma carta foi carregada.")
		else:
			_debug_log("Todas as cartas foram utilizadas; mandato concluido.")
			game_finished.show_result(game_state.years_reigned, game_state.stats)
		return
	card_view.set_card(_current_card)
	var reveal_changes := _collect_special_effects(SpecialEffectData.Trigger.WHEN_REVEALED)
	if not reveal_changes.is_empty():
		game_state.apply_special_effects(reveal_changes)
	_debug_log("Carta carregada: %s" % _current_card.character_name)
	await card_view.animate_in()
	_refresh_debug_snapshot()


func _on_choice_committed(side: String) -> void:
	if _choice_in_progress or _current_card == null or game_state.is_game_over:
		return
	_choice_in_progress = true
	var choice: ChoiceData = _current_card.left if side == "left" else _current_card.right
	if choice == null:
		push_error("A carta atual nao possui uma escolha valida para: " + side)
		_debug_log("ERRO: escolha ausente no lado %s." % side)
		_choice_in_progress = false
		return
	var effects: Dictionary = choice.get_effects()
	_apply_pending_choice_modifiers(effects)

	# Efeitos pertencentes a esta decisao so acontecem se ela for escolhida.
	var decision_changes := _collect_decision_special_effects(choice)
	_merge_stat_changes(effects, decision_changes)

	# Efeitos que acontecem ao tomar esta decisao. Os efeitos de bonus/multiplicador
	# criados aqui ficam guardados para a escolha seguinte.
	var trigger := SpecialEffectData.Trigger.WHEN_LEFT_CHOICE if side == "left" else SpecialEffectData.Trigger.WHEN_RIGHT_CHOICE
	var special_changes := _collect_special_effects(SpecialEffectData.Trigger.WHEN_ANY_CHOICE)
	var side_changes := _collect_special_effects(trigger)
	_merge_stat_changes(effects, special_changes)
	_merge_stat_changes(effects, side_changes)

	_debug_log("Escolha %s: %s | Δ D:%.2f A:%.2f E:%.2f S:%.2f" % [
		side,
		choice.label,
		effects["dinheiro"],
		effects["ambiente"],
		effects["energia"],
		effects["satisfacao"],
	])
	game_state.apply_choice_effects(effects)
	await card_view.animate_out(side)
	if game_state.is_game_over:
		game_over_panel.show()
	else:
		await _show_next_card()
	_choice_in_progress = false
	_refresh_debug_snapshot()


func _on_stats_changed(stats: Dictionary) -> void:
	_update_bars(stats, true)
	_refresh_debug_snapshot()


func _update_bars(stats: Dictionary, animated: bool) -> void:
	for stat_name in bars:
		var bar: TextureProgressBar = bars[stat_name]
		var value: float = stats[stat_name]
		if animated:
			create_tween().tween_property(bar, "value", value, 0.3)
		else:
			bar.value = value


func _on_game_over(stat_name: String, is_low: bool) -> void:
	var key := "%s_%s" % [stat_name, "low" if is_low else "high"]
	var message: String = GAME_OVER_MESSAGES.get(key, "Fim de jogo.")
	game_over_label.text = "%s\n\nVoce durou %d anos." % [message, game_state.years_reigned]
	game_over_panel.show()
	_debug_log("GAME OVER: %s (%s)." % [stat_name, "baixo" if is_low else "alto"])


func _on_restart_pressed() -> void:
	_choice_in_progress = false
	_clear_pending_choice_modifiers()
	game_over_panel.hide()
	game_finished.hide()
	game_state.reset()
	deck.reset()
	_debug_log("Partida reiniciada.")
	await _show_next_card()


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file(menu_scene)


## Coleta os efeitos configurados para um gatilho da carta atual.
## Efeitos de estatistica sao retornados para serem aplicados juntos.
## Bonus e multiplicadores sao guardados para a proxima escolha.
func _collect_special_effects(trigger: int) -> Dictionary:
	var stat_changes: Dictionary = {}
	if _current_card == null:
		return stat_changes

	for effect in _current_card.special_effects:
		if effect == null or effect.gatilho != trigger:
			continue

		match effect.tipo_efeito:
			SpecialEffectData.EffectType.STAT_DELTA:
				var stat_name := effect.get_stat_name()
				stat_changes[stat_name] = float(stat_changes.get(stat_name, 0.0)) + effect.valor
			SpecialEffectData.EffectType.BONUS_NEXT_CHOICE:
				var bonus_stat := effect.get_stat_name()
				_next_choice_bonus[bonus_stat] = float(_next_choice_bonus.get(bonus_stat, 0.0)) + effect.valor
			SpecialEffectData.EffectType.MULTIPLY_NEXT_CHOICE:
				_next_choice_multiplier *= effect.multiplicador

	return stat_changes


## Executa os efeitos especiais anexados a uma decisao especifica.
## Alteracoes imediatas entram nesta decisao; bonus e multiplicadores ficam
## preparados para a proxima decisao escolhida.
func _collect_decision_special_effects(choice: ChoiceData) -> Dictionary:
	var stat_changes: Dictionary = {}
	if choice == null:
		return stat_changes

	for effect in choice.special_effects:
		if effect == null:
			continue

		match effect.tipo_efeito:
			DecisionEffectData.EffectType.STAT_DELTA:
				var stat_name := effect.get_stat_name()
				stat_changes[stat_name] = float(stat_changes.get(stat_name, 0.0)) + effect.valor
			DecisionEffectData.EffectType.BONUS_NEXT_CHOICE:
				var bonus_stat := effect.get_stat_name()
				_next_choice_bonus[bonus_stat] = float(_next_choice_bonus.get(bonus_stat, 0.0)) + effect.valor
			DecisionEffectData.EffectType.MULTIPLY_NEXT_CHOICE:
				_next_choice_multiplier *= effect.multiplicador

	return stat_changes


## Consome os modificadores preparados por cartas anteriores.
func _apply_pending_choice_modifiers(effects: Dictionary) -> void:
	if is_equal_approx(_next_choice_multiplier, 1.0) and _next_choice_bonus.is_empty():
		return

	for stat_name in effects.keys():
		var value: float = float(effects[stat_name]) * _next_choice_multiplier
		value += float(_next_choice_bonus.get(stat_name, 0.0))
		effects[stat_name] = value

	_clear_pending_choice_modifiers()


func _merge_stat_changes(target: Dictionary, additions: Dictionary) -> void:
	for stat_name in additions:
		target[stat_name] = float(target.get(stat_name, 0.0)) + float(additions[stat_name])


func _clear_pending_choice_modifiers() -> void:
	_next_choice_multiplier = 1.0
	_next_choice_bonus.clear()


func _setup_debug_tools() -> void:
	if not debug_tools_enabled or not OS.is_debug_build():
		return
	_debug_overlay = DebugOverlay.new()
	add_child(_debug_overlay)
	_debug_overlay.choose_requested.connect(_debug_choose)
	_debug_overlay.card_requested.connect(_debug_set_card)
	_debug_overlay.reset_requested.connect(_debug_restart)
	_debug_overlay.stat_adjust_requested.connect(_debug_adjust_stat)
	_debug_overlay.set_card_options(deck.cards)
	_debug_log("Ferramentas de debug ativas. F3 abre/fecha o painel.")


func _unhandled_input(event: InputEvent) -> void:
	if _debug_overlay == null or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	match key_event.keycode:
		KEY_F3:
			_debug_overlay.toggle()
			get_viewport().set_input_as_handled()
		KEY_F4:
			_debug_choose("left")
			get_viewport().set_input_as_handled()
		KEY_F5:
			_debug_choose("right")
			get_viewport().set_input_as_handled()
		KEY_F6:
			_debug_restart()
			get_viewport().set_input_as_handled()


func _debug_choose(side: String) -> void:
	if _choice_in_progress or game_state.is_game_over or _current_card == null:
		_debug_log("Escolha de debug ignorada: partida sem escolha disponivel.")
		return
	if not card_view.commit_debug_choice(side):
		_debug_log("Escolha de debug ignorada: carta ainda esta animando ou sendo arrastada.")


func _debug_set_card(resource_path: String) -> void:
	if _choice_in_progress or game_state.is_game_over:
		_debug_log("Selecao de carta ignorada: reinicie a partida antes de trocar a carta.")
		return
	if card_view.is_animation_in_progress() or card_view.is_dragging():
		_debug_log("Selecao de carta ignorada: aguarde a carta ficar parada.")
		return
	var selected_card: CardData = deck.debug_pick_card(resource_path)
	if selected_card == null:
		_debug_log("ERRO: nao foi possivel carregar a carta: %s" % resource_path)
		return
	_choice_in_progress = true
	game_finished.hide()
	game_over_panel.hide()
	_current_card = selected_card
	_clear_pending_choice_modifiers()
	card_view.set_card(_current_card)
	var reveal_changes := _collect_special_effects(SpecialEffectData.Trigger.WHEN_REVEALED)
	if not reveal_changes.is_empty():
		game_state.apply_special_effects(reveal_changes)
	_debug_log("Carta definida manualmente: %s" % _current_card.character_name)
	await card_view.animate_in()
	_choice_in_progress = false
	_refresh_debug_snapshot()


func _debug_restart() -> void:
	if _choice_in_progress or card_view.is_animation_in_progress():
		_debug_log("Aguarde a animacao atual antes de reiniciar.")
		return
	_on_restart_pressed()


func _debug_adjust_stat(stat_name: String, amount: float) -> void:
	if _choice_in_progress or game_state.is_game_over:
		_debug_log("Ajuste ignorado: finalize ou reinicie a partida primeiro.")
		return
	var before: float = float(game_state.stats.get(stat_name, 0.0))
	game_state.debug_adjust_stat(stat_name, amount)
	var after: float = float(game_state.stats.get(stat_name, before))
	_debug_log("%s: %d%% -> %d%%" % [stat_name, roundi(before * 100.0), roundi(after * 100.0)])


func _debug_log(message: String) -> void:
	if _debug_overlay == null or not is_instance_valid(_debug_overlay):
		return
	print("[DEBUG] " + message)
	_debug_overlay.add_log(message)
	_refresh_debug_snapshot()


func _refresh_debug_snapshot() -> void:
	if _debug_overlay == null or not is_instance_valid(_debug_overlay):
		return
	var card_name := "Nenhuma"
	var card_path := "—"
	var left_label := "—"
	var right_label := "—"
	if _current_card != null:
		card_name = _current_card.character_name
		card_path = _current_card.resource_path
		if _current_card.left != null:
			left_label = _current_card.left.label
		if _current_card.right != null:
			right_label = _current_card.right.label
	_debug_overlay.update_snapshot({
		"year": game_state.years_reigned,
		"cards_total": deck.cards.size(),
		"cards_used": deck.cards.size() - deck.get_remaining_count(),
		"cards_left": deck.get_remaining_count(),
		"card_name": card_name,
		"card_path": card_path,
		"left_choice": left_label,
		"right_choice": right_label,
		"stats": game_state.stats,
	})


## Cria um ponto (inicialmente escondido) embaixo de cada barra.
func _create_dots() -> void:
	for stat_name in bars:
		var bar: Control = bars[stat_name]
		var dot := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color.WHITE
		style.set_corner_radius_all(32)
		dot.add_theme_stylebox_override("panel", style)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.hide()
		bar.add_child(dot)
		_dots[stat_name] = dot


## Mostra pontos nas barras afetadas pela escolha que o jogador esta prestes a fazer.
## O tamanho do ponto indica a forca do efeito (sem mostrar se sobe ou desce).
func _on_preview_changed(side: String, strength: float) -> void:
	if side == "" or strength < DOT_SHOW_STRENGTH or _current_card == null:
		_hide_dots()
		return
	var choice: ChoiceData = _current_card.left if side == "left" else _current_card.right
	if choice == null:
		_hide_dots()
		return
	var effects := _get_preview_effects(side, choice)
	for stat_name in _dots:
		var dot: Panel = _dots[stat_name]
		var bar: Control = bars[stat_name]
		var change: float = float(effects.get(stat_name, 0.0))
		var amount := absf(change)
		if amount <= 0.0:
			dot.hide()
			continue
		var d := lerpf(DOT_MIN_SIZE, DOT_MAX_SIZE, clampf(amount / DOT_FULL_EFFECT, 0.0, 1.0))
		dot.size = Vector2(d, d)
		dot.position = Vector2((bar.size.x - d) / 2.0, bar.size.y + 8.0)
		dot.show()


## Calcula uma previa sem consumir modificadores pendentes nem executar efeitos.
## Inclui a decisao escolhida e os efeitos imediatos configurados na carta.
func _get_preview_effects(side: String, choice: ChoiceData) -> Dictionary:
	var effects := choice.get_effects()

	# Modificadores herdados de uma decisao anterior.
	for stat_name in effects.keys():
		var value: float = float(effects[stat_name]) * _next_choice_multiplier
		value += float(_next_choice_bonus.get(stat_name, 0.0))
		effects[stat_name] = value

	# Efeitos imediatos anexados a esta decisao.
	for effect in choice.special_effects:
		if effect == null or effect.tipo_efeito != DecisionEffectData.EffectType.STAT_DELTA:
			continue
		var decision_stat := effect.get_stat_name()
		effects[decision_stat] = float(effects.get(decision_stat, 0.0)) + effect.valor

	# Efeitos imediatos configurados no nivel da carta para este lado.
	var side_trigger := SpecialEffectData.Trigger.WHEN_LEFT_CHOICE if side == "left" else SpecialEffectData.Trigger.WHEN_RIGHT_CHOICE
	for effect in _current_card.special_effects:
		if effect == null or effect.tipo_efeito != SpecialEffectData.EffectType.STAT_DELTA:
			continue
		if effect.gatilho != SpecialEffectData.Trigger.WHEN_ANY_CHOICE and effect.gatilho != side_trigger:
			continue
		var card_stat := effect.get_stat_name()
		effects[card_stat] = float(effects.get(card_stat, 0.0)) + effect.valor

	return effects


func _hide_dots() -> void:
	for stat_name in _dots:
		var dot: Panel = _dots[stat_name]
		dot.hide()
