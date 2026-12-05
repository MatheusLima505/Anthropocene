class_name Slide
extends Control
## Mostra a imagem de um slide e o texto com efeito de maquina de escrever.

signal text_finished

const CHARS_PER_SECOND := 40.0

var is_typing: bool = false
var _tween: Tween

@onready var image: TextureRect = $Image
@onready var label: Label = $TextLabel


func show_slide(data: SlideData) -> void:
    if ResourceLoader.exists(data.Img):
        image.texture = load(data.Img)
    else:
        push_warning("Slide: imagem nao encontrada: " + data.Img)
        image.texture = null
    label.text = data.text
    label.visible_ratio = 0.0
    _start_typing()


## Completa o texto na hora (usado quando o jogador clica durante a digitacao).
func finish_typing() -> void:
    if not is_typing:
        return
    _kill_tween()
    label.visible_ratio = 1.0
    _on_typing_done()


func _start_typing() -> void:
    _kill_tween()
    is_typing = true
    var duration := maxf(label.text.length() / CHARS_PER_SECOND, 0.2)
    _tween = create_tween()
    _tween.tween_property(label, "visible_ratio", 1.0, duration)
    _tween.finished.connect(_on_typing_done)


func _on_typing_done() -> void:
    is_typing = false
    text_finished.emit()


func _kill_tween() -> void:
    if _tween != null and _tween.is_valid():
        _tween.kill()
