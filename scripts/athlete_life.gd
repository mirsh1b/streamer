extends RefCounted
const Dates = preload("res://scripts/career_dates.gd")

# Simulated sports calendar; never claims to describe a real athlete's private schedule.
const DATA := {
	"npc_900151":{"sport":"FOOTBALL","days":[2,6],"start":1140,"end":1320,"training_start":480,"training_end":750,"quota":1,"week":3,"chance":38},
	"npc_900152":{"sport":"FOOTBALL","days":[1,5],"start":1200,"end":1380,"training_start":540,"training_end":810,"quota":1,"week":3,"chance":32},
	"npc_900153":{"sport":"FOOTBALL","days":[3,6],"start":1110,"end":1410,"training_start":540,"training_end":780,"quota":3,"week":8,"chance":74},
	"npc_900154":{"sport":"BASKETBALL","days":[0,2,4],"start":1170,"end":1410,"training_start":600,"training_end":900,"quota":2,"week":4,"chance":38}
}
static func is_athlete(p: Dictionary) -> bool:
	return DATA.has(str(p.get("id","")))
static func config(p: Dictionary) -> Dictionary:
	return DATA.get(str(p.get("id","")),{})
static func roll(p: Dictionary,day: int,salt: String) -> int:
	return posmod(("%s/%d/%s"%[p.get("id",""),day,salt]).hash(),100)
static func day_kind(p: Dictionary,day: int) -> String:
	var d := config(p)
	if d.is_empty(): return ""
	var weekday := Dates.weekday(day)
	if weekday in d["days"]: return "SPORT MATCH"
	if posmod(weekday-1,7) in d["days"]: return "SPORT RECOVERY"
	if roll(p,day,"travel")<12: return "SPORT TRAVEL"
	if roll(p,day,"media")<10: return "SPORT MEDIA"
	return "SPORT TRAINING"
static func window(p: Dictionary,day: int) -> Vector2i:
	var d := config(p)
	if d.is_empty(): return Vector2i.ZERO
	var kind := day_kind(p,day)
	if kind in ["SPORT MATCH","SPORT TRAVEL"]: return Vector2i.ZERO
	var shift := (roll(p,day,"window")%5-2)*15
	var start := int(d["start"])+shift
	if kind=="SPORT MEDIA": start+=45
	if kind=="SPORT RECOVERY": start+=30
	var stop := mini(1430,int(d["end"])+shift)
	if stop-start<90: return Vector2i.ZERO
	return Vector2i(start,stop-45)
static func daily_limit(p: Dictionary,day: int) -> int:
	var d := config(p)
	if d.is_empty() or window(p,day)==Vector2i.ZERO: return 0
	if roll(p,day,"cs-interest")>=int(d["chance"]): return 0
	return 1+roll(p,day,"cs-quota")%int(d["quota"])
static func weekly_limit(p: Dictionary) -> int:
	return int(config(p).get("week",0))
static func duty(p: Dictionary,day: int,minute: int) -> String:
	var d := config(p)
	if d.is_empty(): return ""
	var at := posmod(minute,1440)
	if at<420: return "SLEEPING"
	var kind := day_kind(p,day)
	if kind in ["SPORT MATCH","SPORT TRAVEL"]: return kind
	var w := window(p,day)
	if w!=Vector2i.ZERO and at>=w.x and at<w.y: return ""
	if at>=int(d["training_start"]) and at<int(d["training_end"]):
		return "SPORT RECOVERY" if kind=="SPORT RECOVERY" else "SPORT TRAINING"
	if kind=="SPORT MEDIA" and at>=900 and at<1140: return "SPORT MEDIA"
	if at>=int(d["end"]): return "SPORT RECOVERY"
	return "SPORT PERSONAL"
