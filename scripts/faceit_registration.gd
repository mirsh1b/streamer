extends RefCounted

const FEE := 100

static func wallet(c: Dictionary, owner: String = "you") -> Dictionary:
	if owner == "you":
		var player: Variant = c.get("pro_career", {})
		return player if player is Dictionary else {}
	var market: Variant = c.get("skin_market", {})
	if not market is Dictionary:
		return {}
	var records: Variant = market.get("npc", {})
	if not records is Dictionary:
		return {}
	var record: Variant = records.get(owner, {})
	return record if record is Dictionary else {}

static func can_pay(c: Dictionary, owner: String = "you") -> bool:
	var balance: Variant = wallet(c, owner).get("balance", 0)
	return (balance is int or balance is float) and is_finite(float(balance)) and float(balance) >= FEE

static func charge(c: Dictionary, accounts: Dictionary, owner: String = "you") -> bool:
	if not can_pay(c, owner):
		return false
	var funds := wallet(c, owner)
	funds["balance"] = funds["balance"] - FEE
	funds["faceit_registration_spent"] = int(funds.get("faceit_registration_spent", 0)) + FEE
	accounts["registration_income"] = int(accounts.get("registration_income", 0)) + FEE
	accounts["paid_registrations"] = int(accounts.get("paid_registrations", 0)) + 1
	return true
