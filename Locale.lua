local MobSpy = MobSpy

-- Window and chat texts. WoW has no Hungarian client, so the language is a setting
-- (MobSpyDB.lang, Hungarian by default), not GetLocale().
local STRINGS = {
	hu = {
		instanceOff = "Instance-ban kikapcsolva.",
		nameplatesOff = "Ellenséges nameplate-ek kikapcsolva: /mobspy nameplates",
		noMobs = "Nincs mob a közelben.",
		nameplatesDone = "Ellenséges nameplate-ek bekapcsolva.",
		nameplatesCombat = "Harc közben nem állítható, próbáld harc után.",
		combatLater = "Harc közben nem lehet, harc után megtörténik.",
		help = "/mobspy – ablak be/ki · /mobspy filter – szűrő · /mobspy nameplates · /mobspy debug",
		debugState = "Questie: %s · bekapcsolva: %s · mobok: %d · követett nameplate-ek: %d",
		debugCVars = "nameplateShowEnemies=%s nameplateShowAll=%s nameplateShowEnemyMinus=%s nameplateMaxDistance=%s",
		debugError = "utolsó hiba: %s",
		yes = "igen",
		no = "nem",
	},
	en = {
		instanceOff = "Off in instances.",
		nameplatesOff = "Enemy nameplates are off: /mobspy nameplates",
		noMobs = "No mobs nearby.",
		nameplatesDone = "Enemy nameplates turned on.",
		nameplatesCombat = "Cannot change in combat, try after the fight.",
		combatLater = "Not in combat; it will happen after the fight.",
		help = "/mobspy – toggle window · /mobspy filter – filter · /mobspy nameplates · /mobspy debug",
		debugState = "Questie: %s · enabled: %s · mobs: %d · nameplates tracked: %d",
		debugCVars = "nameplateShowEnemies=%s nameplateShowAll=%s nameplateShowEnemyMinus=%s nameplateMaxDistance=%s",
		debugError = "last error: %s",
		yes = "yes",
		no = "no",
	},
}

-- The filter panel is always English: it is drawn with the shared Ace3 fonts, which have
-- no ő and ű, and changing those fonts would change every other addon's panels too.
MobSpy.PanelL = {
	filterTitle = "MobSpy filter",
	filters = "Filters",
	questOnly = "Quest mobs only",
	questOnlyDesc = "Only mobs marked by Questie. Not available without Questie.",
	reactions = "Reaction",
	hostile = "Hostile",
	neutral = "Neutral",
	ranks = "Rank",
	normal = "Normal",
	elite = "Elite",
	rare = "Rare",
	rareelite = "Rare elite",
	names = "Names",
	addName = "Add a name",
	addNameDesc = "The name of a mob not seen yet (e.g. a rare). Type it, press Enter, then Watch or Hide.",
	watch = "Watch",
	hide = "Hide",
	general = "General",
	sound = "Sound alert",
	language = "Language (window and chat)",
	nameplates = "Turn on enemy nameplates",
	nameplatesDesc = "Enemy, always shown and minor-mob nameplates: MobSpy sees mobs through them.",
	hidePlates = "Hide nameplates",
	hidePlatesDesc = "MobSpy still reads them; your target's stays visible.",
	window = "Window",
	lock = "Lock window",
	style = "Background and border",
	styles = { tooltip = "Tooltip", dialog = "Dialog", solid = "Plain", none = "None (borderless, transparent)" },
	alpha = "Background opacity",
	scale = "Scale",
	header = "Show title and buttons",
	headerDesc = "Hidden: drag the list to move the window, open the filter with /mobspy filter.",
}

MobSpy.L = {}

function MobSpy.SetLanguage(lang)
	local strings = STRINGS[lang] or STRINGS.hu
	for key in pairs(STRINGS.hu) do
		MobSpy.L[key] = strings[key] or STRINGS.hu[key]
	end
end

MobSpy.SetLanguage("hu")
