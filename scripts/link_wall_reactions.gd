extends RefCounted

# Public gestures by actual LINK identities. Separate from hidden social
# bonds, no rewards, behavioral changes, new RNG calls or DM messages.
const Identity = preload("res://scripts/identity_link.gd")
const Friends = preload("res://scripts/link_public_friendships.gd")
const FIELD := "public_support_v1"
const LIMIT := 6
const WINDOW := 21

static func _dict(raw: Variant) -> Dictionary:
	return raw if raw is Dictionary else {}

static func _day(raw: Variant,today: int) -> bool:
	return (raw is int or raw is float) and is_finite(float(raw)) and floorf(float(raw))==float(raw) and float(raw)>=1 and float(raw)<=today

static func _published_pair(a: Dictionary,b: Dictionary,day: int) -> bool:
	var aid := str(a.get("id",""))
	var bid := str(b.get("id",""))
	# A retained publication alone is not proof of a current friendship.
	# Match the public friendship reader's reciprocal live-bond guard.
	if not Friends._mutual(a,b): return false
	var x := _dict(_dict(_dict(a.get(Identity.FIELD,{})).get(Friends.FIELD,{})).get(bid,{}))
	var y := _dict(_dict(_dict(b.get(Identity.FIELD,{})).get(Friends.FIELD,{})).get(aid,{}))
	return x.get("version")==1 and y.get("version")==1 and x.get("peer_uid")==Identity.uid_for(bid) and y.get("peer_uid")==Identity.uid_for(aid) and _day(x.get("day"),day) and x.get("day")==y.get("day")

# Only invoked from a friendly visit already accepted by the world engine.
# React to a retained recent public post, not to an inferred private event.
static func visit(author: Dictionary,recipient: Dictionary,day: int) -> void:
	var aid := str(author.get("id",""))
	var bid := str(recipient.get("id",""))
	if aid==bid or Identity.npc_author(bid,recipient).is_empty(): return
	var writer := Identity.npc_author(aid,author)
	if writer.is_empty() or not _published_pair(author,recipient,day): return
	var owner := _dict(recipient.get(Identity.FIELD,{}))
	for post in Identity.wall_rows(owner,day):
		if not _day(post.get("day"),day) or day-int(post["day"])>WINDOW: continue
		if post.is_read_only() or not post.get("kind") in ["TEAM","AWARD"]: continue
		var serial: Variant=post.get("serial")
		if not _day(serial,1000000000): continue
		var stored: Variant=post.get(FIELD,[])
		if not stored is Array or stored.is_read_only() or stored.size()>=LIMIT: continue
		if stored.any(func(row): return row is Dictionary and row.get("uid")==writer["link_uid"]): continue
		# A stable per-post choice; repeated visits cannot reroll this decision.
		if posmod((aid+"/wall-support/"+bid+"/"+str(int(serial))).hash(),3)==0: continue
		stored.append({"id":aid,"uid":writer["link_uid"],"name":writer["name"],"day":day,"kind":"CHEER" if post["kind"]=="AWARD" else "SUPPORT"})
		post[FIELD]=stored
		return

static func rows(post: Dictionary,owner_id: String,today: int) -> Array:
	var result: Array=[]
	var stored: Variant=post.get(FIELD,[])
	if not stored is Array or not _day(post.get("day"),today): return result
	var seen := {}
	for row in stored.slice(0,LIMIT):
		if not row is Dictionary: continue
		var id := str(row.get("id",""))
		var uid := Identity.uid_for(id)
		if id=="you" or id==owner_id or uid.is_empty() or uid!=row.get("uid") or seen.has(uid): continue
		if not Identity.valid_name(row.get("name")) or not _day(row.get("day"),today) or int(row["day"])<int(post["day"]): continue
		if not row.get("kind") in ["CHEER","SUPPORT"]: continue
		seen[uid]=true
		result.append(row)
	return result
