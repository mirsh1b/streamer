extends CanvasLayer
# Compatibility for old callers. The single FACEIT workspace owns all rows,
# filters and actions; this node never constructs a second browser.
func build(ui: Control) -> void:
	ui.call_deferred("_open_npc_parties")
	queue_free()
