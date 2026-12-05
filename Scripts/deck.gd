class_name Deck
extends RefCounted
## Carrega as cartas de uma pasta e sorteia a proxima.
## Nao e um no: o Main cria com Deck.new().

var cards: Array[CardData] = []
var _last_card: CardData = null


func load_cards(folder: String) -> void:
    cards.clear()
    for file in DirAccess.get_files_at(folder):
        # Em jogo exportado os arquivos aparecem com sufixo ".remap".
        var file_name := file.trim_suffix(".remap")
        if not (file_name.ends_with(".tres") or file_name.ends_with(".res")):
            continue
        var res := load(folder.path_join(file_name))
        if res is CardData:
            cards.append(res)
    if cards.is_empty():
        push_warning("Deck: nenhuma CardData encontrada em " + folder)


func next_card() -> CardData:
    if cards.is_empty():
        return null
    if cards.size() == 1:
        return cards[0]
    var card: CardData = cards.pick_random()
    while card == _last_card:
        card = cards.pick_random()
    _last_card = card
    return card
