class_name GameFinished
extends Panel
## Tela de "mandato concluido": aparece quando o jogador passa por todas as cartas.
## Nao decide nada: so avisa com restart_pressed e menu_pressed.

signal restart_pressed
signal menu_pressed

const STAT_LABELS := {
    "dinheiro": "Dinheiro",
    "energia": "Energia",
    "satisfacao": "Satisfação",
    "ambiente": "Meio ambiente",
}

@onready var summary_label: Label = $VBox/SummaryLabel
@onready var restart_button: Button = $VBox/RestartButton
@onready var back_button: Button = $VBox/BackButton


func _ready() -> void:
    restart_button.pressed.connect(func(): restart_pressed.emit())
    back_button.pressed.connect(func(): menu_pressed.emit())


## Monta o resumo e mostra a tela.
func show_result(years: int, stats: Dictionary) -> void:
    var lines := PackedStringArray()
    lines.append("Você chegou ao fim do mandato sem deixar o estado colapsar.")
    lines.append("")
    lines.append("Tempo de governo: %d anos" % years)
    lines.append("")
    for key in STAT_LABELS:
        var value: float = stats[key]
        lines.append("%s: %d%%" % [STAT_LABELS[key], roundi(value * 100.0)])
    summary_label.text = "\n".join(lines)
    show()
    restart_button.grab_focus()
