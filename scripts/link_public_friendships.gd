extends RefCounted

# A separate publication choice, not a second friendship simulation.
# Both physical NPCs must opt in during an actual friendly social visit.
const Identity = preload("res://scripts/identity_link.gd")
const FIELD := "public_friendships_v1"
const LIMIT := 12
const ARCHIVE := "public_friendship_archive_v1"
const ARCHIVE_LIMIT := 12

static func _dict(raw: Variant) -> Dictionary:
	return raw if raw is Dictionary else {}

static func _saved(a: Dictionary,b: Dictionary) -> Dictionary:
	return _dict(_dict(a.get("career_life",{})).get("social_bonds",{}).get(str(b.get("id","")),{}))

static func _mutual(a: Dictionary,b: Dictionary) -> bool:
	var x := _saved(a,b)
	var y := _saved(b,a)
	return x.get("status")=="FRIEND" and y.get("status")=="FRIEND"

static func _public(person: Dictionary) -> Dictionary:
	return _dict(_dict(person.get(Identity.FIELD,{})).get(FIELD,{}))

static func _valid_day(raw: Variant,today: int) -> bool:
	return (raw is int or raw is float) and is_finite(float(raw)) and floorf(float(raw))==float(raw) and float(raw)>=1 and float(raw)<=today

static func consider(a: Dictionary,b: Dictionary,day: int) -> void:
	if day<1 or a.get("id")==b.get("id") or not _mutual(a,b): return
	var aid := str(a.get("id",""))
	var bid := str(b.get("id",""))
	if Identity.npc_author(aid,a).is_empty() or Identity.npc_author(bid,b).is_empty(): return
	var x := _saved(a,b)
	var y := _saved(b,a)
	# Legacy seeded club familiarity is not a dated established friendship.
	var since: int=int(x.get("since",0))
	if since<=0 or since!=int(y.get("since",0)) or day-since<28: return
	if mini(int(x.get("trust",0)),int(y.get("trust",0)))<65 or maxi(int(x.get("tension",100)),int(y.get("tension",100)))>20: return
	var first := _public(a)
	var second := _public(b)
	if first.has(bid) or second.has(aid) or first.size()>=LIMIT or second.size()>=LIMIT: return
	# Independent stable choices by both authors; no gameplay RNG consumed.
	if posmod((aid+"/publish-friend/"+bid+"/"+str(day)).hash(),4)==0: return
	if posmod((bid+"/publish-friend/"+aid+"/"+str(day)).hash(),4)==0: return
	if not Identity.initialize_npc(a) or not Identity.initialize_npc(b): return
	var ao: Dictionary=a[Identity.FIELD]
	var bo: Dictionary=b[Identity.FIELD]
	if ao.is_read_only() or bo.is_read_only() or first.is_read_only() or second.is_read_only(): return
	first[bid]={"peer_uid":Identity.uid_for(bid),"day":day,"version":1}
	second[aid]={"peer_uid":Identity.uid_for(aid),"day":day,"version":1}
	ao[FIELD]=first
	bo[FIELD]=second

# Only an already mutually published connection can enter the public
# archive. Never publish why a friendship ended or the private bond score.
static func _remember_end(person: Dictionary,peer: Dictionary,start: int,day: int) -> void:
	var owner := _dict(person.get(Identity.FIELD,{}))
	if owner.is_empty() or owner.is_read_only(): return
	var peer_id := str(peer.get("id",""))
	var author := Identity.npc_identity(peer,peer_id)
	if author.is_empty(): return
	var rows: Variant=owner.get(ARCHIVE,[])
	if not rows is Array or rows.is_read_only(): return
	for row in rows:
		if row is Dictionary and row.get("peer")==peer_id and row.get("published")==start: return
	rows.push_front({"peer":peer_id,"peer_uid":author["link_uid"],"name":author["nickname"],"published":start,"ended":day})
	if rows.size()>ARCHIVE_LIMIT: rows.resize(ARCHIVE_LIMIT)
	owner[ARCHIVE]=rows

static func revoke(a: Dictionary,b: Dictionary,day: int=0) -> void:
	var first := _public(a)
	var second := _public(b)
	var aid := str(a.get("id",""))
	var bid := str(b.get("id",""))
	var x := _dict(first.get(bid,{}))
	var y := _dict(second.get(aid,{}))
	if x.get("version")==1 and y.get("version")==1 and x.get("peer_uid")==Identity.uid_for(bid) and y.get("peer_uid")==Identity.uid_for(aid) and _valid_day(x.get("day"),day) and x.get("day")==y.get("day"):
		_remember_end(a,b,int(x["day"]),day)
		_remember_end(b,a,int(x["day"]),day)
	if not first.is_read_only(): first.erase(bid)
	if not second.is_read_only(): second.erase(aid)

static func history(person: Dictionary,id: String,today: int) -> Array:
	var result: Array=[]
	if Identity.npc_identity(person,id).is_empty(): return result
	var raw: Variant=_dict(person.get(Identity.FIELD,{})).get(ARCHIVE,[])
	if not raw is Array: return result
	var seen := {}
	for row in raw.slice(0,ARCHIVE_LIMIT):
		if not row is Dictionary or not row.get("peer") is String: continue
		var peer: String=row["peer"]
		if peer==id or peer=="you" or Identity.uid_for(peer).is_empty() or row.get("peer_uid")!=Identity.uid_for(peer) or not Identity.valid_name(row.get("name")): continue
		if not _valid_day(row.get("published"),today) or not _valid_day(row.get("ended"),today) or int(row["ended"])<int(row["published"]): continue
		var key := peer+"/"+str(int(row["published"]))
		if seen.has(key): continue
		seen[key]=true
		result.append(row)
	return result

# Public read model: exact reciprocal publication, not inferred friendship.
# A stale one-sided link or ended underlying friendship fails closed.
static func rows(c: Dictionary,id: String) -> Array:
	var result: Array=[]
	if id=="you" or Identity.uid_for(id).is_empty(): return result
	var owner: Dictionary={}
	for raw in c.get("faceit_players",[]):
		if raw is Dictionary and raw.get("id")==id:
			owner=raw
			break
	if Identity.npc_author(id,owner).is_empty(): return result
	var links := _public(owner)
	if links.is_empty(): return result
	var today := int(c.get("day",1))
	for raw in c.get("faceit_players",[]):
		if not raw is Dictionary: continue
		var peer := str(raw.get("id",""))
		if peer==id or not links.has(peer): continue
		var author := Identity.npc_author(peer,raw)
		if author.is_empty() or not _mutual(owner,raw): continue
		var a := _dict(links[peer])
		var b := _dict(_public(raw).get(id,{}))
		if a.get("version")!=1 or b.get("version")!=1 or a.get("peer_uid")!=Identity.uid_for(peer) or b.get("peer_uid")!=Identity.uid_for(id): continue
		if not _valid_day(a.get("day"),today) or a.get("day")!=b.get("day"): continue
		result.append({"id":peer,"name":author["name"],"day":int(a["day"])})
		if result.size()>=LIMIT: break
	result.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["day"])>int(b["day"]) if a["day"]!=b["day"] else str(a["id"])<str(b["id"]))
	return result
