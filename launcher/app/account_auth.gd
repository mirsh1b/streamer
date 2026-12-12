extends RefCounted
const ROUNDS := 600000
const FILE := "launcher-accounts.dat"
const ACCOUNTS := ["artem666", "demon2"]

static func config_path() -> String:
	return "user://" + FILE if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join(FILE)

static func derive(password: String, salt: PackedByteArray) -> PackedByteArray:
	var crypto := Crypto.new()
	var key := password.to_utf8_buffer()
	var block := salt.duplicate()
	block.append_array(PackedByteArray([0,0,0,1]))
	var value := crypto.hmac_digest(HashingContext.HASH_SHA256,key,block)
	var digest := value.duplicate()
	for i in range(1, ROUNDS):
		value = crypto.hmac_digest(HashingContext.HASH_SHA256,key,value)
		for j in range(32): digest[j] = digest[j] ^ value[j]
	return digest

static func verify(account: String, password: String) -> bool:
	if not account in ACCOUNTS or password.is_empty() or password.length()>128: return false
	var path := config_path()
	var file := FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>8192: return false
	var config: Variant = JSON.parse_string(file.get_as_text())
	if not config is Dictionary or config.get("version")!=1 or not config.get("accounts") is Dictionary: return false
	var entry: Variant = config["accounts"].get(account)
	if not entry is Dictionary: return false
	var salt := str(entry.get("salt","")).hex_decode()
	var expected := str(entry.get("verifier","")).hex_decode()
	if salt.size()!=32 or expected.size()!=32: return false
	var actual := derive(password,salt)
	return Crypto.new().constant_time_compare(actual,expected)
