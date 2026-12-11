extends RefCounted
# Use actual content width (scrollbar and page margins removed). Align
# breakpoints with main.gd's existing responsive reflow boundaries.
static func content_width(ui) -> float:
	if is_instance_valid(ui.page_scroll) and ui.page_scroll.size.x>100.0:
		return maxf(320.0,float(ui.page_scroll.size.x)-30.0)
	return maxf(320.0,float(ui.get_viewport_rect().size.x)-225.0)

static func two_columns(width: float) -> bool:
	return width>=1240.0

static func board_width(width: float) -> float:
	return floorf((width-12.0)*0.62) if two_columns(width) else width

static func columns(width: float) -> Dictionary:
	var compact:=width<560.0
	return {"compact":compact,"role":width>=650.0,"gap":width>=850.0,
		"rank_width":36 if compact else 44,
		"elo_width":50 if compact else 96,
		"games_width":58 if compact else 82,
		"prize_width":60 if compact else 76,
		"name_width":64 if compact else 100}

static func band(width: float) -> int:
	var result:=0
	var left:=board_width(width)
	var right:=width-left-12.0 if two_columns(width) else width
	for flag in [width>=650.0,width>=950.0,width>=1150.0,width>=1240.0,left>=560.0,left>=650.0,left>=850.0,right>=510.0,right>=560.0]:
		result=result*2+int(flag)
	return result
