extends CanvasLayer

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		var scene = get_tree().current_scene
		if scene and scene.has_method("_toggle_pause_menu"):
			scene._toggle_pause_menu()
			get_viewport().set_input_as_handled()
