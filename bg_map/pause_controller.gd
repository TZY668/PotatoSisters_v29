extends CanvasLayer

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_LEFT,KEY_RIGHT]:
		var arena=get_tree().current_scene
		if arena and arena.has_method("_tab") and arena.pause_layer.visible and arena.shop_panel.visible and not arena.pets_mode:
			var current:=2 if arena.deck_mode else 1 if arena.goods_mode else 0
			arena._tab([0,1,3][posmod(current+(1 if event.keycode==KEY_RIGHT else -1),3)])
			get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		var scene = get_tree().current_scene
		if scene and scene.has_method("_toggle_pause_menu"):
			scene._toggle_pause_menu()
			get_viewport().set_input_as_handled()
