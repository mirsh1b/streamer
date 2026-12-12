extends RefCounted

# Original, cached by ui_visuals.gd. Large shapes remain readable in compact
# header slots; no text, external textures, input targets or gameplay state.
static func motif(kind: String) -> String:
	match kind:
		"AIM":
			return '<circle cx="340" cy="90" r="58"/><circle cx="340" cy="90" r="35" stroke-opacity=".5"/><circle cx="340" cy="90" r="10"/><path d="M340 18v38m0 68v38M268 90h38m68 0h38"/><circle cx="340" cy="90" r="3" fill="currentColor"/>'
		"UTILITY":
			return '<path d="M258 39h164v105H258zM290 39v50h67v55M422 70h-65M258 114h32" stroke-opacity=".5"/><path d="M274 133Q311 11 391 83" stroke-dasharray="6 7"/><circle cx="391" cy="83" r="21" fill="currentColor" fill-opacity=".13"/><circle cx="391" cy="83" r="9"/><circle cx="274" cy="133" r="5" fill="currentColor"/>'
		"MOVEMENT":
			return '<path d="M249 139l60-82 40 39 62-65M262 150l60-82 40 39 62-65" stroke-opacity=".25"/><path d="M250 129l59-82 40 39 66-65m-29 0h29v29"/><circle cx="309" cy="47" r="7" fill="currentColor"/><circle cx="349" cy="86" r="7" fill="currentColor"/>'
		"GAME SENSE":
			return '<path d="M340 21a69 69 0 1 0 69 69"/><circle cx="340" cy="90" r="45" stroke-opacity=".35"/><circle cx="340" cy="90" r="21" stroke-opacity=".35"/><path d="M269 90h142M340 19v142" stroke-opacity=".35"/><path d="M340 90l64-45-28 68z" fill="currentColor" fill-opacity=".18"/><circle cx="389" cy="58" r="6" fill="currentColor"/><circle cx="317" cy="115" r="5" fill="currentColor"/>'
		"CLUTCH":
			return '<path d="M340 18l59 34v68l-59 35-59-35V52z" fill="currentColor" fill-opacity=".06"/><circle cx="340" cy="85" r="36"/><path d="M340 61v25l20 12M330 38h20M340 121v10"/><path d="M260 58l-13 12 13 12m160 16 13 12-13 12" stroke-opacity=".5"/>'
		"TEAM PLAY":
			return '<path d="M340 42l-58 73m58-73 58 73m-116 0h116M340 42v92" stroke-opacity=".5"/><g fill="#10212d"><circle cx="340" cy="42" r="19"/><circle cx="282" cy="115" r="18"/><circle cx="398" cy="115" r="18"/><circle cx="340" cy="134" r="15"/></g><path d="M330 42h20m-10-10v20M272 115h20m96 0h20M333 134h14"/>'
		"PROFILE":
			return '<rect x="263" y="27" width="155" height="126" rx="12" fill="currentColor" fill-opacity=".06"/><circle cx="315" cy="70" r="23"/><path d="M278 129c0-38 74-38 74 0M370 58h30m-30 15h22m-22 26h30m-30 15h18"/><path d="M273 19h26m83 142h26" stroke-opacity=".5"/>'
		"CALENDAR":
			return '<rect x="267" y="34" width="146" height="119" rx="10"/><path d="M267 65h146m-110-43v26m74-26v26M303 65v88m37-88v88m37-88v88M267 94h146m-146 29h146" stroke-opacity=".65"/><rect x="343" y="97" width="31" height="23" rx="3" fill="currentColor" fill-opacity=".6"/>'
		"CAREER":
			return '<path d="M263 139h154M279 139v-28h31v-29h31V54h31V27h32" stroke-width="4"/><path d="M263 110l42-31 31 9 67-64m-27 0h27v27" stroke-opacity=".55"/><circle cx="279" cy="111" r="4" fill="currentColor"/>'
		"ROSTER":
			return '<g fill="currentColor" fill-opacity=".09"><rect x="264" y="40" width="44" height="84" rx="5"/><rect x="316" y="24" width="48" height="120" rx="5"/><rect x="372" y="40" width="44" height="84" rx="5"/></g><circle cx="286" cy="66" r="8"/><circle cx="340" cy="57" r="12"/><circle cx="394" cy="66" r="8"/><path d="M274 88h24m-26 15h28M324 87h32m-32 19h32m-24 18h16M382 88h24m-26 15h28"/>'
		"SCENE", "CLUBS":
			return '<circle cx="340" cy="90" r="66"/><ellipse cx="340" cy="90" rx="32" ry="66" stroke-opacity=".5"/><path d="M274 90h132M286 54h108M286 126h108" stroke-opacity=".5"/><path d="M297 55l43 35 44-27m-44 27 24 40"/><g fill="currentColor"><circle cx="297" cy="55" r="6"/><circle cx="340" cy="90" r="6"/><circle cx="384" cy="63" r="6"/><circle cx="364" cy="130" r="6"/></g>'
		"TOURNAMENTS":
			return '<path d="M259 38h31v40h37m-68 60h31V98h37m-68-10h68M327 78v20h39m0-45v70m0-35h47"/><g fill="currentColor" fill-opacity=".12"><rect x="248" y="29" width="22" height="18" rx="2"/><rect x="248" y="79" width="22" height="18" rx="2"/><rect x="248" y="129" width="22" height="18" rx="2"/><rect x="401" y="72" width="29" height="32" rx="3"/></g>'
		"AWARDS":
			return '<path d="M308 24h64v43c0 25-13 39-32 39s-32-14-32-39zM308 39h-28v15q0 34 31 34m61-49h28v15q0 34-31 34M340 106v29m-35 12h70m-60-12h50"/><path d="M340 40l6 13 14 2-10 10 3 14-13-7-13 7 3-14-10-10 14-2z" fill="currentColor" fill-opacity=".3"/>'
		"INBOX":
			return '<rect x="264" y="48" width="152" height="101" rx="8"/><path d="M267 51l73 57 73-57M267 146l52-49m94 49-52-49"/><circle cx="413" cy="42" r="15" fill="#172638"/><circle cx="413" cy="42" r="6" fill="currentColor"/>'
		"SOCIAL", "LINK":
			return '<path d="M258 31h114a9 9 0 0 1 9 9v49a9 9 0 0 1-9 9h-57l-28 23V98h-29a9 9 0 0 1-9-9V40a9 9 0 0 1 9-9z" fill="currentColor" fill-opacity=".08"/><path d="M386 69h28a9 9 0 0 1 9 9v47a9 9 0 0 1-9 9h-17v19l-23-19h-44a9 9 0 0 1-9-9v-13"/><path d="M274 54h82m-82 19h58"/>'
		"NEWS":
			return '<rect x="270" y="26" width="140" height="127" rx="8"/><rect x="282" y="41" width="116" height="28" rx="3" fill="currentColor" fill-opacity=".13"/><path d="M286 53h104M282 85h48v43h-48zM343 87h55m-55 13h55m-55 13h43m-43 13h55M282 138h116"/>'
		"STATS", "PRO_STATS":
			return '<path d="M264 28v124h151M284 124l30-36 35 12 53-56m-23 0h23v23"/><g fill="currentColor" fill-opacity=".17"><rect x="281" y="118" width="22" height="34"/><rect x="315" y="89" width="22" height="63"/><rect x="349" y="101" width="22" height="51"/><rect x="383" y="52" width="22" height="100"/></g>'
		"LADDER", "FACEIT_SEASON":
			return '<g fill="currentColor" fill-opacity=".10"><rect x="260" y="95" width="50" height="51" rx="4"/><rect x="315" y="55" width="50" height="91" rx="4"/><rect x="370" y="112" width="50" height="34" rx="4"/></g><path d="M322 26l18-11 18 11-7 19h-22z" fill="currentColor" fill-opacity=".4"/><path d="M275 111h20m-20 12h20m-20 12h20M331 73h18m-9 0v48m-10 0h20M385 128h20"/>'
		"ACADEMY":
			return '<path d="M259 65l81-36 81 36-81 36z" fill="currentColor" fill-opacity=".12"/><path d="M281 78v32q59 40 118 0V78M421 65v50"/><path d="M290 146h100M305 135h70" stroke-opacity=".5"/><path d="M332 55l8-8 8 8m-8-8v22"/>'
		"SCOUTING":
			return '<circle cx="340" cy="90" r="63"/><circle cx="340" cy="90" r="43" stroke-opacity=".4"/><circle cx="340" cy="90" r="22" stroke-opacity=".4"/><path d="M340 27v126M277 90h126" stroke-opacity=".35"/><path d="M340 90l49-39 14 39z" fill="currentColor" fill-opacity=".18"/><circle cx="371" cy="66" r="5" fill="currentColor"/><circle cx="312" cy="119" r="6" fill="currentColor"/>'
		"FINANCE":
			return '<path d="M262 143h158M280 142V90h24v52m22 0V65h24v77m22 0V37h24v105" fill="currentColor" fill-opacity=".12"/><path d="M277 68l51-26 34 8 39-28m-22 0h22v22"/><circle cx="290" cy="43" r="18" stroke-opacity=".5"/>'
		"PRO_LIVE":
			return '<rect x="260" y="35" width="160" height="110" rx="8"/><path d="M280 92h25l12-24 19 47 17-28h47"/><circle cx="400" cy="50" r="6" fill="currentColor"/>'
		"CS_UPDATES":
			return '<path d="M275 32h130v116H275zM291 58h98M291 79h98M291 100h54M291 121h68"/><path d="M364 110l12 12 23-26" stroke-width="5"/>'
		"MENU":
			return '<path d="M277 47h126M277 90h126M277 133h126"/><circle cx="310" cy="47" r="12" fill="#172638"/><circle cx="372" cy="90" r="12" fill="#172638"/><circle cx="330" cy="133" r="12" fill="#172638"/>'
		"MARKET", "SKINS":
			return '<path d="M274 43l66-24 66 24v87l-66 31-66-31zM274 43l66 36 66-36m-66 36v82M305 32l66 36"/><path d="M356 103l34-16v24l-34 16z" fill="currentColor" fill-opacity=".25"/>'
		"FACEIT":
			return '<path d="M276 138l54-116h52l-38 55h64l-75 61h-57z" fill="currentColor" fill-opacity=".22"/><path d="M276 138h57l75-61h-64l38-55h-52z"/><path d="M257 155h155" stroke-opacity=".5"/>'
		"DARKNET":
			return '<rect x="258" y="29" width="164" height="123" rx="8"/><path d="M258 53h164M278 71l23 20-23 20m34 0h40M271 41h5m8 0h5m8 0h5"/><path d="M369 72h34m-34 13h34m-34 13h22" stroke-opacity=".45"/>'
		"LIVE":
			return '<rect x="260" y="33" width="160" height="114" rx="10"/><circle cx="340" cy="90" r="31"/><path d="M330 72l26 18-26 18z" fill="currentColor" fill-opacity=".5"/><circle cx="402" cy="47" r="5" fill="currentColor"/><path d="M275 133h130" stroke-opacity=".4"/>'
		"TRAINING", "CYBERSHOKE":
			return '<rect x="271" y="25" width="138" height="130" rx="8"/><path d="M285 91h22l14-30 19 58 17-28h38" stroke-width="4"/><path d="M287 44h106M287 136h106" stroke-opacity=".35"/><circle cx="340" cy="90" r="47" stroke-opacity=".2"/>'
		"OVERVIEW":
			return '<rect x="260" y="28" width="160" height="124" rx="9"/><path d="M260 58h160M307 58v94" stroke-opacity=".5"/><rect x="318" y="72" width="89" height="25" rx="3" fill="currentColor" fill-opacity=".13"/><path d="M272 73h23m-23 16h23m-23 16h23m23 33 19-17 19 8 34-22"/><circle cx="276" cy="43" r="3" fill="currentColor"/>'
		_:
			return '<path d="M340 22l63 36v64l-63 36-63-36V58zM340 45l42 24v42l-42 24-42-24V69zM340 66v48m-24-24h48"/>'

static func svg(kind: String, hex: String) -> String:
	var grid := ""
	for x in range(216,481,24): grid += "M%d 0v180" % x
	for y in range(12,180,24): grid += "M204 %dh276" % y
	var image := '<svg xmlns="http://www.w3.org/2000/svg" width="480" height="180" viewBox="0 0 480 180"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="0"><stop stop-color="#101924"/><stop offset="1" stop-color="#%s" stop-opacity=".22"/></linearGradient></defs><rect width="480" height="180" rx="10" fill="#0c1420"/><rect width="480" height="180" rx="10" fill="url(#g)"/><path d="%s" fill="none" stroke="#%s" stroke-opacity=".10"/><path d="M0 180h145l80-180h-24z" fill="#%s" fill-opacity=".07"/><path d="M0 158h126l16-16h38M0 22h91l12 12h59M208 0l-80 180M223 0l-80 180" fill="none" stroke="#%s" stroke-opacity=".31"/><path d="M238 22V10h12m190 0h12v12m0 136v12h-12m-190 0h-12v-12" fill="none" stroke="#%s" stroke-opacity=".48" stroke-width="2"/><g color="#%s" stroke="#%s" fill="none" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % [hex,grid,hex,hex,hex,hex,hex,hex,motif(kind)]
	return image.replace("currentColor","#"+hex)

# Compact training tiles are rendered as a centered icon, not a squeezed wide
# header. Thicker strokes survive 25px tall cards at standard interface scale.
static func compact_svg(kind: String, hex: String) -> String:
	var image := '<svg xmlns="http://www.w3.org/2000/svg" width="240" height="180" viewBox="220 0 240 180"><rect x="220" width="240" height="180" rx="12" fill="#182636"/><rect x="220" width="240" height="180" rx="12" fill="#%s" fill-opacity=".12"/><path d="M237 22V10h12m190 0h12v12m0 136v12h-12m-190 0h-12v-12" fill="none" stroke="#%s" stroke-opacity=".5" stroke-width="3"/><g color="#%s" stroke="#%s" fill="none" stroke-width="6" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % [hex,hex,hex,hex,motif(kind)]
	return image.replace("currentColor","#"+hex)
