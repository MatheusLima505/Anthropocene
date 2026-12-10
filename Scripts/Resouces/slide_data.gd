class_name SlideData
extends Resource
## Um slide da cutscene: texto, caminho da imagem e, se quiser, destaque nos icones.

@export var text: String = "Template"
@export var Img: String = "res://Data/Slides/Template.jpg"
## -1 = sem icones. De 0 a 3 mostra os 4 icones e destaca um deles:
## 0 dinheiro, 1 energia, 2 satisfacao, 3 meio ambiente.
@export_range(-1, 3) var icon_focus: int = -1
