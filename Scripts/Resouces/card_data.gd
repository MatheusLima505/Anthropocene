class_name CardData
extends Resource
## Uma carta do jogo. Cada carta e um arquivo .tres editado no Inspector.
## Trate como somente leitura em tempo de execucao: o que muda fica no GameState.

@export var character_name: String = ""
@export_multiline var text: String = ""
## Dicionario de termos destacados e suas explicacoes.
## Ex.: {"subsídio": "Ajuda financeira concedida pelo governo a uma atividade."}
@export var glossary: Dictionary = {}

@export_group("Aparência")
## Se ficar vazia, uma imagem aleatoria de Assets/Portraits sera usada.
@export var portrait: Texture2D

@export_group("Escolhas")
@export var left: ChoiceData
@export var right: ChoiceData

@export_group("Efeitos especiais")
@export var special_effects: Array[SpecialEffectData] = []
