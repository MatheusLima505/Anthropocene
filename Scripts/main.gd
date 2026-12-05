extends Control
## Raiz da GameScene. Liga as pecas: pede carta ao Deck, mostra no CardView,
## aplica a escolha no GameState e atualiza as barras quando ele avisa.

const GameFinishedScene := preload("res://Scenes/GameFinished.tscn")

@export_file("*.tscn") var menu_scene: String = "res://Scenes/main_scene.tscn"

var game_finished: GameFinished

@export_dir var cards_folder: String = "res://Data/Cards"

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
	# Espera um frame para o layout se assentar antes de guardar a posicao da carta.
	await get_tree().process_frame
	card_view.capture_home()
	# O GameState ja emitiu stats_changed no _ready dele (antes de conectarmos).
	_update_bars(game_state.stats, false)
	await _show_next_card()


func _show_next_card() -> void:
	_current_card = deck.next_card()
	if _current_card == null:
		if deck.cards.is_empty():
			push_error("Sem cartas! Confira a pasta: " + cards_folder)
		else:
			game_finished.show_result(game_state.years_reigned, game_state.stats)
		return
	card_view.set_card(_current_card)
	await card_view.animate_in()


func _on_choice_committed(side: String) -> void:
	var choice: ChoiceData = _current_card.left if side == "left" else _current_card.right
	game_state.apply_choice(choice)
	await card_view.animate_out(side)
	if game_state.is_game_over:
		game_over_panel.show()
	else:
		await _show_next_card()


func _on_stats_changed(stats: Dictionary) -> void:
	_update_bars(stats, true)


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


func _on_restart_pressed() -> void:
	game_over_panel.hide()
	game_finished.hide()
	game_state.reset()
	deck.reset()
	await _show_next_card()


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file(menu_scene)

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
	var effects: Dictionary = choice.get_effects()
	for stat_name in _dots:
		var dot: Panel = _dots[stat_name]
		var bar: Control = bars[stat_name]
		var change: float = effects[stat_name]
		var amount := absf(change)
		if amount <= 0.0:
			dot.hide()
			continue
		var d := lerpf(DOT_MIN_SIZE, DOT_MAX_SIZE, clampf(amount / DOT_FULL_EFFECT, 0.0, 1.0))
		dot.size = Vector2(d, d)
		dot.position = Vector2((bar.size.x - d) / 2.0, bar.size.y + 8.0)
		dot.show()


func _hide_dots() -> void:
	for stat_name in _dots:
		var dot: Panel = _dots[stat_name]
		dot.hide()
