extends Control
## Cutscene de introducao: uma sequencia de slides (imagem + texto).
## Clique, Espaco ou Enter avanca. O primeiro clique completa o texto que
## ainda esta sendo digitado; o seguinte vai para o proximo slide.

@export_file("*.tscn") var next_scene: String = "res://Scenes/GameScene.tscn"
@export_dir var images_folder: String = "res://Data/Slides/Images"

## Cada slide: [texto, nome do arquivo da imagem]. Edite aqui os textos.
const SLIDE_DEFS := [
    ["A conta de luz subiu. De novo.", "Slide1.jpg"],
    ["A população cansou de pagar caro por uma energia que mal chega.", "Slide2.jpg"],
    ["Pressionado, o governador renunciou.", "Slide3.jpg"],
    ["E os investidores começaram a olhar para outros estados.", "Slide4.jpg"],
    ["Sobrou para você.", "Slide5.jpg"],
    ["O estado precisa de energia, dinheiro, calma e natureza. Tudo ao mesmo tempo.", "Slide6.jpg"],
    ["Dinheiro: sem caixa, nada funciona.\nEnergia: sem rede, o estado para.\nSatisfação: sem o povo, não há governo.\nMeio ambiente: sem natureza, não há futuro.", "Slide7.jpg"],
    ["Se qualquer um deles chegar a zero, ou passar do limite, seu mandato acaba.", "Slide8.jpg"],
    ["Arraste a carta para a esquerda ou para a direita. Toda escolha tem um custo.", "Slide9.jpg"],
    ["Seu mandato começa agora.", "Slide10.jpg"],
]

var slides: Array[SlideData] = []
var _index: int = -1
var _busy: bool = false   # true durante a troca de slide (ignora cliques)
var _hint_tween: Tween

@onready var slide: Slide = $Slide
@onready var hint: Label = $HintLabel
@onready var start_button: Button = $StartButton
@onready var skip_button: Button = $SkipButton


func _ready() -> void:
    slide.modulate.a = 0.0
    hint.modulate.a = 0.0
    start_button.hide()
    start_button.pressed.connect(_go_to_game)
    skip_button.pressed.connect(_go_to_game)
    slide.text_finished.connect(_on_text_finished)
    _build_slides()
    await _show_slide(0)


func _build_slides() -> void:
    for def in SLIDE_DEFS:
        var data := SlideData.new()
        data.text = def[0]
        data.Img = images_folder.path_join(def[1])
        slides.append(data)


func _show_slide(i: int) -> void:
    _busy = true
    _hide_hint()
    start_button.hide()
    if _index >= 0:
        await _fade(0.0)
    _index = i
    slide.show_slide(slides[i])
    await _fade(1.0)
    _busy = false


func _fade(alpha: float) -> void:
    var tween := create_tween()
    tween.tween_property(slide, "modulate:a", alpha, 0.3)
    await tween.finished


func _unhandled_input(event: InputEvent) -> void:
    var pressed := false
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        pressed = true
    elif event.is_action_pressed("ui_accept"):
        pressed = true
    if pressed:
        get_viewport().set_input_as_handled()
        _advance()


func _advance() -> void:
    if _busy:
        return
    if slide.is_typing:
        slide.finish_typing()
        return
    if _index < slides.size() - 1:
        await _show_slide(_index + 1)
    # No ultimo slide quem avanca e o botao "Começar".


func _on_text_finished() -> void:
    if _index == slides.size() - 1:
        start_button.show()
        start_button.grab_focus()
    else:
        _show_hint()


func _show_hint() -> void:
    _hide_hint()
    hint.modulate.a = 1.0
    _hint_tween = create_tween().set_loops()
    _hint_tween.tween_property(hint, "modulate:a", 0.25, 0.8)
    _hint_tween.tween_property(hint, "modulate:a", 1.0, 0.8)


func _hide_hint() -> void:
    if _hint_tween != null and _hint_tween.is_valid():
        _hint_tween.kill()
    hint.modulate.a = 0.0


func _go_to_game() -> void:
    get_tree().change_scene_to_file(next_scene)
