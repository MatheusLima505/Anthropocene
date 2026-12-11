extends Node
## Estado do reinado: as 4 barras (0.0 a 1.0) e o fim de jogo.
## Nao desenha nada. Quem quiser reagir escuta os sinais.

signal stats_changed(stats: Dictionary)
signal game_over(stat_name: String, is_low: bool)

const STAT_NAMES := ["dinheiro", "ambiente", "energia", "satisfacao"]

@export_range(0.0, 1.0, 0.01) var start_dinheiro: float = 0.5
@export_range(0.0, 1.0, 0.01) var start_ambiente: float = 0.5
@export_range(0.0, 1.0, 0.01) var start_energia: float = 0.5
@export_range(0.0, 1.0, 0.01) var start_satisfacao: float = 0.5

var stats: Dictionary = {}
var years_reigned: int = 0
var is_game_over: bool = false


func _ready() -> void:
	reset()


func reset() -> void:
	stats = {
		"dinheiro": start_dinheiro,
		"ambiente": start_ambiente,
		"energia": start_energia,
		"satisfacao": start_satisfacao,
	}
	years_reigned = 0
	is_game_over = false
	stats_changed.emit(stats.duplicate())


## Compatibilidade com o sistema antigo de escolhas.
func apply_choice(choice: ChoiceData) -> void:
	if choice == null:
		return
	apply_choice_effects(choice.get_effects())


## Aplica os efeitos de uma escolha e avanca um ano do reinado.
## Os efeitos especiais acionados pela escolha sao combinados antes da verificacao
## de fim de jogo, para que sejam resolvidos como uma unica decisao.
func apply_choice_effects(effects: Dictionary) -> void:
	if is_game_over:
		return
	_apply_stat_changes(effects)
	years_reigned += 1
	stats_changed.emit(stats.duplicate())
	_check_game_over()


## Aplica um efeito especial sem contar um novo ano ou uma nova escolha.
func apply_special_effects(effects: Dictionary) -> void:
	if is_game_over or effects.is_empty():
		return
	_apply_stat_changes(effects)
	stats_changed.emit(stats.duplicate())
	_check_game_over()


func _apply_stat_changes(effects: Dictionary) -> void:
	for stat_name in STAT_NAMES:
		var current: float = float(stats[stat_name])
		var change: float = float(effects.get(stat_name, 0.0))
		stats[stat_name] = clampf(current + change, 0.0, 1.0)


## Ajuste manual usado exclusivamente pelo painel de debug durante testes.
func debug_adjust_stat(stat_name: String, amount: float) -> void:
	if not OS.is_debug_build() or is_game_over or not STAT_NAMES.has(stat_name):
		return
	stats[stat_name] = clampf(float(stats[stat_name]) + amount, 0.0, 1.0)
	stats_changed.emit(stats.duplicate())
	_check_game_over()


func _check_game_over() -> void:
	for stat_name in STAT_NAMES:
		var value: float = stats[stat_name]
		if value <= 0.0 or value >= 1.0:
			is_game_over = true
			game_over.emit(stat_name, value <= 0.0)
			return
