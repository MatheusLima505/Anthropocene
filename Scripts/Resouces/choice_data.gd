class_name ChoiceData
extends Resource
## Uma escolha (esquerda ou direita) de uma carta.
## Os efeitos vao de -1.0 a 1.0 e sao somados as barras (que vao de 0.0 a 1.0).

@export var label: String = ""
@export_range(-1.0, 1.0, 0.01) var dinheiro: float = 0.0
@export_range(-1.0, 1.0, 0.01) var ambiente: float = 0.0
@export_range(-1.0, 1.0, 0.01) var energia: float = 0.0
@export_range(-1.0, 1.0, 0.01) var satisfacao: float = 0.0

@export_group("Efeitos especiais da decisão")
@export var special_effects: Array[DecisionEffectData] = []


func get_effects() -> Dictionary:
	return {
		"dinheiro": dinheiro,
		"ambiente": ambiente,
		"energia": energia,
		"satisfacao": satisfacao,
	}
