

--[[
TODO





-- buff-specific preview doesn't use the preview window?

- compact mode
	- hide name text and stack display, resize to be much smaller

- create persistent buffs again on enable

- let the gui base handle buff display name determination, since it's a style thing technically?
- changing a setting doesn't actually seem to apply changes to extant buffs (tested with unseen strike and "show value" toggle)

- needs better validation for buff settings
	- store default buff settings after generation?
	- this would also make it easier to implement ResetBuffSettings(module_id)

- apply text realignment when a buff with no initial value or timer suddenly gets one
	- turns out i thought of that already, i just didn't implement it right
	
- max value ("full" color threshold) is redundant in most cases, should be replaced with per-buff basis
	- like, most of these buffs have a hard defined max value in tweakdata (desperado), or only one possible value (inspire basic)
	- in cases where it *could* be slightly useful, like dodge chance, it would really vary by your loadout
- sliders trigger a preview buff on every frame. yucky
- custom menu options
	- eg. for buffs that should logically be grouped together, eg. "disable x buff when y buff is active"
	- or an option to show stacks vs value, eg. desperado where the user may prefer to see stacks vs raw acc. mul (which is a little counterintuitive to think about)
		- this means the value formatting needs to respect settings as well; handlers need to be updated for this
- fix remaining buffs
	- lock n load timer
		- only applied when the reload starts, which is very cool. 
		- needs coroutine guessing. blegh
	- damage grace?
		-- leech uses grace already
	- damage absorption:
		- raw hysteria stacks
		- option to show only own absorption
	- leech pseudo-swansong
	- make sure second wind from team isn't removing own second wind
		- since they're on automatic timers, as long as there's no mod manually disabling it, it should be fine
	- transporter?
	- overdog is identical on two perk decks AND has two perks on it which both have associated buffs. auuuuuu
		- they need different icons.
		- i have to decide whether to duplicate the menu options to multiple deck submenus. i don't want to
	- reinforced armor cooldown should be rolled into the regular buff probably?
		- eh but then i'd have to do it for inspire as well
	- shockproof window
	- merge fixed health regen and regular health regen
		- custom option to show as separate values or add them together eg. "+69" or "+40+20" or "+40 * 1.5"
	- messiah needs custom options
		- flash on ready to proc
		- maybe it's fine? if not always show, then track charges but don't show unless ready to proc
	- gambler medical supplies icon tiering

- fix menu option ordering
- different styles
	- provide like at least two on launch. ideally maybe three if i can hack it
	- figure out how style addons will work


- need to test going back to stealth (alesso) adds omniscience buff again

-- modules:
	- needs resto mod support
	- needs tcd mod support
	
	menu option for KineticTrackerCore:ResetBuffSettings()
	
	- module should have:
		- default settings table
		- localization folder
		- handlers for each buff



KNOWN ISSUES
	- preview's all fucky in the main menu, i probably parented something wrong when setting up the customize
		- seriously it's all sorts of fucked, straighten that out
	- too many sorts while customizing seems to crash the sort thread lol.
	- pressing escape to cancel customize dialogue briefly opens and closes the menu
		- i am probably not going to fix this
	- technically requires a closedcaption texture asset for the bgbox atlas
		- i don't really care. my rectangles are squared and not rounded. nothing matters
	- crash when the menu reinstances if a buff preview is already active
		- gui has no sanity checks because it assumes no updates will be made after the native gui object (not the lua wrapper i made) is deleted
	- bloodthirst basic does not show a value at one stack (200%)


NOTES

	broad overview:
		game code event happens ->
		data passed to event handler ->
		event handler gets buff id from data ->
		event handler creates buffhandler instance ->
		specialboybuffhandler.init() or generic_buffhandler.init()



alignment snippets:
2:
	local max_per_row = math.max(1,math.floor(panel_w / w))
	
	local j = i-1
	local num_this_row
	if math.max(1,math.floor(j/max_per_row)) == math.max(1,math.floor((total-1)/max_per_row)) then -- in last row
		num_this_row = total % (max_per_row + 1)
	else
		num_this_row = math.ceil(i / max_per_row) * (max_per_row + 1)
	end
	
	local row_index = 1+((j-1) % num_this_row)
	local row_w = num_this_row * w
	
	local x_left = (panel_w - row_w) / 2
	
	
	
	--local k = j % (num_per_row + 1)
	--local hor_index = (num_per_row/2) - j
	
	--local odd = hor_index % 2 ~= 0
	local x = x_left + (w * row_index)
	
	--local x = hor_index * w
	--local x = panel_w/2 - (w * (j-(num_per_row/2)))
	local y = math.floor(j / max_per_row) * h
	return x,y



REWRITE COUNT OF SHAME: 6
THIS WORKPLACE HAS BEEN REWRITE-FREE FOR [0] DAYS
--]]


KineticTrackerCore = _G.KineticTrackerCore or {}

KineticTrackerCore._path = ModPath
KineticTrackerCore._options_path = KineticTrackerCore._path .. "menu/menu_main.json"
KineticTrackerCore._localization_path = KineticTrackerCore._path .. "l10n/"
KineticTrackerCore._default_localization_path = KineticTrackerCore._path .. "l10n/en.json"
KineticTrackerCore._save_path_base = SavePath
KineticTrackerCore._save_path_general = KineticTrackerCore._save_path_base .. "KineticTrackers_general.json"
KineticTrackerCore._save_path_buff_template = "KineticTrackers_buffs_$module.json"
KineticTrackerCore._require_libs = {} -- cached lua chunks from this mod's implementation of require via loadfile, keyed by path
KineticTrackerCore._modules_path_base = KineticTrackerCore._path .. "modules/"

KineticTrackerCore._buff_handlers = {} -- list of classes for any given buff id
KineticTrackerCore._buff_modules = {} -- list of active modules (sets of upgrade data/trackers and accompanying l10n, eg. vanilla skills and their names/descriptions/menus); multiple modules can be active at once, each gets its own settings file
KineticTrackerCore._queued_l10n_strings = {} -- strings to be added to localization, in case they are added before LocalizationManager is initialized; emptied and set to nil after load

KineticTrackerCore._updaters = {
	unpaused = {}, -- from GameSetupUpdate hook
	paused = {}, -- from GameSetupPausedUpdate hook
	menu = {} -- from MenuUpdate hook
}

KineticTrackerCore.default_palettes = {
	0xe32727,
	0xe38527,
	0xe3e327,
	0xe32785,
	0xe327e3,
	0xd4e327,
	0x76e327,
	0x27e336,
	0xe39427,
	0xe33627,
	0x30e327,
	0x27e37c,
	0x27e3da,
	0x8ee327,
	0xe3da27,
	0x27b6e3,
	0x2758e3,
	0x5427e3,
	0x27e3b2,
	0x27e354,
	0x8927e3,
	0xe327df,
	0xe32781,
	0x2b27e3,
	0x2781e3
}

-- general, overhaul-agnostic settings for the mod
KineticTrackerCore.default_settings = {
	logs_enabled = true,
	
	dialog_x = 300.0,
	dialog_y = 320.0,
	
	-- main buff area 
	buffs_x = 400.0, -- left coordinate position
	buffs_y = 300.0, -- top coordinate position
	buffs_w = 1280.0, -- width
	buffs_h = 720.0, -- height
	buffs_orientation = 1, -- anchor index: int [1-12]
	
	-- visual style for individual buff gui items
	buffitem_style = 1, -- 1: destiny 2 style; 2: warframe style
	
	
	-- "Toast" is the spawn position for a newly procc'd buff object,
	-- presented so that the player can see a newly added buff before it's added to the ui soup that is the main buffs area
	toast_x = 200.0, -- center x
	toast_y = 200.0, -- center y
	toast_timer = 1.0, -- amount of time for the toast to linger in its spawn position before joining the main buffs area
--	toast_style = 1, -- 1: icon only, 2: icon and text
	
	
	buff_color_value_normal = 0xffffff, -- value label color default
	buff_color_value_full = 0xffd700, -- value label color when the value has reached its max
	buff_color_timer_normal = 0xffffff, -- label color default
	buff_color_timer_cooldown = 0xff5050, -- label color when the buff is a cooldown (or is a negative trait such as winters/flashbang)
	
	
	-- fallback settings for buffs (can optionally be overridden by individual buff settings)
	global_timer_minutes_display = 2,
	global_timer_precision_places = 1,
	global_timer_precision_threshold = 1, -- (lookup index) under this threshold, the timer will start showing decimal precision (if timer_precision_places is enabled). 1: never, 2: 3s, 3: 5s, 4: 10s, 5: always
	global_timer_flashing_mode = 1, -- flash when: 1: under threshold. 2: always. 3: never.
	global_timer_flashing_threshold = 3, -- if timer is under this amount and flashing mode is 1, do flash
	
	global_timer_flashing_speed = 3.0,
	palettes = table.deep_map_copy(KineticTrackerCore.default_palettes),
	
	
	language_name = "en.json"
}

KineticTrackerCore.settings = table.deep_map_copy(KineticTrackerCore.default_settings)
-- individual settings for each and every buff; populated after KT determines which overhaul is installed (and therefore whether to load overhaul-specific buff behavior handlers)
KineticTrackerCore.default_module_settings = {}
KineticTrackerCore.buff_settings = {}
KineticTrackerCore._languages = {
	main = {},
	modules = {}
}
KineticTrackerCore._buff_tweakdata = {} -- holds buff tweakdata; populated with buff module data on modules loaded
KineticTrackerCore._buff_id_lookups = {
	property = {},
	temporary_property = {},
	temporary_upgrade = {},
	cooldown_upgrade = {}
} -- lookup table for event to buff id

KineticTrackerCore._buff_previews = {} -- menu previews 


-------------------------------------------------------------
--********************* Menu Data *********************--
-------------------------------------------------------------

KineticTrackerCore.menu_data = {
	menus = {
		main = {
			skip_add_menu_item = true,
			id = "menu_kitr_main",
			title = "menu_kitr_main_menu_title",
			desc = "menu_kitr_main_menu_desc",
			parent = "blt_options",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = "callback_kitr_focus_main",
			menu_position = nil,
			subposition = nil
		},
		language = {
			skip_add_menu_item = false,
			id = "menu_kitr_language",
			title = "menu_kitr_language_menu_title",
			desc = "menu_kitr_language_menu_desc",
			parent = "menu_kitr_main",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = nil,
			subposition = nil
		},
		appearance = {
			skip_add_menu_item = false,
			id = "menu_kitr_appearance",
			title = "menu_kitr_appearance_menu_title",
			desc = "menu_kitr_appearance_menu_desc",
			parent = "menu_kitr_main",
			area_bg = "none",
			back_callback_name = nil,
			focus_changed_callback_name = "callback_kitr_focus_global_buffs",
			menu_position = nil,
			subposition = nil
		},
		buffs = {
			id = "menu_kitr_buffs",
			title = "menu_kitr_buffs_title",
			desc = "menu_kitr_buffs_desc",
			parent = "menu_kitr_main",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = "callback_kitr_focus_buffs",
			menu_position = nil,
			subposition = nil
		},
		general = {
			id = "menu_kitr_buff_category_general",
			title = "menu_kitr_buff_category_general_title",
			desc = "menu_kitr_buff_category_general_desc",
			parent = "menu_kitr_buffs",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = nil,
			subposition = nil
		},
		skill = {
			id = "menu_kitr_buff_category_skill",
			title = "menu_kitr_buff_category_skill_title",
			desc = "menu_kitr_buff_category_skill_desc",
			parent = "menu_kitr_buffs",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "menu_kitr_buff_category_general",
			subposition = "after"
		},
	--skilltree menus
		st_mastermind = {
			id = "menu_kitr_buff_category_skilltree_mastermind",
			title = "st_menu_mastermind",
			desc = "menu_kitr_buff_category_skilltree_mastermind_desc",
			parent = "menu_kitr_buff_category_skill",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = nil,
			subposition = nil
		},
		st_enforcer = {
			id = "menu_kitr_buff_category_skilltree_enforcer",
			title = "st_menu_enforcer",
			desc = "menu_kitr_buff_category_skilltree_enforcer_desc",
			parent = "menu_kitr_buff_category_skill",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "st_mastermind",
			subposition = "after"
		},
		st_technician = {
			id = "menu_kitr_buff_category_skilltree_technician",
			title = "st_menu_technician",
			desc = "menu_kitr_buff_category_skilltree_technician_desc",
			parent = "menu_kitr_buff_category_skill",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "st_enforcer",
			subposition = "after"
		},
		st_ghost = {
			id = "menu_kitr_buff_category_skilltree_ghost",
			title = "st_menu_ghost",
			desc = "menu_kitr_buff_category_skilltree_ghost_desc",
			parent = "menu_kitr_buff_category_skill",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "st_technician",
			subposition = "after"
		},
		st_fugitive = {
			id = "menu_kitr_buff_category_skilltree_fugitive",
			title = "st_menu_hoxton_pack",
			desc = "menu_kitr_buff_category_skilltree_fugitive_desc",
			parent = "menu_kitr_buff_category_skill",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "st_ghost",
			subposition = "after"
		},
		perk = {
			id = "menu_kitr_buff_category_perk",
			title = "menu_kitr_buff_category_perk_title",
			desc = "menu_kitr_buff_category_perk_desc",
			parent = "menu_kitr_buffs",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "menu_kitr_buff_category_skill",
			subposition = "after"
		},
		--consolidate all these into the perks menu
		spec_crewchief = {
			id = "menu_kitr_buff_category_perkdeck_crew_chief",
			title = "menu_st_spec_1",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = nil,
			subposition = nil
		},
		spec_muscle = {
			id = "menu_kitr_buff_category_perkdeck_muscle",
			title = "menu_st_spec_2",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_crewchief",
			subposition = "after"
		},
		spec_armorer = {
			id = "menu_kitr_buff_category_perkdeck_armorer",
			title = "menu_st_spec_3",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_muscle",
			subposition = "after"
		},
		spec_rogue = {
			id = "menu_kitr_buff_category_perkdeck_rogue",
			title = "menu_st_spec_4",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_armorer",
			subposition = "after"
		},
		spec_hitman = {
			id = "menu_kitr_buff_category_perkdeck_hitman",
			title = "menu_st_spec_5",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_rogue",
			subposition = "after"
		}, 
		spec_crook = { --doesn't have any perks to change
			disabled = true,
			id = "menu_kitr_buff_category_perkdeck_crook",
			title = "menu_st_spec_6",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_hitman",
			subposition = "after"
		},
		spec_burglar = {
			id = "menu_kitr_buff_category_perkdeck_burglar",
			title = "menu_st_spec_7",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_crook",
			subposition = "after"
		},
		spec_infiltrator = {
			id = "menu_kitr_buff_category_perkdeck_infiltrator",
			title = "menu_st_spec_8",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_burglar",
			subposition = "after"
		},
		spec_sociopath = {
			id = "menu_kitr_buff_category_perkdeck_sociopath",
			title = "menu_st_spec_9",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_infiltrator",
			subposition = "after"
		},
		spec_gambler = {
			id = "menu_kitr_buff_category_perkdeck_gambler",
			title = "menu_st_spec_10",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_sociopath",
			subposition = "after"
		},
		spec_grinder = {
			id = "menu_kitr_buff_category_perkdeck_grinder",
			title = "menu_st_spec_11",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_gambler",
			subposition = "after"
		},
		spec_yakuza = {
			id = "menu_kitr_buff_category_perkdeck_yakuza",
			title = "menu_st_spec_12",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_grinder",
			subposition = "after"
		},
		spec_expresident = {
			id = "menu_kitr_buff_category_perkdeck_expresident",
			title = "menu_st_spec_13",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_yakuza",
			subposition = "after"
		},
		spec_maniac = {
			id = "menu_kitr_buff_category_perkdeck_maniac",
			title = "menu_st_spec_14",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_expresident",
			subposition = "after"
		},
		spec_anarchist = {
			id = "menu_kitr_buff_category_perkdeck_anarchist",
			title = "menu_st_spec_15",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_maniac",
			subposition = "after"
		},
		spec_biker = {
			id = "menu_kitr_buff_category_perkdeck_biker",
			title = "menu_st_spec_16",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_anarchist",
			subposition = "after"
		},
		spec_kingpin = {
			id = "menu_kitr_buff_category_perkdeck_kingpin",
			title = "menu_st_spec_17",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_biker",
			subposition = "after"
		},
		spec_sicario = {
			id = "menu_kitr_buff_category_perkdeck_sicario",
			title = "menu_st_spec_18",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_kingpin",
			subposition = "after"
		},
		spec_stoic = {
			id = "menu_kitr_buff_category_perkdeck_stoic",
			title = "menu_st_spec_19",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_sicario",
			subposition = "after"
		},
		spec_tagteam = {
			id = "menu_kitr_buff_category_perkdeck_tagteam",
			title = "menu_st_spec_20",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_stoic",
			subposition = "after"
		},
		spec_hacker = {
			id = "menu_kitr_buff_category_perkdeck_hacker",
			title = "menu_st_spec_21",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_tagteam",
			subposition = "after"
		},
		spec_leech = {
			id = "menu_kitr_buff_category_perkdeck_leech",
			title = "menu_st_spec_22",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_hacker",
			subposition = "after"
		},
		spec_copycat = {
			id = "menu_kitr_buff_category_perkdeck_copycat",
			title = "menu_st_spec_23",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "spec_leech",
			subposition = "after"
		}
	},
	submenu_lookup = { --ordered; create the menus in this order
		-- kt menu in mod options
		"main",
		
		-- kt options, parented from main
		"language",
		"appearance",
		"buffs",
		
		-- buffs submenu, parented from buffs
		"skill",
		"perk",
		"general" -- localized as misc buffs
	},
	skilltree_lookup = { --ordered
		"st_mastermind",
		"st_enforcer",
		"st_technician",
		"st_ghost",
		"st_fugitive"
	},
	perkdeck_lookup = { --ordered
		"spec_crewchief",
		"spec_muscle",
		"spec_armorer",
		"spec_rogue",
		"spec_hitman",
		"spec_crook",
		"spec_burglar",
		"spec_infiltrator",
		"spec_sociopath",
		"spec_gambler",
		"spec_grinder",
		"spec_yakuza",
		"spec_expresident",
		"spec_maniac",
		"spec_anarchist",
		"spec_biker",
		"spec_kingpin",
		"spec_sicario",
		"spec_stoic",
		"spec_tagteam",
		"spec_hacker",
		"spec_leech",
		"spec_copycat"
	},
	buffs_lookup = { --indexed by string buff_id; populated on MenuManagerSetupCustomMenus
	}
}


-- just for reference
KineticTrackerCore._done_menu_setup = nil -- bool; set to true after menu hooks (and module loading) is done
KineticTrackerCore._done_l10n_load = nil
KineticTrackerCore._window_instance = nil -- holds customize dialog instance
KineticTrackerCore._event_handler = nil -- holds event handler instance
KineticTrackerCore._preview_event_handler = nil -- holds the handler purely for menu previews
-------------------------------------------------------------
--*********************    Utils   *********************--
-------------------------------------------------------------
	
function KineticTrackerCore:Log(s,...)
	if self.settings.logs_enabled then 
		if Console then 
			Console:Log("KineticTrackerCore: " .. tostring(s), ...)
		end
		log(s)
	end
end

function KineticTrackerCore:Print(s,...)
	if self.settings.logs_enabled then 
		if Console then 
			Console:Print("KineticTrackerCore: " .. tostring(s), ...)
		end
		log(s,...)
	end
end

function KineticTrackerCore:require(path)
	local _path = self._path .. path .. ".lua"
	if self._require_libs[path] then
		return self._require_libs[path]
	elseif io.file_is_readable(_path) then
		local result = blt.vm.dofile(_path)
		self._require_libs[path] = result
		return result
	else
		error("KineticTrackerCore:require() File could not be read: " .. tostring(_path))
	end
end

function KineticTrackerCore.format_time(seconds,precision,show_minutes)
	local str = ""
	local SECONDS_ABBREV_STR = "s"
	local seconds_format = "%02d"
	local minutes_format = "%02i"
	
	local precision_threshold = 5
	if precision >= 1 and seconds < precision_threshold then 
		seconds_format = seconds_format .. string.format(".%02i",(seconds - math.floor(seconds)) * math.pow(10,precision))
	end
	
	if show_minutes then 
		local _minutes = math.min(seconds / 60,99)
		local _seconds = seconds % 60
		str = string.format(minutes_format .. ":" .. seconds_format,_minutes,_seconds)
	else
		str = string.format(seconds_format,seconds) .. SECONDS_ABBREV_STR
	end
	
	return str
end

function KineticTrackerCore.decimal_to_color(color_dec)
	return Color(string.format("%x",color_dec))
end

-- REQUIRES COLORPICKER!
function KineticTrackerCore.color_to_decimal(color)
	return ColorPicker and tonumber("0x" .. ColorPicker.color_to_hex(color)) or 0
end
-- (req colorpicker) hex to decimal: tonumber("0x" .. ColorPicker.color_to_hex(color))

-- Debug only; REQUIRES COLORPICKER!
function KineticTrackerCore.hex_to_decimal(hex)
	return ColorPicker and tonumber("0x" .. hex) or 0
end

function KineticTrackerCore:add_localized_strings(tbl)
	if self._done_l10n_load then
		managers.localization:add_localized_strings(tbl)
	else
		for k,v in pairs(tbl) do 
			self._queued_l10n_strings[k] = v
		end
	end
end

-- language selection for the main mod
function KineticTrackerCore:GetMainLanguageFiles()
	local loc_lang_names = {}
	
	for k,_ in pairs(self._languages.main) do 
		self._languages.main[k] = nil
	end
	
	local base_path = self._localization_path
	
	local sel_index,sel_data
	
	for _,filename in ipairs(SystemFS:list(base_path)) do 
		local file_path = base_path .. filename
		local file = io.open(file_path, "r")
		if file then
			local localized_strings = json.decode(file:read("*all"))
			file:close()
		
			local lang_name = assert(localized_strings.language,"KineticTrackers main language file is missing the language field: " .. file_path)
			--localized_strings.language = nil
			
			-- dynamically create localized names for every
			local i = #self._languages.main+1
			local loc_id = "menu_kitr_lang_" .. i
			loc_lang_names[loc_id] = lang_name
			
			local lang_data = {
				name = lang_name,
				path = file_path,
				loc_id = loc_id
			}
			
			
			if filename == self.settings.language_name then
				sel_index,sel_data = i,lang_data
			end
			
			table.insert(self._languages.main,i,lang_data)
		end
	end
--	table.sort(self._languages.main,function(a,b)
--		return a.name < b.name
--	end)
	
	self:add_localized_strings(loc_lang_names)
	
	return sel_index,sel_data
end

-- get all possible language files for the main mod, after load
function KineticTrackerCore:GetMainLanguageSelection()
	for i,lang_data in pairs(self._languages.main) do 
		if lang_data.path == self.settings.language_name then
			return i,lang_data
		end
	end
end

function KineticTrackerCore:LoadMainLanguage(lang_data)
	self:LoadLanguageFile(lang_data)
	-- not bothering with recreating the menu;
	-- the user can just back out of the menu and re-enter it to apply the text changes
end

function KineticTrackerCore:LoadModuleLanguage(lang_data)
	self:LoadLanguageFile(lang_data)
	-- todo recreate all buffs since the localization language might have changed
end

function KineticTrackerCore:LoadLanguageFile(lang_data)
	local file_path = lang_data.path
	local file = io.open(file_path, "r")
	if file then
		local localized_strings = json.decode(file:read("*all"))
		file:close()
		localized_strings.language = nil
		managers.localization:add_localized_strings(localized_strings)
	end
end

function KineticTrackerCore:GetModuleLanguageFiles(module_data,module_path)
	local module_id = module_data.id
	self._languages.modules[module_id] = {}
	
	local loc_lang_names = {}
	local sel_index,sel_data
	if module_data.l10n_path then
		local base_path = module_path .. module_data.l10n_path
		for i,filename in ipairs(SystemFS:list(base_path)) do 
			local file_path = base_path .. filename
			local file = io.open(file_path, "r")
			if file then
				local localized_strings = json.decode(file:read("*all"))
				file:close()
				
				local lang_name = assert(localized_strings.language,"KineticTrackers module language file is missing the language field: " .. file_path)
				--localized_strings.language = nil
				
				local i = #self._languages.modules[module_id]+1
				local loc_id = "menu_kitr_module_" .. module_id .. "_lang_" .. i
				loc_lang_names[loc_id] = lang_name
				
				local lang_data = {
					name = lang_name,
					path = file_path,
					loc_id = loc_id
				}
				
				if filename == module_data.selected_l10n_file then
					sel_index = i
					sel_data = lang_data
				end
				
				table.insert(self._languages.modules[module_id],i,lang_data)
			end
		end
	end
--	table.sort(self._languages.modules[module_id],function(a,b)
--		return a.name < b.name
--	end)
	
	self:add_localized_strings(loc_lang_names)
	
	
	return sel_index,sel_data
end

-- get all possible language files for the main mod, after load
function KineticTrackerCore:GetModuleLanguageSelection(module_id)
	local module_languages = self._languages.modules[module_id]
	local module_data = self._buff_modules[module_id]
	if not (module_languages and module_data) then
		return
	end
	for i,lang_data in pairs(module_languages) do 
		if lang_data.name == module_data.selected_l10n_file then
			return i,lang_data
		end
	end
	
	return nil,nil
end


-------------------------------------------------------------
--*********************    Buff Modules    *********************--
-------------------------------------------------------------

function KineticTrackerCore:AddModule(module_data,module_path)
	if type(module_data) ~= "table" then
		log("KineticTrackers: Invalid module!",debug.traceback())
		return
	end
	local module_id = module_data.id
	self._buff_modules[module_id] = module_data
	
	if module_data.buff_tweakdata and type(module_data.buff_tweakdata) == "table" then
		-- it's possible to have a module with no buffs
		-- (eg a custom localization-only module)
		
		for buff_id,buff_data in pairs(module_data.buff_tweakdata) do 
			
			-- if buff_data.menu_source then end -- which menu category should have the options for this buff 
			if buff_data.text_id then end
			if buff_data.desc_id then end
			if buff_data.icon_data then end
			
			buff_data.module_id = module_id
			
			if self._buff_tweakdata[buff_id] then
				self:Print("Buff tweakdata collision! Buff module: [",module_id,"] defines tweakdata for a buff that already exists, overwriting:",buff_id)
			end
			self._buff_tweakdata[buff_id] = buff_data
			
			-- add this buff to the event lookup table so that BuffEventHandler can get the buff id for any given event
			if buff_data.sources then
				if type(buff_data.sources.property) == "table" then
					for _,property_id in pairs(buff_data.sources.property) do 
						if self._buff_id_lookups.property[property_id] then
							self:Print("Buff lookup collision! Buff module: [",module_id,"] defines a [property] buff that already exists, overwriting:",property_id)
						end
						self._buff_id_lookups.property[property_id] = buff_id
					end
				end
				if type(buff_data.sources.temporary_property) == "table" then
					for _,property_id in pairs(buff_data.sources.temporary_property) do 
						if self._buff_id_lookups.temporary_property[property_id] then
							self:Print("Buff lookup collision! Buff module: [",module_id,"] defines a [temporary_property] buff that already exists, overwriting:",property_id)
						end
						self._buff_id_lookups.temporary_property[property_id] = buff_id
					end
				end
				if buff_data.sources.temporary_upgrade then
					for upgrade_category,v in pairs(buff_data.sources.temporary_upgrade) do 
						self._buff_id_lookups.temporary_upgrade[upgrade_category] = self._buff_id_lookups.temporary_upgrade[upgrade_category] or {}
						for _,upgrade_id in pairs(v) do 
							if self._buff_id_lookups.temporary_upgrade[upgrade_category][upgrade_id] then
								self:Print("Buff lookup collision! Buff module: [",module_id,"] defines a [temporary_upgrade] buff that already exists, overwriting:",upgrade_id)
							end
							self._buff_id_lookups.temporary_upgrade[upgrade_category][upgrade_id] = buff_id
						end
					end
				end
				if buff_data.sources.cooldown_upgrade then
					for upgrade_category,upgrade_id in pairs(buff_data.sources.cooldown_upgrade) do 
						self._buff_id_lookups.cooldown_upgrade[upgrade_category] = self._buff_id_lookups.cooldown_upgrade[upgrade_category] or {}
						if self._buff_id_lookups.cooldown_upgrade[upgrade_category][upgrade_id] then
							self:Print("Buff lookup collision! Buff module: [",module_id,"] defines a [cooldown_upgrade] buff that already exists, overwriting:",upgrade_id)
						end
						self._buff_id_lookups.cooldown_upgrade[upgrade_category][upgrade_id] = buff_id
					end
				end
			end

		end
		
		if self._done_menu_setup then
			-- todo populate menu
		end

		if module_data.handlers then
			for buff_id,handler in pairs(module_data.handlers) do
				if self._buff_handlers[buff_id] then
					self:Print("Buff handler collision! Buff module: [",module_id,"] defines a handler that already exists, overwriting:",buff_id)
				end
				self._buff_handlers[buff_id] = handler
			end
		end
		
		-- generate default settings for the buffs defined in this module
		local buff_settings = self:GenerateBuffSettings(module_data.buff_tweakdata,module_id)
		self.default_module_settings[module_id] = table.deep_map_copy(buff_settings)
		for buff_id,data in pairs(buff_settings) do 
			if self.buff_settings[buff_id] and self.buff_settings[buff_id].module_id ~= module_id then
				self:Print("Buff settings collision! Buff module: [",module_id,"] defines a settings for a buff that already exists, overwriting:",buff_id)
			end
			self.buff_settings[buff_id] = data
		end
		
		-- load settings for this module
		self:LoadBuffSettings(module_data.id)
		local _,lang_data = self:GetModuleLanguageFiles(module_data,module_path)
		if lang_data then
			self:LoadModuleLanguage(lang_data)
		end
	end
end

-- other overhaul mods can call this to set up their own buff data,
-- eg. Hooks:Call("KineticTrackers_SetupBuffModules",example_module_data)
Hooks:Register("KineticTrackers_SetupBuffModules")
Hooks:Add("KineticTrackers_SetupBuffModules","kt_onbuffmodulesetup",callback(KineticTrackerCore,KineticTrackerCore,"AddModule"))


-------------------------------------------------------------
--*********************    I/O    *********************--
-------------------------------------------------------------
function KineticTrackerCore:ChangeSetting(setting_id,value)
	self.settings[setting_id] = value
end

function KineticTrackerCore:SaveSettings()
	local file = io.open(self._save_path_general,"w+")
	if file then
		file:write(json.encode(self.settings))
		file:close()
	end
end

function KineticTrackerCore:LoadSettings()
	local file = io.open(self._save_path_general, "r")
	if file then
		for k, v in pairs(json.decode(file:read("*all"))) do
			self.settings[k] = v
		end
		file:close()
	else
		self:SaveSettings()
	end
end

function KineticTrackerCore:ResetSettings(category,skip_save)
	if not category then 
		return
	end
	local default_settings = self.default_settings[category]
	if category == "all" then 
		self.settings = table.deep_map_copy(self.default_settings)
	elseif self.default_settings[category] then 
		self.settings[category] = self.default_settings[category]
	end
	if not skip_save then 
		self:SaveSettings()
	end
end

function KineticTrackerCore:SaveBuffSettings(module_id)
	-- gather all buffs from the specified module
	-- and save them all in the settings file dedicated to that module;
	-- ignore buffs from other modules or they will clog up the settings file and cause data duplication problems
	local module_data = self._buff_modules[module_id]
	local buff_settings = {
		selected_language = module_data.selected_l10n_file,
		buffs = {}
	}
	for buff_id,data in pairs(self.buff_settings) do
		if data.module_id == module_id then
			local _data = table.deep_map_copy(data)
			_data.module_id = nil -- don't need to save this, it's redundant when the module id is implicit in the file
			buff_settings.buffs[buff_id] = _data
		end
	end
	
	local save_path = self._save_path_base .. string.gsub(KineticTrackerCore._save_path_buff_template,"$module",module_id)
	local file = io.open(save_path,"w+")
	if file then
		file:write(json.encode(buff_settings))
		file:close()
	end
end

function KineticTrackerCore:LoadBuffSettings(module_id)
	local success,err = blt.pcall(function() 
		local save_path = self._save_path_base .. string.gsub(KineticTrackerCore._save_path_buff_template,"$module",module_id)
		local file = io.open(save_path, "r")
		if file then
			local serialized_data = json.decode(file:read("*all"))
			file:close()
			
			if serialized_data.buffs then
				for buff_id, buff_data in pairs(serialized_data.buffs) do
					self.buff_settings[buff_id] = buff_data
					buff_data.module_id = module_id
				end
			end
			if serialized_data.selected_language then
				self._buff_modules[module_id].selected_l10n_file = serialized_data.selected_language
			end
		else
			self:SaveBuffSettings(module_id)
		end
	end)
	if not success then
		self:Log(err,{color=Color.red})
	end
end


function KineticTrackerCore:ChangeBuffSetting(buff_name,setting_id,value)
	self.buff_settings[buff_name][setting_id] = value
	self:OnBuffSettingsChanged(buff_name,true)
end

-- recreate affected buffs or previews here
function KineticTrackerCore:OnBuffSettingsChanged(buff_name,force_recreate)
	-- needs to update both the preview event handler and the regular event handler
	self:CreateBuffPreview(buff_name,nil,force_recreate)
end

-- since buff behavior can theoretically be entirely different between overhauls
-- (particularly buffs with the same name but different effects)
-- this can cause crashing or other unexpected behavior;
-- therefore, settings (and in turn, settings) should be overhaul/balance specific

function KineticTrackerCore:GenerateBuffSettings(buff_tweakdata,module_id)
	local buff_settings = {}
	
	local default_settings = self.default_settings
	
	local function set_default_value(buff_setting,buff_data,setting_name)
		local td_default_options = buff_data.menu_options or {}
		local option = td_default_options[setting_name]
		if option ~= nil then
			if type(option) == "table" then
				if option.default_value ~= nil then
					buff_setting[setting_name] = option.default_value
					return
				end
			else
				buff_setting[setting_name] = option
				return
			end
		end
		buff_setting[setting_name] = default_settings[setting_name]
		return
	end
	
	for buff_id,buff_data in pairs(buff_tweakdata) do 
		if not buff_data.disabled then
			local buff_setting = {module_id = module_id}
			
			set_default_value(buff_setting,buff_data,"enabled")
			set_default_value(buff_setting,buff_data,"always_show_persistent")
			
			if buff_data.show_value then 
				if buff_data.menu_options.value_enabled ~= nil then
					buff_setting.value_enabled = buff_data.menu_options.value_enabled
				else
					buff_setting.value_enabled = true -- default on
				end
				buff_setting.use_value_color_override = buff_data.menu_options.use_value_color_override and true or false
				set_default_value(buff_setting,buff_data,"buff_color_value_normal")
				if buff_data.menu_options.value_threshold_upper then
					assert(type(buff_data.menu_options.value_threshold_upper) == "table",string.format("KineticTrackerCore: Invalid value_threshold_upper, module [%s], buff_id [%s]: Must be table",module_id,buff_id))
					set_default_value(buff_setting,buff_data,"buff_color_value_full")
					set_default_value(buff_setting,buff_data,"value_threshold_upper") -- minimum for value to use "full" color
				end
			end
			
			if buff_data.show_timer then
				if buff_data.menu_options.timer_enabled ~= nil then
					buff_setting.timer_enabled = buff_data.menu_options.timer_enabled
				else
					buff_setting.timer_enabled = true -- default on
				end
				
				buff_setting.use_timer_override = buff_data.menu_options.use_timer_override and true or false -- override global timer settings
				if buff_data.use_cooldown_color then
					buff_setting.buff_color_timer_normal = default_settings.buff_color_timer_cooldown
				else
					buff_setting.buff_color_timer_normal = default_settings.buff_color_timer_normal
				end
				set_default_value(buff_setting,buff_data,"timer_minutes_display")
				set_default_value(buff_setting,buff_data,"timer_precision_places")
				set_default_value(buff_setting,buff_data,"timer_precision_threshold")
				
				set_default_value(buff_setting,buff_data,"timer_flashing_mode")
				
				if buff_data.menu_options.timer_flashing_threshold then
					assert(type(buff_data.menu_options.timer_flashing_threshold) == "table",string.format("KineticTrackerCore: Invalid timer_flashing_threshold, module [%s], buff_id [%s]: Must be table",module_id,buff_id))
					set_default_value(buff_setting,buff_data,"timer_flashing_threshold")
				end
				set_default_value(buff_setting,buff_data,"timer_flashing_speed")
				
			end
			
			buff_settings[buff_id] = buff_setting
		end
	end
	return buff_settings
end

function KineticTrackerCore:ResetBuffSettings(module_id)
	local buff_settings = table.deep_map_copy(self.default_module_settings[module_id])
	if buff_settings then
		for buff_id,data in pairs(buff_settings) do 
			self.buff_settings[buff_id] = data
		end
	end
end


-------------------------------------------------------------
--*********************    ColorPicker stuff    *********************--
-------------------------------------------------------------

function KineticTrackerCore:GetColorPickerPalettes()
	local palettes = {}
	for i,color_dec in ipairs(self.settings.palettes) do 
		palettes[i] = self.decimal_to_color(color_dec)
	end
	return palettes
end

function KineticTrackerCore:SetColorPickerPalettes(palettes)
	if not ColorPicker then return end
	for k,color in pairs(palettes) do
		self.settings.palettes[k] = self.color_to_decimal(color)
	end
end

function KineticTrackerCore:callback_on_colorpicker_save_palettes(palettes)
	for i,col_str in pairs(palettes) do 
		self.settings.palettes[i] = col_str
	end
	self:SaveSettings()
end







-------------------------------------------------------------
--*********************    Setup    *********************--
-------------------------------------------------------------

function KineticTrackerCore:Setup()
	local _,lang_data = self:GetMainLanguageFiles()
	self:LoadMainLanguage(lang_data)
	
	self:LoadSettings()
	self:InitColorPicker()
	
	-- load buff modules; assume vanilla for the moment
	self._buff_handlers._default = KineticTrackerCore:require("classes/BuffHandlerBase")
	if true then
		local module_path = self._modules_path_base .. "vanilla/"
		local module_data,err = blt.vm.dofile(module_path .. "module.lua")
		if module_data then
			Hooks:Call("KineticTrackers_SetupBuffModules",module_data,module_path)
		else
			self:Log("Invalid module! " .. module_path,{color=Color.red})
			self:Log(err,{color=Color.red})
		end
	end
	
	local is_in_game = game_state_machine and game_state_machine:verify_game_state(GameStateFilters.any_ingame) -- why is this not always instantiated???
	--local should_upd_game = is_in_game
	--local should_upd_menu = not is_in_game
	self:Print("KineticTrackerCore:Setup() Is in game?",is_in_game)
	
	-- instantiate buff event listener (buffmanager)
	local BuffManager = self:require("classes/BuffManager")
	
	local event_handler = BuffManager:new({
		user_settings = self.settings,
		buff_settings = self.buff_settings,
		tweakdata = self._buff_tweakdata,
		handler_classes = self._buff_handlers,
		buff_lookups = self._buff_id_lookups,
		is_in_game = true,
--		gui_classes = self._buff_guis
	})
	self._event_handler = event_handler
	managers.kinetictrackers = event_handler
	self:AddUpdater("kinetictracker_update_handler",
	--callback(event_handler,event_handler,"Update")
	function(t,dt) 
		local success,err = blt.pcall( function() event_handler:Update(t,dt) end )
		if err then
			self:RemoveUpdater("kinetictracker_update_handler",true)
			self:Log("Upd failed")
			self:Log(err,{color=Color.red})
		end
	end
	,true,false,false)
	
	self._preview_event_handler = BuffManager:new({
		user_settings = self.settings,
		buff_settings = self.buff_settings,
		tweakdata = self._buff_tweakdata,
		handler_classes = self._buff_handlers,
		buff_lookups = self._buff_id_lookups
--		gui_classes = self._buff_guis
	})
	-- don't add the updater here- only do that when the preview starts
	
	
end

function KineticTrackerCore:AddUpdater(id,cb,unpaused,paused,menu)
	if unpaused then
		self._updaters.unpaused[id] = cb
	end
	if paused then
		self._updaters.paused[id] = cb
	end
	if menu then
		self._updaters.menu[id] = cb
	end
end

function KineticTrackerCore:RemoveUpdater(id,unpaused,paused,menu)
	if unpaused then
		self._updaters.unpaused[id] = nil
	end
	if paused then
		self._updaters.paused[id] = nil
	end
	if menu then
		self._updaters.menu[id] = nil
	end
end

function KineticTrackerCore:UpdateUnpaused(t,dt)
--	Console:SetTracker(string.format("unpaused %0.2f",t),1)
	for id,cb in pairs(self._updaters.unpaused) do 
		cb(t,dt)
	end
end

function KineticTrackerCore:UpdatePaused(t,dt)
--	Console:SetTracker(string.format("paused %0.2f",t),2)
	for id,cb in pairs(self._updaters.paused) do 
		cb(t,dt)
	end
end

function KineticTrackerCore:UpdateMenu(t,dt)
--	Console:SetTracker(string.format("menu %0.2f",t),3)
	for id,cb in pairs(self._updaters.menu) do 
		cb(t,dt)
	end
end







-------------------------------------------------------------
--*********************    Colorpicker stuff    *********************--
-------------------------------------------------------------


function KineticTrackerCore:InitColorPicker()
	if _G.ColorPicker then 
		if not self._colorpicker then 
			local clbk_dummy = function() log("uhh that shouldn't have happened") end
			-- since the colorpicker object is shared for all kt menu items, these callbacks will be defined individually per menu option
			-- technically i think i wrote colorpicker to allow not defining them at all to start? eh better safe than sorry
			
			local params = {
				palettes = self:GetColorPickerPalettes(),
				done_callback = clbk_dummy,
				changed_callback = clbk_dummy
			}
			self._colorpicker = ColorPicker:new("kinetictrackers",params,nil)
		end
	end
end


function KineticTrackerCore:callback_show_dialogue_missing_colorpicker()
	local title = managers.localization:text("menu_kitr_missing_dependency_colorpicker_title")
	local desc = managers.localization:text("menu_kitr_missing_dependency_colorpicker_desc")
	QuickMenu:new(title,desc,
		{
			{
				text = managers.localization:text("menu_ok")
			}
		},
		true
	)
end



-------------------------------------------------------------
--*********************    HUD/Workspace    *********************--
-------------------------------------------------------------
function KineticTrackerCore:CreateHUD()
	if not managers.gui_data then return end
	if alive(self._panel) then return end
	
	self._ws = self._ws or managers.gui_data:create_fullscreen_workspace()
	self._ws:panel():set_layer(1000) -- draw on top of basically everything
	
	local x = self.settings.buffs_x
	local y = self.settings.buffs_y
	local w = self.settings.buffs_w
	local h = self.settings.buffs_h
	local resizer_w = 64
	local resizer_h = 64
	
	
	self._panel = self._ws:panel():panel({
		name = "kt_panel_master",
		x = x,
		y = y,
		w = w,
		h = h,
		layer = 3
	})
	
	local customize_area = self._panel:panel({
		name = "customize_area",
		valign = "grow",
		halign = "grow",
		visible = false,
		layer = -4
	})
	self._customize_panel = customize_area
	
	customize_area:text({
		name = "customize_area_label",
		text = managers.localization:text("dialog_kitr_customize_preview_body"),
		font = tweak_data.hud_players.ammo_font,
		font_size = 12,
		vertical = "center",
		align = "center",
		valign = "grow",
		halign = "grow",
		wrap = nil,
		alpha = 0.75,
		layer = -2
	})
	
	
	local drag_rect = customize_area:rect({
		name = "rect",
		color = Color.white,
		valign = "grow",
		halign = "grow",
		alpha = 0.15,
		layer = 1
	})
	local function populate_resizer(panel,text)
		panel:text({
			name = "label",
			text = text,
			font = tweak_data.hud_players.ammo_font,
			font_size = 24,
			vertical = "center",
			align = "center",
			valign = "grow",
			halign = nil,
			wrap = true,
			layer = -2
		})
		panel:rect({
			name = "rect",
			valign = "grow",
			halign = "grow",
			color = Color(1,1,0.5),
			alpha = 0.5,
			layer = -3
		})
	end
	
	local resize_left = customize_area:panel({
		name = "resize_left",
		halign = "left",
		valign = "center",
		w = resizer_w,
		h = resizer_h,
		x = 0,
		y = (h - resizer_h) / 2,
		layer = -3
	})
	populate_resizer(resize_left,"<")
	
	local resize_right = customize_area:panel({
		name = "resize_right",
		halign = "right",
		valign = "center",
		w = resizer_w,
		h = resizer_h,
		x = w - resizer_w,
		y = (h - resizer_h) / 2,
		layer = -3
	})
	populate_resizer(resize_right,">")
	
	local resize_top = customize_area:panel({
		name = "resize_top",
		halign = "center",
		valign = "top",
		w = resizer_w,
		h = resizer_h,
		x = (w - resizer_w)/2,
		y = 0,
		layer = -3
	})
	populate_resizer(resize_top,"^")
	
	local resize_bottom = customize_area:panel({
		name = "resize_bottom",
		halign = "center",
		valign = "bottom",
		w = resizer_w,
		h = resizer_h,
		x = (w - resizer_w)/2,
		y = (h-resizer_h),
		layer = -3
	})
	populate_resizer(resize_bottom,"v")
	
	local resize_topleft = customize_area:panel({
		name = "resize_topleft",
		halign = "left",
		valign = "top",
		w = resizer_w,
		h = resizer_h,
		x = 0,
		y = 0,
		layer = -3
	})
	populate_resizer(resize_topleft,"o")
	
	local resize_topright = customize_area:panel({
		name = "resize_topright",
		halign = "right",
		valign = "top",
		w = resizer_w,
		h = resizer_h,
		x = w - resizer_w,
		y = 0,
		layer = -3
	})
	populate_resizer(resize_topright,"o")
	
	local resize_bottomleft = customize_area:panel({
		name = "resize_bottomleft",
		halign = "left",
		valign = "bottom",
		w = resizer_w,
		h = resizer_h,
		x = 0,
		y = h - resizer_h,
		layer = -3
	})
	populate_resizer(resize_bottomleft,"o")
	
	local resize_bottomright = customize_area:panel({
		name = "resize_bottomright",
		halign = "right",
		valign = "bottom",
		w = resizer_w,
		h = resizer_h,
		x = w - resizer_w,
		y = h - resizer_h,
		layer = -3
	})
	populate_resizer(resize_bottomright,"o")
	
	if self._event_handler then
		self._event_handler:RemovePanel()
		self._event_handler:SetPanel(self._panel)
		self._event_handler:RecreateBuffGuis()
	end
	if self._preview_event_handler then
		self._preview_event_handler:RemovePanel()
		self._preview_event_handler:SetPanel(self._panel)
		self._preview_event_handler:RecreateBuffGuis()
	end
end

function KineticTrackerCore.CreateBGBox(parent,params,panel_config,child_config)
	local w = (params and params.w) or parent:w()
	local h = (params and params.h) or parent:h()
	local panel = parent:panel({
		name = "bgbox",
		x = params.x or nil,
		y = params.y or nil,
		w = w,
		h = h,
		alpha = 0.5, --default; overridden from panel config
		layer = -1
	})
	if panel_config then
		panel:configure(panel_config)
	end
	
	--local tile_w_scale = params and (params.w_scale or params.scale) or 1
	--local tile_h_scale = params and (params.h_scale or params.scale) or 1
	
	-- individual tile sizes in texture file
	local RAW_BITMAP_W = 16
	local RAW_BITMAP_H = 16
	
	local tile_w = params and (params.w or params.tile_size) or RAW_BITMAP_W -- or (tile_w_scale * RAW_BITMAP_W)
	local tile_h = params and (params.h or params.tile_size) or RAW_BITMAP_H -- or (tile_h_scale * RAW_BITMAP_H)
	
	local hor_size = w - (tile_w + tile_w)
	local ver_size = h - (tile_h + tile_h)
	
	local color = params.color or Color.black
	local texture = "guis/textures/closedcaptions_bgbox_atlas" 
	local corner_topleft = panel:bitmap({
		name = "corner_topleft",
		x = 0,
		y = 0,
		w = tile_w,
		h = tile_h,
		valign = "top",
		halign = "left",
		color = color,
		texture = texture,
		texture_rect = {
			0,0,
			RAW_BITMAP_W,RAW_BITMAP_H
		}
	})
	local corner_bottomleft = panel:bitmap({
		name = "corner_bottomleft",
		x = 0,
		y = h - tile_h,
		w = tile_w,
		h = tile_h,
		valign = "bottom",
		halign = "left",
		color = color,
		texture = texture,
		texture_rect = {
			0,RAW_BITMAP_H,
			RAW_BITMAP_W,-RAW_BITMAP_H
		}
	})
	local corner_topright = panel:bitmap({
		name = "corner_topright",
		x = w - tile_w,
		y = 0,
		w = tile_w,
		h = tile_h,
		valign = "top",
		halign = "right",
		color = color,
		texture = texture,
		texture_rect = {
			RAW_BITMAP_W,0,
			-RAW_BITMAP_W,RAW_BITMAP_H
		}
	})
	local corner_bottomright = panel:bitmap({
		name = "corner_bottomright",
		x = w - tile_w,
		y = h - tile_h,
		w = tile_w,
		h = tile_h,
		valign = "bottom",
		halign = "right",
		color = color,
		texture = texture,
		texture_rect = {
			RAW_BITMAP_W,RAW_BITMAP_H,
			-RAW_BITMAP_W,-RAW_BITMAP_H
		}
	})
	local edge_left = panel:bitmap({
		name = "edge_left",
		x = 0,
		y = tile_h,
		w = tile_w,
		h = ver_size,
		valign = "grow",
		halign = "left",
		color = color,
		texture = texture,
		texture_rect = {
			0,RAW_BITMAP_H,
			RAW_BITMAP_W,RAW_BITMAP_H
		}
	})
	local edge_right = panel:bitmap({
		name = "edge_right",
		x = w - tile_w,
		y = tile_h,
		w = tile_w,
		h = ver_size,
		valign = "grow",
		halign = "right",
		texture = texture,
		color = color,
		texture_rect = {
			RAW_BITMAP_W,RAW_BITMAP_H,
			-RAW_BITMAP_W,RAW_BITMAP_H
		}
	})
	local edge_top = panel:bitmap({
		name = "edge_top",
		x = tile_w,
		y = 0,
		w = hor_size,
		h = tile_h,
		valign = "top",
		halign = "grow",
		color = color,
		texture = texture,
		texture_rect = {
			RAW_BITMAP_W,0,
			RAW_BITMAP_W,RAW_BITMAP_H
		}
	})
	local edge_bottom = panel:bitmap({
		name = "edge_bottom",
		x = tile_w,
		y = h - tile_h,
		w = hor_size,
		h = tile_h,
		valign = "bottom",
		halign = "grow",
		color = color,
		texture = texture,
		texture_rect = {
			RAW_BITMAP_W,RAW_BITMAP_H,
			RAW_BITMAP_W,-RAW_BITMAP_H
		}
	})
	
	local center = panel:bitmap({
		name = "center",
		x = tile_w,
		y = tile_h,
		w = hor_size,
		h = ver_size,
		valign = "grow",
		halign = "grow",
		color = color,
		texture = texture,
		texture_rect = {
			RAW_BITMAP_W,RAW_BITMAP_H,
			RAW_BITMAP_W,-RAW_BITMAP_H
		}
	})
	
	if child_config then
		corner_topleft:configure(child_config)
		corner_bottomleft:configure(child_config)
		corner_topright:configure(child_config)
		corner_bottomright:configure(child_config)
		edge_left:configure(child_config)
		edge_right:configure(child_config)
		edge_top:configure(child_config)
		edge_bottom:configure(child_config)
		center:configure(child_config)
	end
	
	return panel
end

function KineticTrackerCore:CreateCustomizePanel()
	if not alive(self._customize_panel) then
		if alive(self._panel) then
			self._customize_panel = self._panel:panel({
				name = "customize_panel",
				layer = 3
			})
		end
	end
	return self._customize_panel
end

function KineticTrackerCore:HideCustomizePanel()
	if self._customize_panel then
		self._customize_panel:hide()
	end
end

function KineticTrackerCore:ShowCustomizePanel()
	if self._customize_panel then
		self._customize_panel:show()
	end
end





function KineticTrackerCore:CreatePreviewPanel()
	if not (self._preview_panel and alive(self._preview_panel)) then
		local parent_panel = self._ws and self._ws:panel()
		if alive(parent_panel) then
			self._preview_panel = parent_panel:panel({
				name = "preview_panel",
				layer = 1000,
				valign = "grow",
				halign = "grow"
			})
			local preview_text = self._preview_panel:text({
				name = "preview_text",
				text = managers.localization:text("menu_kitr_preview_buff_title"),
				font = tweak_data.hud.medium_font,
				font_size = tweak_data.hud.medium_font,
				align = "left",
				vertical = "top",
				valign = "grow",
				halign = "grow",
				color = Color.white,
				blend_mode = "normal",
				x = self._preview_panel:w()/2,
				y = 24,
				alpha = 1,
				layer = 2
			})
			-- todo create keybind prompt "press X to start/stop click+drag customization"
			
			preview_text:animate(function(o)
				local t = 0
				while true do 
					t = t + coroutine.yield()
					o:set_alpha((3+math.cos(t * 180))/4)
				end
			end)
			
			local preview_bg = self._preview_panel:rect({
				name = "preview_bg",
				color = Color.black,
				alpha = 0.66,
				valign = "grow",
				halign = "grow",
				w = 1,
				h = 1
			})
			local x,y,w,h = preview_text:text_rect()
			local wmargin = 6
			local hmargin = 4
			preview_bg:set_size(w+wmargin+wmargin,h+hmargin+hmargin)
			preview_bg:set_position(x-wmargin,y-hmargin)
			
			local blur_bg = self._preview_panel:bitmap({
				name = "blur_bg",
				color = Color.white,
				layer = 0,
--				w = self._preview_panel:w(),
--				h = self._preview_panel:h(),
				valign = "grow",
				halign = "grow",
				texture = "guis/textures/test_blur_df",
				render_template = "VertexColorTexturedBlur3D",
				visible = false -- only show when customizing area
			})
			
		end
	end
	return self._preview_panel
end

function KineticTrackerCore:HidePreviewPanel()
	if alive(self._preview_panel) then
		self._preview_panel:hide()
	end
end

function KineticTrackerCore:ShowPreviewPanel()
	if alive(self._preview_panel) then
		self._preview_panel:hide()
	end
end

function KineticTrackerCore:RemovePreviewPanel()
	if self._preview_panel and alive(self._preview_panel) then
		self._preview_panel:parent():remove(self._preview_panel)
	end
	self._preview_panel = nil
end

function KineticTrackerCore:ClearBuffPreview()
	if self._preview_event_handler then
		self._preview_event_handler:ClearBuffs()
	end
end

function KineticTrackerCore:callback_on_buffmenu_focus_changed(buff_id,menucallbackhandler,focus)
	if focus then
		local buff_preview_panel = self:CreatePreviewPanel()
		if alive(buff_preview_panel) then
			if self._preview_event_handler then
				self._preview_event_handler:SetPanel(buff_preview_panel)
				self._preview_event_handler:RecreateBuffGuis()
				self:AddUpdater("previeweventhandler_upd",callback(self._preview_event_handler,self._preview_event_handler,"Update"),false,false,true)
				if buff_id then
					self:CreateBuffPreview(buff_id)
				end
			else
				self:Log("Could not create buff preview - BuffManager is not instantiated!",{color=Color.red})
			end
		end
	else
		if self._preview_event_handler then
			self._preview_event_handler:ClearBuffs()
			self._preview_event_handler:RemovePanel()
		end
		self:RemovePreviewPanel()
		self:RemoveUpdater("previeweventhandler_upd",true,true,true)
	end
end


function KineticTrackerCore:CreateBuffPreview(buff_id,peer_id,force_recreate)
	if self._preview_event_handler then
		local settings = self.settings
		local buff_tweakdata = self._buff_tweakdata[buff_id]
		local buff_settings = self.buff_settings[buff_id]
		
		local preview_data = buff_tweakdata.preview_data or {}
		local preview_values = {user_data = preview_data.user_data}
		
		local menu_options = buff_tweakdata.menu_options
		if menu_options then
			preview_values.value = preview_data.value or (menu_options.value_threshold_upper and menu_options.value_threshold_upper.max) or 1
			if buff_tweakdata.show_timer then
				local total_t = preview_data.total_t or menu_options.timer_flashing_threshold and menu_options.timer_flashing_threshold.max or 10
				preview_values.total_t = total_t
				preview_values.end_t = Application:time() + total_t
			end
		end
		
		if not buff_settings.enabled then
			self._preview_event_handler:RemoveBuff(buff_id,peer_id,false)
			return
		end
		-- if self._preview_event_handler:GetBuff(buff_id,peer_id) then end
		
		local new_buff = self._preview_event_handler:AddBuff(
			buff_id,
			{
				value = preview_values.value,
				end_t = preview_values.end_t,
				total_t = preview_values.total_t,
				user_data = preview_values.user_data,
				visible = true
			},
			false,
			peer_id or preview_values.peer_id
		)
		
		if force_recreate and not new_buff then
			-- if buff already existed, recreate it to reflect a change in color
			local buff = self._preview_event_handler:GetBuff(buff_id,peer_id)
			if buff then
				buff:recreate_gui(1) -- todo get style index
			end
		end
		
	end
end

function KineticTrackerCore:CreateRandomBuffPreview()
	local all_buffs = {}
	for k,v in pairs(self._buff_tweakdata) do 
		if not v.disabled and self.buff_settings[k] and self.buff_settings[k].enabled then
			table.insert(all_buffs,k)
		end
	end
	
	local buff_id = table.random(all_buffs)
	
	return self:CreateBuffPreview(buff_id,nil,nil)
end

function KineticTrackerCore:RealignHUD()
	if self._event_handler then
		self._event_handler:SortBuffs()
	end
	if self._preview_event_handler then
		self._preview_event_handler:SortBuffs()
	end
end

-------------------------------------------------------------
--********************* Customization Dialog Box *********************--
-------------------------------------------------------------
function KineticTrackerCore:CreateCustomizeDialog()
	if not alive(self._panel) then
		self:CreateHUD()
	end
	if alive(self._panel) and not self._window_instance then
		local dialog_data = {
			parent = self,
			id = "KineticTrackersCustomize",
			title = managers.localization:text("dialog_kitr_customize_window_title"),
			desc = managers.localization:text("dialog_kitr_customize_window_desc"),
			text = "placeholder text",
			settings = self.settings,
			default_settings = self.default_settings,
			create_bgbox_callback = self.CreateBGBox,
			bgbox_params = {tile_size=8},
			bgbox_tile_config = {color=Color(0,0,0)},
			bgbox_panel_config = {alpha=0.5,valign=nil,halign=nil},
--			panel = self._customize_panel,
			target_panel = self._panel,
			customize_panel = self._customize_panel,
			save_settings_callback = callback(self,self,"SaveSettings"),
			realign_hud_callback = callback(self,self,"RealignHUD"),
			clear_sample_callback = callback(self,self,"ClearBuffPreview"),
			add_sample_callback = callback(self,self,"CreateRandomBuffPreview"),
			workspace = self._ws,
			button_list = {} --not used
		}
		local dialog_class = self:require("classes/HUDPlacementCustomizeDialog")
		self._window_instance = dialog_class:new(managers.system_menu,dialog_data)
	end
end

function KineticTrackerCore:ShowCustomizeDialog()
	if self._window_instance then
		managers.system_menu:_show_instance(self._window_instance,true)
		if alive(self._preview_panel) then
			self._preview_panel:child("blur_bg"):show()
		end
		if self._preview_event_handler then
			self._preview_event_handler:SetPreviewAreaVisible(true)
		end
		if self._event_handler then
			self._event_handler:SetPreviewAreaVisible(true)
		end
	end
end
function KineticTrackerCore:HideCustomizeDialog()
	if self._window_instance then
		self._window_instance:hide()
		if alive(self._preview_panel) then
			self._preview_panel:child("blur_bg"):hide()
		end
		if self._preview_event_handler then
			self._preview_event_handler:SetPreviewAreaVisible(false)
		end
		if self._event_handler then
			self._event_handler:SetPreviewAreaVisible(false)
		end
	end
end
function KineticTrackerCore:ToggleCustomizeDialog()
	if not self._window_instance then
		self:CreateCustomizeDialog()
		-- attempt to create the window instance
	end
	if self._window_instance then
		local state = not self._window_instance:visible()
		if state then 
			self:ShowCustomizeDialog()
		else
			self:HideCustomizeDialog()
		end
	else
		self:Log("No window instance to toggle",{color=Color.red})
	end
end


Hooks:Add("GameSetupUpdate","kinetictrackers_updateunpaused",callback(KineticTrackerCore,KineticTrackerCore,"UpdateUnpaused"))
Hooks:Add("GameSetupPausedUpdate","kinetictrackers_updatepaused",callback(KineticTrackerCore,KineticTrackerCore,"UpdatePaused"))
Hooks:Add("MenuUpdate","kinetictrackers_updatemenu",callback(KineticTrackerCore,KineticTrackerCore,"UpdateMenu"))
Hooks:Add("BaseNetworkSessionOnLoadComplete","kinetictrackers_onloadcomplete",callback(KineticTrackerCore,KineticTrackerCore,"CreateHUD"))
