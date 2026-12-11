extends RefCounted

# A current selective grant is permission, not a received secret. Only an
# actual acknowledgement by the authorized viewer records historical evidence.
# Historical evidence never grants navigation, ownership, or a new disclosure.
const Connections = preload("res://scripts/link_faceit_connections.gd")
const Knowledge = preload("res://scripts/identity_knowledge.gd")
const Identity = preload("res://scripts/identity_link.gd")
const PREFIX := "link-disclosure:"

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _day(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or float(value)<1.0 or float(value)>2147483647.0 or floor(float(value))!=float(value): return 0
	return int(value)

static func _event(subject: String,uid: String) -> String:
	return PREFIX+JSON.stringify([subject,uid]).sha256_text()

# Check a specific explicit recipient grant, then the existing stage-5 gate.
# A public profile or old evidence is not sufficient. No name-based guessing.
static func current_grant(c: Dictionary,viewer: String,subject: String,slot: String,uid: String) -> bool:
	if viewer==subject or Identity.uid_for(viewer).is_empty() or Identity.uid_for(subject).is_empty() or not Knowledge.valid_text(uid) or not Knowledge.valid_text(slot): return false
	var recipient := Connections.recipient_uid(c,viewer)
	if recipient.is_empty(): return false
	var row: Dictionary={}
	var inventory := _dict(c.get("faceit_accounts"))
	if subject=="you":
		row=_dict(_dict(inventory.get("own")).get(slot))
		if row.get("owner")!="you" or row.get("account_uid")!=uid or not Connections.own_connected(c,slot): return false
	elif slot==subject:
		var people: Variant=c.get("faceit_players",[])
		if not people is Array: return false
		for raw in people:
			if raw is Dictionary and raw.get("id")==subject:
				if not row.is_empty(): return false
				row=raw
		if row.is_empty() or Connections.primary_uid(row)!=uid or row.get("link_faceit_private_uid")!=uid: return false
	else:
		if not slot.begins_with("npc_alt_"): return false
		row=_dict(_dict(inventory.get("npc")).get(slot))
		if row.get("id")!=slot or row.get("owner")!=subject or row.get("account_uid",slot)!=uid or row.get("link_private_uid")!=uid or row.get("link_consent_owner")!=subject: return false
	if _dict(row.get("link_disclosure")).get(recipient)!=uid: return false
	if subject=="you": return true
	return Connections.eligible(c,subject,slot,uid)

# Return only detached historical account UID -> first acknowledged day.
# No nickname, inventory row, current holder, access grant, or account slot.
# Read by the observer's private UI/decision code, never a public projection.
static func history(c: Dictionary,viewer: String,subject: String) -> Dictionary:
	var out: Dictionary={}
	var today := _day(c.get("day"))
	if viewer==subject or today==0: return out
	var rows := Knowledge.evidence(c,viewer,subject,"account_link")
	for event in rows:
		var row := _dict(rows[event])
		var uid: Variant=row.get("value")
		var day := _day(row.get("day"))
		if not event is String or not uid is String or not Knowledge.valid_text(uid) or event!=_event(subject,uid) or row.get("source")!="disclosure" or day==0 or day>today: continue
		out[uid]=day
	return out

# Shared human/NPC action. The caller must be the viewer actually reading
# the granted link. Never run this from a public projection or a world scan.
# Recheck consent at the action, even if a stale UI still shows the button.
static func acknowledge(c: Dictionary,viewer: String,subject: String,slot: String,uid: String) -> bool:
	var day := _day(c.get("day"))
	if day==0 or not current_grant(c,viewer,subject,slot,uid): return false
	var event := _event(subject,uid)
	var rows := Knowledge.evidence(c,viewer,subject,"account_link")
	if rows.has(event):
		var old := _dict(rows[event])
		var old_day := _day(old.get("day"))
		return old.get("value")==uid and old.get("source")=="disclosure" and old_day>0 and old_day<=day
	return Knowledge.observe(c,viewer,subject,"account_link",uid,"disclosure",event,day)

# Cheap check for obsolete queued rows while recipients are offline. This is
# not an authorization decision: actual reading still calls current_grant.
static func _notice_still_exists(c: Dictionary,subject: String,slot: String,uid: String,recipient: String) -> bool:
	var inventory := _dict(c.get("faceit_accounts"))
	var row: Dictionary={}
	if subject=="you":
		row=_dict(_dict(inventory.get("own")).get(slot))
		if row.get("owner")!="you" or row.get("account_uid")!=uid or row.get("link_private_uid")!=uid: return false
	elif slot==subject:
		var people: Variant=c.get("faceit_players",[])
		if not people is Array: return false
		for raw in people:
			if raw is Dictionary and raw.get("id")==subject:
				row=raw
				break
		if row.is_empty() or row.has("retired_day") or bool(row.get("faceit_no_account",false)) or Connections.primary_uid(row)!=uid or row.get("link_faceit_private_uid")!=uid: return false
	else:
		row=_dict(_dict(inventory.get("npc")).get(slot))
		if row.get("id")!=slot or row.get("owner")!=subject or row.get("account_uid",slot)!=uid or row.get("link_consent_owner")!=subject or row.get("link_private_uid")!=uid: return false
	return not bool(row.get("locked",false)) and not bool(row.get("darknet_contract",false)) and _dict(row.get("link_disclosure")).get(Identity.uid_for(recipient))==uid

# Only actual pending selective notices, never a scan of all characters.
# The existing LINK tick supplies availability and restrictions. Rotation
# avoids starving offline recipients, with bounded work per tick.
const NOTICE_BUDGET := 8

static func process_pending(c: Dictionary,now: int,read_status: Callable) -> bool:
	var raw: Variant=c.get(Connections.DISCLOSURE_PENDING)
	if c.is_read_only() or not raw is Dictionary or raw.is_read_only() or not read_status.is_valid() or now<0: return false
	var keys: Array=[]
	for key in raw:
		keys.append(key)
		if keys.size()>=NOTICE_BUDGET: break
	var changed := false
	for key in keys:
		var row := _dict(raw.get(key))
		var subject: Variant=row.get("subject")
		var slot: Variant=row.get("slot")
		var uid: Variant=row.get("uid")
		var recipient: Variant=row.get("recipient")
		var at: Variant=row.get("at")
		if not subject is String or not slot is String or not uid is String or not recipient is String or recipient=="you" or recipient==subject or Identity.uid_for(recipient).is_empty() or Identity.uid_for(subject).is_empty() or not Knowledge.valid_text(slot) or not Knowledge.valid_text(uid) or key!=JSON.stringify([subject,slot,uid,recipient]).sha256_text():
			raw.erase(key)
			changed=true
			continue
		if not (at is int or at is float) or not is_finite(float(at)) or float(at)<0.0 or float(at)>9007199254740991.0 or floor(float(at))!=float(at) or int(at)>now:
			raw.erase(key)
			changed=true
			continue
		if not _notice_still_exists(c,subject,slot,uid,recipient):
			raw.erase(key)
			changed=true
			continue
		var status := "WAIT" if int(at)==now else str(read_status.call(recipient,subject))
		if status=="WAIT":
			raw.erase(key)
			raw[key]=row
			continue
		# Invalid current permission or a malformed memory must never
		# manufacture knowledge. No retry on revoked access.
		if status=="READ": acknowledge(c,recipient,subject,slot,uid)
		raw.erase(key)
		changed=true
	if raw.is_empty(): c.erase(Connections.DISCLOSURE_PENDING)
	return changed
