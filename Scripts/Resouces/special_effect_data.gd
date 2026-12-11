class_name SpecialEffectData
extends Resource
## Efeito especial configuravel por carta, sem precisar alterar o codigo do jogo.

enum Trigger {
	WHEN_REVEALED,
	WHEN_ANY_CHOICE,
	WHEN_LEFT_CHOICE,
	WHEN_RIGHT_CHOICE,
}

enum EffectType {
	STAT_DELTA,
	BONUS_NEXT_CHOICE,
	MULTIPLY_NEXT_CHOICE,
}

enum Stat {
	DINHEIRO,
	AMBIENTE,
	ENERGIA,
	SATISFACAO,
}

@export var trigger: Trigger = Trigger.WHEN_ANY_CHOICE
@export var effect_type: EffectType = EffectType.STAT_DELTA
## Texto mostrado ao jogador quando esta carta aparece.
@export_multiline var description: String = ""

@export var stat: Stat = Stat.DINHEIRO
@export_range(-1.0, 1.0, 0.01) var amount: float = 0.05
@export_range(-2.0, 3.0, 0.05) var multiplier: float = 1.5


## Retorna a chave usada pelo GameState para o atributo selecionado.
func get_stat_name() -> String:
	match stat:
		Stat.DINHEIRO:
			return "dinheiro"
		Stat.AMBIENTE:
			return "ambiente"
		Stat.ENERGIA:
			return "energia"
		Stat.SATISFACAO:
			return "satisfacao"
	return "dinheiro"
