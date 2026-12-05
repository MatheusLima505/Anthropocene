extends TextureProgressBar

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func update_value(new: float) -> void:
	var tween = create_tween()
	tween.tween_property(self, "value", new, 0.5)
