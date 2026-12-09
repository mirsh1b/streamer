extends RefCounted

const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Roles = preload("res://scripts/role_system.gd")
const Art = preload("res://scripts/visual_assets.gd")
const GREEN := Color(0.76, 0.96, 0.28)
const WHITE := Color(0.91, 0.94, 0.97)
const MUTED := Color(0.60, 0.65, 0.71)
const RED := Color(0.96, 0.31, 0.34)

static func party(ui, card: Control) -> void:
	var state := Rules.social(ui.career)
	card.add_child(ui._label("PARTY  ·  %d / 5 PLAYERS" % (ui.party_ids.size()+1), 13, GREEN, true))
	var names := PackedStringArray([str(ui.career["player_name"]) + " (YOU)"])
	for id in ui.party_ids:
		var p := World.profile(ui.career, str(id))
		if not p.is_empty():
			names.append(str(p["name"]))
	card.add_child(ui._label("  /  ".join(names), 12, WHITE, false))
	var friends: Array = state["friends"]
	var row := HFlowContainer.new()
	card.add_child(row)
	for i in range(mini(4, friends.size())):
		var id: String = friends[i]
		var p := World.profile(ui.career, id)
		if p.is_empty():
			continue
		var toggle := CheckButton.new()
		toggle.text = str(p["name"])
		toggle.button_pressed = ui.party_ids.has(id)
		toggle.disabled = ui.match_busy or (ui.party_ids.size() >= World.PARTY_LIMIT and not toggle.button_pressed)
		toggle.toggled.connect(ui._toggle_party.bind(id))
		row.add_child(toggle)
	card.add_child(ui._button("FRIENDS & INVITATIONS (%d)" % state["invites"].size(), Callable(ui, "_show_page").bind("SOCIAL"), false))

static func season_summary(ui, card: Control) -> void:
	var s := Rules.sync_season(ui.career)
	var days_left := int(s["number"])*Rules.SEASON_DAYS-int(ui.career["day"])+1
	var gain := int(ui.career["elo"])-int(s["own_start"])
	card.add_child(ui._label("SEASON %02d  ·  %d DAYS LEFT" % [int(s["number"]), days_left], 12, GREEN, true))
	card.add_child(ui._label("Season ELO change: %+d" % gain, 12, WHITE, true))
	var target := Rules.next_elo(int(ui.career["elo"]))
	if target > int(ui.career["elo"]):
		card.add_child(ui._label("%d ELO to %s" % [target-int(ui.career["elo"]), Rules.label(target)], 12, MUTED, false))

static func social(ui) -> void:
	var state := Rules.social(ui.career)
	ui._add_page_header("FACEIT / SOCIAL", "Your competitive circle.", "Friends, invitations and five-player parties. All players are local NPCs.")
	var actions := HBoxContainer.new()
	ui.page_container.add_child(actions)
	actions.add_child(ui._button("BACK TO FACEIT", Callable(ui, "_show_page").bind("FACEIT"), false))
	actions.add_child(ui._button("FIND PLAYERS", Callable(ui, "_show_page").bind("LADDER"), true))
	var inbox: VBoxContainer = ui._card(ui.page_container, "INCOMING PARTY INVITES", "%d PENDING" % state["invites"].size(), 0)
	if state["invites"].is_empty():
		inbox.add_child(ui._label("No invitations. Friendly teammates may invite you after a match.", 12, MUTED, false))
	for id in state["invites"]:
		var p := World.profile(ui.career, str(id))
		if p.is_empty():
			continue
		var row := HBoxContainer.new()
		inbox.add_child(row)
		var name_label: Label = ui._label("%s wants to play again" % p["name"], 13, WHITE, true)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var accept: Button = ui._button("ACCEPT", Callable(ui, "_respond_invite").bind(str(id), true), true)
		accept.disabled = ui.match_busy
		row.add_child(accept)
		var decline: Button = ui._button("DECLINE", Callable(ui, "_respond_invite").bind(str(id), false), false)
		decline.disabled = ui.match_busy
		row.add_child(decline)
	var friends: VBoxContainer = ui._card(ui.page_container, "FRIENDS", "%d FRIENDS  /  %d PARTY MEMBERS" % [state["friends"].size(), ui.party_ids.size()+1], 0)
	if state["friends"].is_empty():
		friends.add_child(ui._label("Open a player profile to add a friend.", 12, MUTED, false))
	for id in state["friends"]:
		var p := World.profile(ui.career, str(id))
		if p.is_empty():
			continue
		var row := HBoxContainer.new()
		friends.add_child(row)
		var nickname: Button = ui._profile_button(str(id), "%s  ·  %s  ·  %d ELO" % [p["name"], Rules.label(int(p["elo"])), int(p["elo"])], 32)
		nickname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nickname)
		var joined: bool = ui.party_ids.has(id)
		var invite: Button = ui._button("REMOVE FROM PARTY" if joined else "INVITE TO PARTY", Callable(ui, "_toggle_party").bind(not joined, str(id)), not joined)
		invite.disabled = ui.match_busy or (not joined and ui.party_ids.size() >= World.PARTY_LIMIT)
		row.add_child(invite)
		var remove: Button = ui._button("UNFRIEND", Callable(ui, "_set_friend").bind(str(id), false), false)
		remove.disabled = ui.match_busy
		row.add_child(remove)
	var seasons: VBoxContainer = ui._card(ui.page_container, "SEASON ARCHIVE", "90 CAREER DAYS PER SEASON", 0)
	season_summary(ui, seasons)
	var s := Rules.sync_season(ui.career)
	for item in s["archive"]:
		seasons.add_child(ui._label("Season %d  ·  ELO %d  ·  %+d  ·  Rank #%d  ·  %d matches" % [int(item["number"]), int(item["elo"]), int(item["delta"]), int(item["rank"]), int(item["matches"])], 13, WHITE, false))

static func profile(ui) -> void:
	var id: String = ui.profile_id
	var p := World.profile(ui.career, id)
	ui.page_container.add_child(ui._button("BACK", Callable(ui, "_show_page").bind(ui.profile_return), false))
	if p.is_empty():
		ui.page_container.add_child(ui._label("Player not found.", 16, RED, true))
		return
	var elo := int(p["elo"])
	var recent := World.stats(p)
	var rank := 0
	for entry in World.ladder(ui.career):
		rank += 1
		if entry["id"] == id:
			break
	ui._add_page_header("FACEIT / PLAYER PROFILE", str(p["name"]), "EU  ·  %s  ·  Rank #%d" % [Rules.label(elo), rank])
	var portrait: VBoxContainer = ui._card(ui.page_container, "PLAYER IDENTITY", "MALE COMPETITOR / FACEIT", 0)
	var identity := HBoxContainer.new()
	portrait.add_child(identity)
	identity.add_child(Art.view(Art.avatar(id), Vector2(112, 112)))
	var info_column := VBoxContainer.new()
	info_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_child(info_column)
	info_column.add_child(ui._label(str(p["name"]), 28, WHITE, true))
	info_column.add_child(ui._label("%d ELO  ·  EU #%d  ·  %s" % [elo, rank, Rules.label(elo)], 16, GREEN, true))
	info_column.add_child(ui._label("Recent ADR: %s  ·  Rating: %s" % ["%.1f" % float(recent["adr"]) if float(recent["adr"]) >= 0 else "—", "%.2f" % float(recent["rating"]) if float(recent["rating"]) >= 0 else "—"], 13, MUTED, true))
	var cards := GridContainer.new()
	cards.columns = 4
	ui.page_container.add_child(cards)
	ui._add_stat_card(cards, "ELO", str(elo), Rules.label(elo))
	ui._add_stat_card(cards, "MATCHES", str(int(p["matches"])), "Career total")
	ui._add_stat_card(cards, "WIN RATE", "%.1f%%" % float(recent["winrate"]) if int(recent["count"])>0 else "—", "Last 20")
	ui._add_stat_card(cards, "K/D", "%.2f" % float(recent["kd"]) if int(recent["count"])>0 else "—", "Last 20")
	ui._add_stat_card(cards, "HEADSHOTS", "%.0f%%" % float(recent["hs"]) if int(recent["count"])>0 else "—", "Last 20")
	ui._add_stat_card(cards, "AVERAGE KILLS", "%.1f" % float(recent["avg_kills"]) if int(recent["count"])>0 else "—", "Last 20")
	ui._add_stat_card(cards, "SKILL", "%.0f" % float(p["skill"]), "Individual ability")
	ui._add_stat_card(cards, "SEASON ELO", "%+d" % Rules.season_gain(ui.career, p), "Current season gain")
	var info: VBoxContainer = ui._card(ui.page_container, "PLAYER DETAILS", "", 0)
	if id != "you":
		info.add_child(ui._label("Personality: %s  ·  Relationship: %+d" % [Rules.personality(id), int(Rules.social(ui.career)["relationships"].get(id,0))], 13, WHITE, true))
		var friend := Rules.is_friend(ui.career, id)
		var action: Button = ui._button("REMOVE FRIEND" if friend else "ADD FRIEND", Callable(ui, "_set_friend").bind(id, not friend), not friend)
		action.disabled = ui.match_busy
		info.add_child(action)
	else:
		season_summary(ui, info)
	role_card(ui, ui.page_container, p, id=="you")
	var history: Array = p.get("history", [])
	var log: VBoxContainer = ui._card(ui.page_container, "RECENT MATCHES", "LAST 20 TRACKED RESULTS", 0)
	for i in range(history.size()-1,-1,-1):
		var entry: Dictionary = history[i]
		log.add_child(ui._label("%s  ·  %d K / %d D  ·  %d HS" % ["WIN" if entry["won"] else "LOSS", int(entry["kills"]), int(entry["deaths"]), int(entry["headshots"])], 13, GREEN if entry["won"] else RED, true))

static func post_match(ui, parent: Control, result: Dictionary) -> void:
	var card: VBoxContainer = ui._card(parent, "POST MATCH", "TEAM CHAT / VOTING RESULTS", 0)
	for line in result.get("team_chat", []):
		card.add_child(ui._label(str(line), 13, MUTED, false))
	var lobby: Dictionary = result.get("lobby", {})
	for key in ["map_votes"]:
		var values: Dictionary = lobby.get(key, {})
		if not values.is_empty():
			var parts := PackedStringArray()
			for option in values:
				parts.append("%s %d" % [option, int(values[option])])
			card.add_child(ui._label("  ·  ".join(parts), 12, WHITE, false))
	if not lobby.is_empty():
		card.add_child(ui._button("REMATCH SAME TEN PLAYERS", Callable(ui, "_request_rematch"), true))
	card.add_child(ui._button("FRIENDS & INVITATIONS", Callable(ui, "_show_page").bind("SOCIAL"), false))

static func role_card(ui, parent: Control, p: Dictionary, editable: bool) -> void:
	Roles.init_profile(p)
	var card: VBoxContainer = ui._card(parent,"ROLE MASTERY","PREFERRED: %s · INDIVIDUAL PROFICIENCY" % p["preferred_role"],0)
	for role in Roles.ROLES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		card.add_child(row)
		var description: Label = ui._label("%s · %s" % [role,Roles.DESCRIPTIONS[role]],12,WHITE,true)
		description.custom_minimum_size.x = 275
		row.add_child(description)
		var bar: ProgressBar = ui._progress(Roles.skill(p,role),GREEN)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		row.add_child(ui._label("%.1f / 100  ·  %d games" % [Roles.skill(p,role),int(p["role_matches"].get(role,0))],12,MUTED,true))
		if editable:
			var choose: Button = ui._button("PREFERRED" if p["preferred_role"]==role else "SET ROLE",Callable(ui,"_set_preferred_role").bind(role),p["preferred_role"]==role)
			choose.disabled = ui.match_busy or p["preferred_role"]==role
			row.add_child(choose)
			var train: Button = ui._button("TRAIN +2.4",Callable(ui,"_train_role").bind(role),false)
			train.disabled = ui.match_busy or Roles.skill(p,role)>=100.0
			row.add_child(train)
