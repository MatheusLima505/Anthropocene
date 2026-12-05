class_name CardData
extends Resource
## Uma carta do jogo. Cada carta e um arquivo .tres editado no Inspector.
## Trate como somente leitura em tempo de execucao: o que muda fica no GameState.

@export var character_name: String = ""
@export_multiline var text: String = ""
@export var portrait: Texture2D
@export var left: ChoiceData
@export var right: ChoiceData
