"""Generate a disposable native-combat simulator; refuse stale source."""
from pathlib import Path
from hashlib import sha256
HERE=Path(__file__).resolve().parent
# The bridge mirrors exact round rules, not a second balance model.
SOURCE_SHA='65dce5b9cef14a31216ea3be2e8793b66bea2ee716d3449b28a8b979299993e9'
def patch_round(s: str)->str:
    if sha256(s.encode()).hexdigest()!=SOURCE_SHA: raise ValueError('Full reference match simulator changed; review round parity before running')
    start=s.index('\twhile winner == -1:',s.index('func play_round('))
    end=s.index('\tif winner == t_team and planted and reason == "ELIMINATION":',start)
    original=s[start:end]
    wrapper='''\tvar trace := PackedInt32Array()
	if native_round_enabled and power_cache_enabled and match_constants_enabled and round_terms_enabled:
		var old_rng := rng.state
		trace = NativeMatchKernel.combat_round(_native_round_input(ct_team,tactic,enemy_tactic,emergency),rng.get_instance_id())
		if trace.is_empty():
			rng.state=old_rng
			push_error("Native combat rejected valid inputs")
	if not trace.is_empty():
		winner=trace[0]
		reason=["ELIMINATION","DEFUSE","BOMB EXPLODED","TIME EXPIRED"][trace[1]]
		planted=bool(trace[2])
		clutch=[trace[3],trace[4]]
		_native_apply_trace(trace,events,deltas,alive,site)
	else:
'''
    s=s[:start]+wrapper+''.join('\t'+line if line.strip() else line for line in original.splitlines(True))+s[end:]
    s=s.replace('func _reset_match_constants() -> void:\n','func _reset_match_constants() -> void:\n\t_native_profiles.clear()\n\t_native_pairs.clear()\n',1)
    s=s.replace('\tvar round_kills: Array[int] = [0, 0]', '\tvar native_settled := native_settlement_enabled and not trace.is_empty()\n\tvar native_stats_offset := 6+trace[5]*6 if native_settled else 0\n\tvar round_kills: Array[int] = [0, 0]',1)
    s=s.replace('\t\t\td["multi"] = int(int(d["kills"]) >= 2)\n\t\t\td["kas"] = int(int(d["kills"]) > 0 or int(d["assists"]) > 0 or int(d["deaths"]) == 0 or bool(d["traded"]) or clutch[side] == i and winner == side)', '\t\t\tif not native_settled:\n\t\t\t\td["multi"] = int(int(d["kills"]) >= 2)\n\t\t\t\td["kas"] = int(int(d["kills"]) > 0 or int(d["assists"]) > 0 or int(d["deaths"]) == 0 or bool(d["traded"]) or clutch[side] == i and winner == side)',1)
    s=s.replace('\t\t\tp["money"] = mini(16000, int(p["money"]) + payout)', '\t\t\tif native_settled:\n\t\t\t\tpayout=trace[native_stats_offset+i*11+10]\n\t\t\telse:\n\t\t\t\tp["money"] = mini(16000, int(p["money"]) + payout)',1)
    s=s.replace('\tvar team_rifles: Array[int] = [0, 0]\n','\tvar team_rifles: Array[int] = [0, 0]\n\tvar native_buys := _native_buy_batch(plans,pistol,ct_team) if native_round_enabled else []\n',1)
    s=s.replace('var buy: Dictionary = _buy(i, plans[team_index], pistol, team_index == ct_team)','var buy: Dictionary = _buy(i, plans[team_index], pistol, team_index == ct_team) if native_buys.is_empty() else native_buys[i]',1)
    s=s.replace('\tvar board: Array = result["scoreboard"]\n\tfor side in range(2):\n\t\tif side == winner:', '\tvar board: Array = result["scoreboard"]\n\tvar post := _native_settle_numbers(winner,index,deltas,board) if native_settled else PackedFloat64Array()\n\tfor side in range(2):\n\t\tif post.size()==24:\n\t\t\tmorale[side]=post[side]\n\t\t\tloss_streak[side]=int(post[2+side])\n\t\telif side == winner:',1)
    s=s.replace('board[i]["rating"] = _rating(board[i], index + 1)','board[i]["rating"] = post[5+i*2] if post.size()==24 else _rating(board[i], index + 1)',1)
    s=s.replace('p["form"] = clampf(float(p["form"]) * 0.86','p["form"] = post[4+i*2] if post.size()==24 else clampf(float(p["form"]) * 0.86',1)
    return s+'\n'+(HERE/'round_bridge.gdpart').read_text()
