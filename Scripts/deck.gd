class_name Deck
extends RefCounted
## Carrega as cartas de uma pasta e entrega cada uma uma única vez.
## Quando acabam, next_card() devolve null (fim do jogo).

var cards: Array[CardData] = []
var _remaining: Array[CardData] = []


func load_cards(folder: String) -> void:
	cards.clear()
	for file in DirAccess.get_files_at(folder):
		var file_name := file.trim_suffix(".remap")
		if not (file_name.ends_with(".tres") or file_name.ends_with(".res")):
			continue
		var res := load(folder.path_join(file_name))
		if res is CardData:
			cards.append(res)
	if cards.is_empty():
		push_warning("Deck: nenhuma CardData encontrada em " + folder)
	reset()


## Embaralha tudo de novo (use ao reiniciar a partida).
func reset() -> void:
	_remaining = cards.duplicate()
	_remaining.shuffle()


func get_remaining_count() -> int:
	return _remaining.size()


func next_card() -> CardData:
	if _remaining.is_empty():
		return null
	return _remaining.pop_back()
