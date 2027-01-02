class_name StoryData
extends RefCounted
## Story & Post-Boss Cutscene Script Repository.
## Provides varied, non-repetitive post-boss scenes with boss last words,
## class-flavored hero remarks, Bram's merchant banter, and dungeon epilogues
## that rotate on repeat kills so dialogue stays fresh.

static var _dialog_counter: int = 0

const BOSS_SCENES: Dictionary = {
	"boss_spider": {
		"title": "SILK & VENOM SEVERED",
		"color": Color(0.36, 0.98, 0.42, 1.0),
		"motif": "shard_emerald",
		"variants": [
			[
				{
					"speaker": "BROODMOTHER ARACHNA",
					"role": "Final Hiss",
					"text": "The clutch collapses in a hiss of emerald venom. Her crystal-tangled crown tumbles across the webbed stone.",
				},
				{
					"speaker": "BRAM THE PEDDLER",
					"role": "Peeking Past the Gate",
					"text": "Tell me that eight-legged nightmare is actually dead. Good—those Venom Emeralds fetch a fortune at the forge!",
					"accent": Color(1.0, 0.84, 0.40, 1.0),
				},
			],
			[
				{
					"speaker": "HERO",
					"role": "Wiping Venom from the Edge",
					"text": "Too many eyes, too many legs, and not nearly enough armor. The hollow is quiet again.",
				},
				{
					"speaker": "FIELD JOURNAL",
					"role": "Brood Hollow Note",
					"text": "The silk cocoons unravel in the warm draft from the north gate. Whatever drove the brood into a frenzy lies deeper still.",
					"accent": Color(0.55, 0.95, 0.72, 1.0),
				},
			],
		],
	},
	"boss_serpent": {
		"title": "STILL WATERS OF THE BASIN",
		"color": Color(0.24, 0.94, 0.78, 1.0),
		"motif": "shard_teal",
		"variants": [
			[
				{
					"speaker": "OPHIDIUS",
					"role": "Sunken Sovereign",
					"text": "The colossal serpent uncoils into the dark basin, its jade hood splitting to reveal a rune-etched seal beneath.",
				},
				{
					"speaker": "HERO",
					"role": "Catching Breath",
					"text": "Ancient temple carvings line the walls—Ophidius wasn't a monster born here. Someone chained it to guard this gate.",
					"accent": Color(0.58, 0.92, 1.0, 1.0),
				},
			],
			[
				{
					"speaker": "BRAM THE PEDDLER",
					"role": "Rolling Out His Rug",
					"text": "You actually wrestled a river-wyrm and kept your boots dry? Well, mostly dry. Let's trade before the tide comes back.",
					"accent": Color(1.0, 0.84, 0.40, 1.0),
				},
				{
					"speaker": "HERO",
					"role": "Pocketing Jade Scales",
					"text": "One less ambush waiting in the flooded halls. Onward.",
				},
			],
		],
	},
	"boss_skeleton": {
		"title": "OATH OF THE OSSUARY",
		"color": Color(0.52, 0.88, 1.0, 1.0),
		"motif": "shard_frost",
		"variants": [
			[
				{
					"speaker": "LORD MARROW",
					"role": "Fallen Knight",
					"text": "\"At last... a blade strong enough to break the frost-oath. Do not let the Altar claim you as it claimed us...\"",
				},
				{
					"speaker": "HERO",
					"role": "Saluting the Fallen",
					"text": "His greataxe clatters to the flags as the soulfire dims. Rest easy, knight—I'll finish what your order started.",
					"accent": Color(0.76, 0.92, 1.0, 1.0),
				},
			],
			[
				{
					"speaker": "LORD MARROW",
					"role": "Echo in the Bones",
					"text": "\"Strike true when you face the Void... hesitation is what cost me my crown.\"",
				},
				{
					"speaker": "HERO",
					"role": "Claiming Runed Bone",
					"text": "Even in undeath, the old guard still teaches a hard lesson. His glacial steel won't go to waste.",
				},
			],
		],
	},
	"boss_warden": {
		"title": "OBELISKS SILENCED",
		"color": Color(1.0, 0.48, 0.20, 1.0),
		"motif": "shard_ember",
		"variants": [
			[
				{
					"speaker": "THE PILLAR WARDEN",
					"role": "Sentinel of the Keep",
					"text": "The obsidian giant drops to one knee. Its furnace-visor flickers out and the shifting stone pillars grind to a halt.",
				},
				{
					"speaker": "HERO",
					"role": "Stepping Past the Pillars",
					"text": "Their strongest gatekeeper just fell. Whoever sits at the end of this keep knows we're coming now.",
					"accent": Color(1.0, 0.78, 0.42, 1.0),
				},
			],
			[
				{
					"speaker": "BRAM THE PEDDLER",
					"role": "Warming His Hands",
					"text": "Nothing like a freshly cooled obsidian juggernaut to heat up a drafty hallway. Mind if I chip off a shard or two?",
					"accent": Color(1.0, 0.84, 0.40, 1.0),
				},
				{
					"speaker": "HERO",
					"role": "Checking the Forge Spoils",
					"text": "Hands off the Ember Rubies, Bram. Those are going straight into my next blade.",
				},
			],
		],
	},
	"boss_frost_monarch": {
		"title": "THE THAW OF FROSTPEAK",
		"color": Color(0.46, 0.94, 1.0, 1.0),
		"motif": "shard_frost",
		"variants": [
			[
				{
					"speaker": "GLACIUS",
					"role": "The Frost Sovereign",
					"text": "\"My winter was eternal... how does a single mortal carry fire enough to crack the glacier?!\"",
				},
				{
					"speaker": "HERO",
					"role": "As the Ice Crown Shatters",
					"text": "Sunlight breaks through the canyon ceiling for the first time in years. Frostpeak belongs to the living again.",
					"accent": Color(0.72, 0.96, 1.0, 1.0),
				},
			],
			[
				{
					"speaker": "GLACIUS",
					"role": "Shattering Whisper",
					"text": "\"Cold... even I grow cold at last...\"",
				},
				{
					"speaker": "BRAM THE PEDDLER",
					"role": "Shivering by His Lantern",
					"text": "Bless you! My toes were about to turn into Glacial Sapphires. Let's pack up and head somewhere warmer!",
					"accent": Color(1.0, 0.84, 0.40, 1.0),
				},
			],
		],
	},
	"boss_forge_titan": {
		"title": "QUENCHING THE CRUCIBLE",
		"color": Color(1.0, 0.44, 0.14, 1.0),
		"motif": "shard_ember",
		"variants": [
			[
				{
					"speaker": "IGNIS",
					"role": "The Forge Titan",
					"text": "\"HAMMER BROKEN... ANVIL COLD... YOU HAVE EARNED THE FLAME OF THE DEEP!\"",
				},
				{
					"speaker": "HERO",
					"role": "Amid Golden Sparks",
					"text": "The volcanic roar settles into a steady forge-hum. The Crucible's obsidian and rubies are ours to shape.",
					"accent": Color(1.0, 0.82, 0.44, 1.0),
				},
			],
			[
				{
					"speaker": "HERO",
					"role": "Admiring the Fallen Hammer",
					"text": "If my cabin blacksmith sees the metal in this arena, he's never letting me leave the forge again.",
				},
				{
					"speaker": "BRAM THE PEDDLER",
					"role": "Wiping Soot Off His Hat",
					"text": "You just out-hammered a living volcano. Remind me never to haggle too hard with you.",
					"accent": Color(1.0, 0.84, 0.40, 1.0),
				},
			],
		],
	},
	"boss_briar_archon": {
		"title": "BLOOM OF THE LABYRINTH",
		"color": Color(0.36, 0.98, 0.48, 1.0),
		"motif": "shard_emerald",
		"variants": [
			[
				{
					"speaker": "SYLVARIS",
					"role": "The Briar Archon",
					"text": "\"The rot... lifts from my roots. Thank you, little thorn-breaker... let the canopy breathe again.\"",
				},
				{
					"speaker": "HERO",
					"role": "Under Silver Blossoms",
					"text": "Thorny vines pull back from the temple stone, opening the maze to clear golden light.",
					"accent": Color(0.68, 1.0, 0.72, 1.0),
				},
			],
			[
				{
					"speaker": "SYLVARIS",
					"role": "Rustling Leaves",
					"text": "\"Take the heartwood and emerald seed—carry the forest's strength wherever you tread.\"",
				},
				{
					"speaker": "HERO",
					"role": "Sheathing Weapon",
					"text": "Not every ancient guardian wanted a fight. Glad we could free this one.",
				},
			],
		],
	},
	"boss_void_reaper": {
		"title": "SCYTHE OF NOTHINGNESS BROKEN",
		"color": Color(0.76, 0.18, 1.0, 1.0),
		"motif": "shard_void",
		"variants": [
			[
				{
					"speaker": "MALAKOR",
					"role": "The Void Reaper",
					"text": "\"Impossible... steel cannot sever a rift-born—!\" His crescent scythe snaps in half as gravity snaps back to normal.",
				},
				{
					"speaker": "HERO",
					"role": "Steadying Stance",
					"text": "Turns out a well-placed strike severs rift-born just fine. And it leaves behind Astral Void Dust.",
					"accent": Color(0.84, 0.62, 1.0, 1.0),
				},
			],
			[
				{
					"speaker": "MALAKOR",
					"role": "Fading Into Starlight",
					"text": "\"Enjoy your triumph, mortal. The Abyss remembers every scar.\"",
				},
				{
					"speaker": "HERO",
					"role": "Gathering Abyssal Amethysts",
					"text": "Good. Tell the Abyss I'm not done yet.",
				},
			],
		],
	},
	"boss_storm_chimera": {
		"title": "LIGHTNING GROUNDED",
		"color": Color(0.68, 0.34, 1.0, 1.0),
		"motif": "shard_storm",
		"variants": [
			[
				{
					"speaker": "VOLTARIS",
					"role": "The Storm Colossus",
					"text": "One final arc snaps into the ceiling before Voltaris's bronze coils power down with a hollow metallic sigh.",
				},
				{
					"speaker": "BRAM THE PEDDLER",
					"role": "Hair Standing on End",
					"text": "My beard is still crackling! Grab those Storm Topaz crystals before the thing reboots!",
					"accent": Color(1.0, 0.86, 0.34, 1.0),
				},
			],
			[
				{
					"speaker": "HERO",
					"role": "Shaking Off Static",
					"text": "Dwarven clockwork wired straight into Rift lightning. Clever—still couldn't outrun a clean finisher.",
				},
				{
					"speaker": "FIELD JOURNAL",
					"role": "Arcane Salvage",
					"text": "Sparks dance harmlessly across the shattered plating, leaving behind charged Storm Topaz and Moonlit Silver.",
					"accent": Color(1.0, 0.88, 0.42, 1.0),
				},
			],
		],
	},
	"boss_cultist_god": {
		"title": "THE VOID ALTAR SHATTERED",
		"color": Color(0.88, 0.42, 1.0, 1.0),
		"motif": "crystal_whole",
		"variants": [
			[
				{
					"speaker": "AZAROTH",
					"role": "The Cultist God",
					"text": "\"NO! CENTURIES OF RITUAL—UNDONE BY ONE WANDERING BLADE?! THE RIFT WILL NOT CLOSE!\"",
				},
				{
					"speaker": "HERO",
					"role": "Standing Over the Cracked Altar",
					"text": "The obsidian obelisks implode in a whirl of violet light. Azaroth's crown hits the floor, and the whispering stops.",
					"accent": Color(1.0, 0.88, 0.44, 1.0),
				},
			],
			[
				{
					"speaker": "AZAROTH",
					"role": "Banished Echo",
					"text": "\"Tear down this altar and ten more will rise in the dark...\"",
				},
				{
					"speaker": "HERO",
					"role": "Ready for the Next Road",
					"text": "Then I'll tear down all ten. Starting with whatever waits beyond the next gate.",
					"accent": Color(0.62, 0.94, 1.0, 1.0),
				},
			],
		],
	},
}

const CLASS_QUIPS: Dictionary = {
	"warrior": "Steel and grit beat ancient curses every single time.",
	"mage": "Fascinating—its arcane matrix unraveled the instant I broke its focus.",
	"ranger": "Clean shot, clean kill. Time to track down the next quarry.",
	"rogue": "Big, loud, and far too slow. Now let's see what's in the chest.",
	"paladin": "The shadow breaks before the light. Elderguard breathes easier tonight.",
}


static func get_boss_cutscene(
	boss_id: String,
	boss_name: String,
	boss_index: int,
	is_final_boss: bool,
	dungeon_id: String
) -> Dictionary:
	_dialog_counter += 1
	var scene_def: Dictionary = BOSS_SCENES.get(boss_id, {
		"title": "GUARDIAN VANQUISHED",
		"color": Color(0.55, 0.90, 1.0, 1.0),
		"motif": "shard_frost",
		"variants": [[
			{
				"speaker": "BATTLE CHRONICLE",
				"role": "Victory Over %s" % boss_name,
				"text": "%s crashes to the stone floor in a burst of sparks and fading magic." % boss_name,
			},
			{
				"speaker": "HERO",
				"role": "Pressing On",
				"text": str(CLASS_QUIPS.get(GameState.hero_class, "One more threat cleared from the depths.")),
			},
		]],
	})

	var variants: Array = scene_def.get("variants", [])
	var kills: int = GameState.get_kill_count(boss_id)
	var v_idx: int = (kills + _dialog_counter) % maxi(1, variants.size())
	var chosen_slides: Array = []
	var cls_name: String = str(GameState.get_hero_class_def().get("name", "Hero")).to_upper()
	var base_col: Color = scene_def.get("color", Color(0.55, 0.90, 1.0, 1.0))

	if not variants.is_empty():
		for raw_s in variants[v_idx]:
			var s: Dictionary = (raw_s as Dictionary).duplicate()
			if str(s.get("speaker", "")) == "HERO":
				s["speaker"] = "THE %s" % cls_name
			if not s.has("accent"):
				s["accent"] = base_col
			chosen_slides.append(s)

	# Only add a concise finale epilogue on the final boss of the map (never recycled filler on mid-bosses!)
	if is_final_boss:
		var next_idx: int = GameState.get_dungeon_index(dungeon_id) + 1
		var next_map_note: String = ""
		if next_idx > 0 and next_idx < GameState.DUNGEON_CATALOG.size():
			var nxt_name: String = str(GameState.DUNGEON_CATALOG[next_idx].get("name", ""))
			next_map_note = " A new expedition route has opened on your Cabin Quest Board: %s!" % nxt_name
		var finale_text: String = ""
		match dungeon_id:
			"whispering_depths":
				finale_text = "The Whispering Depths fall silent as the Void Altar collapses. Haul your spoils back to the cabin—or push deeper on a higher tier.%s" % next_map_note
			"frostpeak_gauntlet":
				finale_text = "Warm winds sweep through the glacial spires as the aurora clears overhead.%s" % next_map_note
			"obsidian_crucible":
				finale_text = "The great foundry cools into gleaming obsidian, its forge-gems yours to claim.%s" % next_map_note
			"verdant_labyrinth":
				finale_text = "The Overgrown Labyrinth opens its roots in peace—every domain of Elderguard has been answered by your blade."
			_:
				finale_text = "This domain is conquered. Return to your cabin to forge new gear from your spoils!%s" % next_map_note

		chosen_slides.append({
			"speaker": "DOMAIN LIBERATED",
			"role": str(GameState.get_dungeon_def(dungeon_id).get("name", "Dungeon")),
			"text": finale_text,
			"accent": Color(0.45, 0.94, 1.0, 1.0),
		})

	var chapter_tag: String = "FINALE — %s" % str(scene_def["title"]) if is_final_boss else "BOSS %d — %s" % [boss_index, str(scene_def["title"])]

	return {
		"chapter_id": "%s_%s_%d" % [dungeon_id, boss_id, boss_index],
		"chapter_title": chapter_tag,
		"boss_id": boss_id,
		"boss_name": boss_name,
		"dungeon_id": dungeon_id,
		"is_final_boss": is_final_boss,
		"color": base_col,
		"motif": str(scene_def.get("motif", "shard_frost")),
		"slides": chosen_slides,
	}
