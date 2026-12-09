extends SceneTree
const P = preload("res://scripts/social_message_policy.gd")
func _initialize() -> void:
	var offline := 0
	var busy := 0
	for hour in range(1000):
		var now := hour*60
		offline += int(P.allow_reply("deko","OFFLINE",now,[],{}))
		busy += int(P.allow_reply("deko","AT WORK",now,[],{}))
		assert(not P.allow_reply("deko","SLEEPING",now,[],{}))
		assert(not P.allow_reply("deko","IN MATCH",now,[],{}))
		assert(P.allow_reply("deko","ONLINE",now,[],{}))
		assert(not P.allow_reply("deko","OFFLINE",now,[{"source":"DIRECT","reply":{"ru":"x"},"minute":now}],{}))
	assert(offline>40 and offline<130 and busy>70 and busy<180)
	var h: Array = []
	var bond := {"trust":90,"tension":0}
	var removed := false
	for i in range(12):
		var n := P.recent_count(h,100)
		assert(n==i)
		if i>=4:
			assert(not P.allow_reply("deko","ONLINE",100,h,bond))
		removed = P.penalize_spam(bond,n,25,true,true)
		h.push_front({"source":"PLAYER","minute":100})
		if removed:
			print("Spam removal at message ",i+1,"; trust ",bond["trust"],"; tension ",bond["tension"])
			break
	assert(removed)
	var s := {"friends":["deko"],"invites":["deko"],"friend_links":{"deko":{}},"invite_expiry":{"deko":1},"requeue_offers":{"deko":1},"requeue_until":{"deko":1000},"party_cooldown":{},"friend_requests":{},"friend_cooldown":{}}
	P.end_friendship(s,"deko",100,bond)
	assert(s["friends"].is_empty() and s["invites"].is_empty() and s["requeue_until"].is_empty())
	assert(s["friend_requests"]["deko"]["status"]=="FRIENDSHIP ENDED")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(bond))
	assert(not P.allow_reply("deko","ONLINE",101,[],restored))
	assert(P.allow_reply("deko","ONLINE",101+7*1440,[],restored))
	assert(P.recently_replied([{"source":"DIRECT","reply":{"ru":"x","en":"y"}}],{"ru":"x","en":"z"}))
	assert(not P.recently_replied([{"source":"DIRECT","reply":{"ru":"x","en":"y"}}],{"ru":"a","en":"b"}))
	print("PASS: offline ",offline,"/1000; busy ",busy,"/1000; sleeping and in match 0/1000; bounded anti-spam, deduplication, friendship removal and persisted silence")
	quit()
