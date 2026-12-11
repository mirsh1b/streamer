extends SceneTree
const Layout = preload("res://scripts/faceit_monthly_layout.gd")

func _initialize() -> void:
	for width in [320.0,400.0,559.0,560.0,649.0,650.0,849.0,850.0,949.0,950.0,1149.0,1150.0,1239.0,1240.0,1370.0,1440.0,1920.0,2560.0]:
		var board:=Layout.board_width(width)
		var d:=Layout.columns(board)
		var required:=int(d["rank_width"])+int(d["name_width"])+int(d["elo_width"])+int(d["games_width"])+int(d["prize_width"])+16+28
		if d["role"]: required+=72
		if d["gap"]: required+=84
		if required>board:
			push_error("Column budget overflow at %s: %s > %s"%[width,required,board])
			quit(1)
			return
		if Layout.two_columns(width):
			assert(width-board-12.0>=450.0)
	assert(Layout.band(559.0)!=Layout.band(560.0))
	assert(Layout.band(1239.0)!=Layout.band(1240.0))
	assert(Layout.band(1370.0)!=Layout.band(1440.0))
	print("PASS monthly ladder layout width budgets (18 cases) and resize bands")
	quit()
