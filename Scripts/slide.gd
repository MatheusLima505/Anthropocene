class_name Slide
extends Control
## Mostra a imagem de um slide e o texto com efeito de maquina de escrever.
## Quando o slide pede (icon_focus >= 0), mostra tambem a fileira com os 4 icones.

signal text_finished

const CHARS_PER_SECOND := 40.0

# Ordem dos icones: dinheiro, energia, satisfacao, meio ambiente.
const ICON_PATHS := [
    "res://Assets/iconoir--money-square-solid.svg",
    "res://Assets/bi--lightning-charge-fill.svg",
    "res://Assets/eva--people-fill.svg",
    "res://Assets/material-symbols--nature.svg",
]
# Mesmas cores das barras da GameScene.
const ICON_COLORS := [
    Color(0.35, 0.85, 0.45),
    Color(0.95, 0.8, 0.3),
    Color(0.95, 0.45, 0.65),
    Color(0.3, 0.75, 0.8),
]
const ICON_ALPHA_ACTIVE := 1.0    # icone do recurso que esta sendo explicado
const ICON_ALPHA_DONE := 0.45     # recursos que ja foram explicados
const ICON_ALPHA_WAITING := 0.12  # recursos que ainda nao chegaram

var is_typing: bool = false
var _tween: Tween
var _icon_tween: Tween

@onready var image: TextureRect = $Image
@onready var label: Label = $TextLabel
@onready var icons: HBoxContainer = $Icons


func _ready() -> void:
    for i in ICON_PATHS.size():
        var rect := icons.get_child(i) as TextureRect
        if ResourceLoader.exists(ICON_PATHS[i]):
            rect.texture = load(ICON_PATHS[i])
        else:
            push_warning("Slide: icone nao encontrado: " + ICON_PATHS[i])
        rect.pivot_offset = rect.custom_minimum_size / 2.0
        rect.modulate = _icon_color(i, ICON_ALPHA_WAITING)


func show_slide(data: SlideData) -> void:
    if data.Img != "" and ResourceLoader.exists(data.Img):
        image.texture = load(data.Img)
    else:
        if data.Img != "":
            push_warning("Slide: imagem nao encontrada: " + data.Img)
        image.texture = null
    var had_icons := icons.visible
    icons.visible = data.icon_focus >= 0
    if icons.visible:
        # Se os icones ja estavam na tela, so troca o brilho (animado).
        _apply_icon_focus(data.icon_focus, had_icons)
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


func _icon_color(i: int, alpha: float) -> Color:
    var c: Color = ICON_COLORS[i]
    c.a = alpha
    return c


func _apply_icon_focus(focus: int, animated: bool) -> void:
    if _icon_tween != null and _icon_tween.is_valid():
        _icon_tween.kill()
    if animated:
        _icon_tween = create_tween().set_parallel(true)
    for i in ICON_PATHS.size():
        var rect := icons.get_child(i) as TextureRect
        var alpha := ICON_ALPHA_WAITING
        if i == focus:
            alpha = ICON_ALPHA_ACTIVE
        elif i < focus:
            alpha = ICON_ALPHA_DONE
        var target_color := _icon_color(i, alpha)
        var target_scale := Vector2.ONE * (1.15 if i == focus else 1.0)
        if animated:
            _icon_tween.tween_property(rect, "modulate", target_color, 0.35)
            _icon_tween.tween_property(rect, "scale", target_scale, 0.35)
        else:
            rect.modulate = target_color
            rect.scale = target_scale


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
