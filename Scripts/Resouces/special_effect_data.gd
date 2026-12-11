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

## Momento em que o efeito e ativado.
@export_enum("Ao aparecer:0", "Ao escolher qualquer lado:1", "Ao escolher esquerda:2", "Ao escolher direita:3")
var gatilho: int = Trigger.WHEN_ANY_CHOICE

## Tipo de acao que o efeito executa.
@export_enum("Alterar atributo imediatamente:0", "Adicionar bonus a proxima escolha:1", "Multiplicar proxima escolha:2")
var tipo_efeito: int = EffectType.STAT_DELTA

## Texto mostrado ao jogador quando esta carta aparece.
@export_multiline var descricao: String = ""

## Atributo afetado pelos tipos de efeito que usam um atributo.
@export_enum("Dinheiro:0", "Meio ambiente:1", "Energia:2", "Satisfacao:3")
var atributo: int = Stat.DINHEIRO

## Valor adicionado ou retirado do atributo.
@export_range(-1.0, 1.0, 0.01) var valor: float = 0.05

## Fator da proxima escolha: 2 dobra, 0 anula e -1 inverte.
@export_range(-2.0, 3.0, 0.05) var multiplicador: float = 1.5


## Retorna a chave usada pelo GameState para o atributo selecionado.
func get_stat_name() -> String:
	match atributo:
		Stat.DINHEIRO:
			return "dinheiro"
		Stat.AMBIENTE:
			return "ambiente"
		Stat.ENERGIA:
			return "energia"
		Stat.SATISFACAO:
			return "satisfacao"
	return "dinheiro"
