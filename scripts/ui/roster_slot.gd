extends Button
class_name RosterSlot

var roster_index: int = -1
var game_manager: Node = null

func _get_drag_data(at_position: Vector2) -> Variant:
	if roster_index == -1:
		return null
		
	var preview = Button.new()
	preview.text = text
	preview.size = size
	preview.modulate.a = 0.5
	set_drag_preview(preview)
	
	return {
		"type": "roster_slot",
		"index": roster_index
	}

func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.get("type") == "roster_slot"

func _drop_data(at_position: Vector2, data: Variant) -> void:
	var from_idx = data.get("index")
	var to_idx = roster_index
	
	if game_manager and game_manager.has_method("_on_roster_reordered"):
		game_manager._on_roster_reordered(from_idx, to_idx)
