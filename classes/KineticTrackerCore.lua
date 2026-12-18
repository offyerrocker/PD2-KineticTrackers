

--[[
TODO


-- refresh stale BuffHandlerBase._clbk_format_time after settings changed

-- customize dialog
-- figure out how style addons will work

-- modules:
	KineticTrackerCore:ResetBuffSettings()
	
	- module should have:
		- default settings table
		- localization folder
		- handlers for each buff






NOTES


	game code event happens ->
	data passed to event handler ->
	event handler gets buff id from data ->
	event handler creates buffhandler instance ->
	buffhandler.init() or generic_buffhandler.init()



	need to solve: how to validate buff before creating instance?
	.validate() static method or similar?





-- REWRITE COUNT OF SHAME:
-- 6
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
	14886695, -- "e32727",
	14910759, -- "e38527",
	14934823, -- "e3e327",
	14886789, -- "e32785",
	14886883, -- "e327e3",
	13951783, -- "d4e327",
	07791399, -- "76e327",
	02614070, -- "27e336",
	14914599, -- "e39427",
	14890535, -- "e33627",
	03203879, -- "30e327",
	02614140, -- "27e37c",
	02614234, -- "27e3da",
	09364263, -- "8ee327",
	14932519, -- "e3da27",
	02602723, -- "27b6e3",
	02578659, -- "2758e3",
	05515235, -- "5427e3",
	02614194, -- "27e3b2",
	02614100, -- "27e354",
	08988643, -- "8927e3",
	14886879, -- "e327df",
	14886785, -- "e32781",
	02828259, -- "2b27e3",
	02589155  -- "2781e3"
}

-- general, overhaul-agnostic settings for the mod
KineticTrackerCore.default_settings = {
	logs_enabled = true,
	
	-- main buff area 
	buffs_x = 0, -- left coordinate position
	buffs_y = 0, -- top coordinate position
	buffs_w = 1000, -- width
	buffs_h = 700, -- height
	buffs_orientation = 1, -- anchor index: int [1-12]
	
	-- visual style for individual buff gui items
	buffitem_style = 1, -- 1: destiny 2 style; 2: warframe style
	
	
	-- "Toast" is the spawn position for a newly procc'd buff object,
	-- presented so that the player can see a newly added buff before it's added to the ui soup that is the main buffs area
	toast_x = 200, -- center x
	toast_y = 200, -- center y
	toast_timer = 1, -- amount of time for the toast to linger in its spawn position before joining the main buffs area
--	toast_style = 1, -- 1: icon only, 2: icon and text
	
	
	buff_color_value_normal = 0xffffff, -- value label color default
	buff_color_value_full = 0xffd700, -- value label color when the value has reached its max
	buff_color_timer_normal = 0xffffff, -- timer label color default
	buff_color_timer_cooldown = 0xff5050, -- timer label color when the buff is a cooldown (or is a negative trait such as winters/flashbang)
	
	
	-- fallback settings for buffs (can optionally be overridden by individual buff settings)
	global_timer_minutes_display = 1,
	global_timer_precision_places = 2,
	global_timer_precision_threshold = 3, -- (lookup index) under this threshold, the timer will start showing decimal precision (if timer_precision_places is enabled). 1: never, 2: 3s, 3: 5s, 4: 10s, 5: always
	global_timer_flashing_mode = 1, -- flash when: 1: under threshold. 2: always. 3: never.
	global_timer_flashing_threshold = 3, -- if timer is under this amount and flashing mode is 1, do flash
	
	timer_flashing_speed = 1, -- global setting only, no individual setting
	palettes = table.deep_map_copy(KineticTrackerCore.default_palettes),
	
	
	language_name = "en.json"
}

KineticTrackerCore.settings = table.deep_map_copy(KineticTrackerCore.default_settings)
-- individual settings for each and every buff; populated after KT determines which overhaul is installed (and therefore whether to load overhaul-specific buff behavior handlers)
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
			
			if buff_data.show_value then 
				buff_setting.use_value_color_override = buff_data.menu_options.use_value_color_override and true or false
				set_default_value(buff_setting,buff_data,"buff_color_value_normal")
				if buff_data.menu_options.value_threshold_upper then
					assert(type(buff_data.menu_options.value_threshold_upper) == "table",string.format("KineticTrackerCore: Invalid value_threshold_upper, module [%s], buff_id [%s]: Must be table",module_id,buff_id))
					set_default_value(buff_setting,buff_data,"buff_color_value_full")
					set_default_value(buff_setting,buff_data,"value_threshold_upper") -- minimum for value to use "full" color
				end
				if buff_data.menu_options.value_threshold_lower then
					assert(type(buff_data.menu_options.value_threshold_lower) == "table",string.format("KineticTrackerCore: Invalid value_threshold_lower, module [%s], buff_id [%s]: Must be table",module_id,buff_id))
					set_default_value(buff_setting,buff_data,"value_threshold_lower") -- minimum for value to show up
				end
				
				
			end
			
			if buff_data.show_timer then
				set_default_value(buff_setting,buff_data,"timer_enabled")
				buff_setting.use_timer_override = buff_data.menu_options.use_timer_override and true or false -- override global timer settings
				if buff_data.is_cooldown then
					buff_setting.buff_color_timer_normal = default_settings.buff_color_timer_cooldown
				else
					buff_setting.buff_color_timer_normal = default_settings.buff_color_timer_normal
				end
				
			
				buff_setting.use_timer_override = buff_data.menu_options.use_timer_override and true or false -- override global timer settings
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

-- todo
function KineticTrackerCore:ResetBuffSettings()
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
		is_in_game = is_in_game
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
		buff_lookups = self._buff_id_lookups,
		is_in_game = false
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
	for id,cb in pairs(self._updaters.unpaused) do 
		cb(t,dt)
	end
end

function KineticTrackerCore:UpdatePaused(t,dt)
	for id,cb in pairs(self._updaters.paused) do 
		cb(t,dt)
	end
end

function KineticTrackerCore:UpdateMenu(t,dt)
	for id,cb in pairs(self._updaters.menu) do 
		cb(t,dt)
	end
end

Hooks:Add("GameSetupUpdate","kinetictrackers_updateunpaused",callback(KineticTrackerCore,KineticTrackerCore,"UpdateUnpaused"))
Hooks:Add("GameSetupPausedUpdate","kinetictrackers_updatepaused",callback(KineticTrackerCore,KineticTrackerCore,"UpdatePaused"))
Hooks:Add("MenuUpdate","kinetictrackers_updatemenu",callback(KineticTrackerCore,KineticTrackerCore,"UpdateMenu"))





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
			focus_changed_callback_name = nil,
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
			focus_changed_callback_name = nil,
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
			focus_changed_callback_name = nil,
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



function KineticTrackerCore:CreatePreviewPanel()
	if not (self._preview_panel and alive(self._preview_panel)) then
		local ws = managers.menu_component and managers.menu_component._fullscreen_ws
		if ws then
			self._preview_panel = ws:panel():panel({
				name = "preview_panel",
				layer = 1000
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
				x = 550,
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
				w = 0,
				h = 0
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
				w = self._preview_panel:w(),
				h = self._preview_panel:h(),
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

function KineticTrackerCore:RemovePreviewPanel()
	if self._preview_panel and alive(self._preview_panel) then
		self._preview_panel:parent():remove(self._preview_panel)
	end
	self._preview_panel = nil
end


function KineticTrackerCore:callback_on_buffmenu_focus_changed(buff_id,menucallbackhandler,focus)
	if focus then
		local buff_preview_panel = self:CreatePreviewPanel()
		if alive(buff_preview_panel) then
			if self._preview_event_handler then
				self._preview_event_handler:SetPanel(buff_preview_panel)
				self._preview_event_handler:RecreateBuffGuis()
				self:AddUpdater("previeweventhandler_upd",callback(self._preview_event_handler,self._preview_event_handler,"Update"),false,false,true)
				self:CreateBuffPreview(buff_id)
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
			preview_values.value = preview_data.value or (menu_options.value_threshold_upper and menu_options.value_threshold_upper.max) or (menu_options.value_threshold_lower and menu_options.value_threshold_lower.max) or 1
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





-- ============================== Customization Dialog Box
function KineticTrackerCore:CreateCustomizeDialog()
--[[
	local dialog_data = {
		parent = self,
		id = "ClosedCaptionsCustomize",
		title = managers.localization:text("dialog_closedcaptions_customize_window_title"),
		desc = managers.localization:text("dialog_closedcaptions_customize_window_desc"),
		text = "placeholder text",
		settings = self.settings,
		save_settings_callback = callback(self,self,"SaveSettings"),
		realign_hud_callback = callback(self,self,"RealignAllPanels"),
--		clear_captions_callback = callback(self,self,"ClearAllSubtitles"),
--		test_captions_callback = callback(self,self,"AddTestSubtitles"),
		workspace = self._ws,
		button_list = {} --not used
	}
	local dialog_class = self:require("classes/HUDPlacementCustomizeDialog")
	self._window_instance = dialog_class:new(managers.system_menu,dialog_data)
	--]]
end

function KineticTrackerCore:ShowCustomizeDialog()
	if self._window_instance then
		managers.system_menu:_show_instance(self._window_instance,true)
	end
end
function KineticTrackerCore:HideCustomizeDialog()
	if self._window_instance then
		self._window_instance:hide()
	end
end
function KineticTrackerCore:ToggleCustomizeDialog()
	if self._window_instance then
		local state = not self._window_instance:visible()
		if state then 
			self:ShowCustomizeDialog()
		else
			self:HideCustomizeDialog()
		end
	end
end













do return end






--[[
	todo:
	
	screw it.
	let's make a buff handler for every individual buff. 
	they're all logically implemented differently anyway so there's no point in trying to codify and standardize them when that runs the risk of inaccurate polling
	(particularly with mods that might mess with the buff)
	
	
	
	
	
	- pcall the data loading in case of corrupt settings file (which is very possible with the size + complexity of the serialized buff_settings table)
	
	- "show timer" buff setting not being respected in preview
	
	-- global settings are a mess. unintuitive to have to navigate to a different menu to preview timer flashing speed changes etc, inherit global settings etc.
	
	- steal my own click+drag customization from closed captions (which stole it from console)
	
	
	
	-- spawn position, linger time on screen slider
	- phase out quickanimate
		- previews rely on diesel Gui animate(), but coroutines update with dt of 0 in offline paused
	
	- disable buff on menu change (menumanager:193)
	-- priority order updaters
	
	- tracking other stuff?
		- stamina tracking? perhaps...
		- drills? prob not
		- enemies? prob not 
		- loot? prob not
	- hud edit mode
	- tcd/resto buff tracking
	- aced param on add buff, to add the aced symbol (eg second wind)
	- mutually exclusive/overriding buffs
		- eg. berserker aced over berserker
	- duplicate buffs 
		overdog from infil/socio
		invuln from armorer/anarchist
	- variable value upper threshold
		ex president stored health (max is dependent on armor)
		maniac stacks
	- self-refreshing timers that should not be removed on expiry
		anarchist blitzkrieg bop
	- delayed damage 12s timer
	- finish setting implementation
	- finish buff implementation
	- value thresholds
	- value styling
		x1
		+1
		1%
		(see below)
	- progress radial
	
	
	-- buff abstraction class (deserialized/expanded buff data) with methods for setting instance/variant data
	
	-- optimize potentially repeated calls within one frame (eg set_damage_absorption) to queue a sum calculation at the end of the frame;
		-- could result in one-frame stale data
	--]]
	
	
	
	
	
	
	--[[
	
	#1 priority
		straighten out data schema for displayed buff values
		
		buffs can have:
		any number of values? (case-specific)
			1 value: display value (format with display_format)
			2 dissimilar values: display values 
		zero or more timers
			0: don't display or save a timer
			1: save a timer value 
			2+: multi-timer visual only bar
	
		
		any values related to the buff item display should be stored in the buff_data
		this will allow the items to be recreated midgame
		
		
		per-buff display settings are saved to settings
		buff_display_setting is an extraneous table generated from per-buff display settings overlaid onto settings
		this allows "unchanged" values where a player can choose to have global settings (like ACH) which can be overridden on a per-buff basis
		
	keybind to enter edit mode, a la hunterpie
		* click+drag/resize buffs window 
		
	
	add item style option (link Holder's update and Item:new() call to global style setting)
	add buff name popup per buff on first activation
		use the rotation trick to bypass clipping?
	add multi-value display (mainly for biker/grinder)
	add optional border around buffs:
		* circle
		* square
		* triangle (EXTREMELY SPICY)
		* custom?
	show stacks option vs show value option	
	fix trigger happy/desperado proc (procs on any hit)
	fix for cases where buff properties are "added" although they are not active and do not have a valid buff display
		fix bloodthirst proc ("blank" buff always added)
	sort menu items by tree/alphabetical?
	
	
	custom buff icon sets?
		
		
		
	thinking about making options per-	specifically now.
	
	
	
	different display modes for buffs overall:
		style:
			warframe (icons)
			destiny (list)
		transform:
			size (scale mul)
	
	for updating values:
		upd_func
	for changing values or timers in cases where the add/proc hook matches the schema but value does not (eg. mul is a reciprocal, timer is a direct duration value, value is 1-n instead)
		modify_value_func 
		modify_timer_func 
	for getting the display string from one or more buff values:
		format_values_func
	
	
	
	buff customization menus:
		global:
			time format:
				display :
					A) minutes:seconds (1:30)
					B) seconds (90)
				float precision (xx.yy or just xx)
				append seconds "s"
			value format?
				stack style:
					A) Burdened by Riches x2
				mul style:
					A) Berserker x0.15
					B) Berserker x1.15
					C) Berserker +0.15
					D) Berserker +15%
					E) Berserker 15%
			flashing:
				enabled on/off
				use threshold on/off
				threshold (time left) 
				color 
			-master alpha?
				
		per buff:
			-enabled
			-timer enabled
			-threshold enabled
			-min threshold (hide if not greater than this value)
			
			-text color (both)
			-icon color
			-bg color
			-bg alpha
	
	options:
		- per-buff enable/disable
	
	buffs to be added:
		flashbang (timer)
		winters (multiplier)
		inspire basic cooldown (timer)
		inspire basic (timer)
		forced friendship (damage absorption from civs) (absorption amount)
		partners in crime (hp bonus/status)
		die hard (interaction dmg resist; should be aggregated)
		bullseye cooldown (timer)
		fully loaded (stacking chance)
		chameleon (omniscience)
		unseen_strike (activation timer, duration timer)
		swan song (timer)
		messiah ready/messiah charges (status/stack)
		bloodthirst basic (melee damage increase)
		bloodthirst aced (timer/50% faster reload speed)
		berserker basic/aced (ratio or melee/ranged bonus)
		
		marathon man (damage reduction in medium range of enemies)
		hostage situation (damage resistance per hostage)
		meat shield (increased threat when close to allies)
		reinforced armor (temporary invuln on armor break + cooldown)
		elusive (decreased threat when close to allies)
		tooth and claw (guaranteed armor regen timer after break)
		bag of tricks/luck of the irish/dutch courage (reduced target chance from crouching still)
		breath of fresh air (increased armor recovery rate when standing still
		overdog (damage resist when surrounded, stacking melee hit damage) (shared with sociopath)
		basic close combat
		life leech (melee hit restores health cooldown)
		tension (armor gate on kill cooldown)
		clean hit (health on melee kill cooldown)
		overdose (armor gate on medium range kill cooldown)
		medical supplies (health on ammo box pickup)
		ammo give out (ammo box team share)
		histamine (health on damage stacks)
		koi irezumi (armor recovery rate inverse to health)
		hebi irezumi (move speed inverse to health)
		point break (stored health per kill)
		excitement (hysteria stacks)
		blitzkrieg bop (armor regen timer)
		lust for life (armor on damage cooldown)
		prospect (health/armor on any crew kill)
		injector throwable duration/cooldown?
		smoke bomb (cooldown, in-screen effect)
		twitch (shot dodge cooldown)
		virtue (hip flask) + cooldown
		general delayed damage
		calm (4s countdown free delayed damage negation)
		gas dispenser tagged
		pocket ecm throwable
		kluge (dodge on kill while feedback active)
		leech throwable, temp invuln on healthgate
		leech throwable, temp invuln on healthgate
		
		copycat things?
		
		
	i probably don't want to implement:
		ammo efficiency (headshot counter)
			* not very necessary
		scavenger (kill counter)
			* not very necessary
		stockholm syndrome aced- hostage autotrade ready
			* only relevant when the player is dead; mod is designed to work when you are not dead
		stable shot
			* obvious proc conditions; minor impact to gameplay
		rifleman
			* obvious proc conditions; minor impact to gameplay
		far away
			* obvious proc conditions; minor impact to gameplay
		fire control
			* obvious proc conditions; minor impact to gameplay
		counterstrike
			* obvious proc conditions
	misc tracker features:
		drill timers
		camera loop timer (second chances)
		equipment timers (ecms)
		sentry trackers
	
	
	
	
	
	
	
	
	
	separate entries for combat_medic property and timed buff to avoid possible conflicts (in practice it's fine but i'd prefer it to be more waterproof)
	
	separate equipment trackers? (ecm timers, sentry ammo counts, num tripmines out)
	
	
	
	
--]]


-- static class

KineticTrackerCore = _G.KineticTrackerCore or {}


KineticTrackerCore._path = ModPath
KineticTrackerCore._options_path = ModPath .. "menu/menu_main.json"
KineticTrackerCore._default_localization_path = ModPath .. "loc/english.json"
KineticTrackerCore._save_path_base = SavePath
KineticTrackerCore._save_path_general = KineticTrackerCore._save_path_base .. "KineticTrackers_general.json"
KineticTrackerCore._save_path_buff_template = "KineticTrackers_buffs_$mode.json"
KineticTrackerCore.tweak_data = {
	buff_id_lookups = {},
	buffs = {}
}
KineticTrackerCore._require_libs = {} -- cached lua chunks from this mod's implementation of require via loadfile, keyed by path
KineticTrackerCore._overhaul_mode = nil -- string id of the overhaul currently installed: "crackdown", "resmod", or "vanilla"

KineticTrackerCore.default_palettes = {
	"e32727",
	"e38527",
	"e3e327",
	"e32785",
	"e327e3",
	
	"d4e327",
	"76e327",
	"27e336",
	"e39427",
	"e33627",
	
	"30e327",
	"27e37c",
	"27e3da",
	"8ee327",
	"e3da27",
	
	"27b6e3",
	"2758e3",
	"5427e3",
	"27e3b2",
	"27e354",
	
	"8927e3",
	"e327df",
	"e32781",
	"2b27e3",
	"2781e3"
}
KineticTrackerCore.default_settings = {
	logs_enabled = true,
	x = 0, -- buff panel x
	y = 0, -- buff panel y
	w = 1280, -- buff panel w
	h = 720, -- buff panel h
	orientation = 1, -- int [1-12]; see KineticTrackerHolder for more info
	
	buff_style = 1, -- 1: destiny 2 style; 2: warframe style
	
	buff_color_value_normal = "ffffff", -- value label color default
	buff_color_value_full = "ffd700", -- value label color when the value has reached its max
	buff_color_timer_normal = "ffffff", -- timer label color default
	buff_color_timer_cooldown = "ff5050", -- timer label color when the buff is a cooldown (or is a negative trait such as winters/flashbang)
	
	value_threshold_lower = 0, -- below this, do not show
	value_threshold_upper = 0, -- above this, do not show
	
	timer_enabled = true,
	timer_minutes_display = 1,
	timer_precision_places = 2,
	timer_precision_threshold = 3, -- (lookup index) under this threshold, the timer will start showing decimal precision (if timer_precision_places is enabled). 1: never, 2: 3s, 3: 5s, 4: 10s, 5: always
	timer_flashing_mode = 1, -- flash when: 1: under threshold. 2: always. 3: never.
	timer_flashing_threshold = 3, -- if timer is under this amount and flashing mode is 1, do flash
	
	timer_flashing_speed = 1, -- global setting only, no individual setting
	
	sort_by_priority = false,
	
	palettes = table.deep_map_copy(KineticTrackerCore.default_palettes),
	buffs = {
		TEMPLATE = {
			enabled = true,
			value_inherit_global = false, -- if false, use global settings instead
			value_threshold_lower = 0,
			value_threshold_upper = 0,
			
			timer_enabled = true,
			timer_inherit_global = false, -- if true, disregard the buff-specific settings and use the global setting
			timer_precision_places = 2,
			timer_precision_threshold = 5,
			timer_flashing_mode = 1,
			timer_flashing_threshold = 3
--			timer_flashing_speed = 1
		}
	}
}

-- all/global settings
KineticTrackerCore.settings = table.deep_map_copy(KineticTrackerCore.default_settings)

-- buff-specific settings (may vary by overhaul)
KineticTrackerCore.default_buff_settings = {}
KineticTrackerCore.buff_settings = {}


KineticTrackerCore._updaters = {
	unpaused = {}, -- from GameSetupUpdate hook
	paused = {}, -- from GameSetupPausedUpdate hook
	menu = {} -- from MenuUpdate hook
--	pm = {} -- from PlayerManager:update()
}

-- since buff behavior can theoretically be entirely different between overhauls
-- (particularly buffs with the same name but different effects)
-- this can cause crashing or other unexpected behavior;
-- therefore, settings (and in turn, settings) should be overhaul/balance specific

function KineticTrackerCore:GenerateBuffSettings(buff_tweakdata)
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
	
	for buff_id,buff_data in pairs(buff_tweakdata.buffs) do 
		if not buff_data.disabled then
			local buff_setting = {}
			
			set_default_value(buff_setting,buff_data,"enabled")
			
			if buff_data.show_value then 
				buff_setting.value_inherit_global = buff_data.menu_options.value_inherit_global
			
				set_default_value(buff_setting,buff_data,"value_threshold_lower")
				set_default_value(buff_setting,buff_data,"value_threshold_upper")
				
				set_default_value(buff_setting,buff_data,"buff_color_value_normal")
				set_default_value(buff_setting,buff_data,"buff_color_value_full")
				
			end
			
			if buff_data.show_timer then
				set_default_value(buff_setting,buff_data,"timer_enabled")
				buff_setting.timer_inherit_global = (buff_data.menu_options.timer_inherit_global == nil and true) or buff_data.menu_options.timer_inherit_global
				set_default_value(buff_setting,buff_data,"timer_minutes_display")
				set_default_value(buff_setting,buff_data,"timer_precision_places")
				set_default_value(buff_setting,buff_data,"timer_precision_threshold")
				set_default_value(buff_setting,buff_data,"timer_flashing_mode")
				set_default_value(buff_setting,buff_data,"timer_flashing_threshold")
				set_default_value(buff_setting,buff_data,"timer_flashing_speed")
				set_default_value(buff_setting,buff_data,"buff_color_timer_normal")
				set_default_value(buff_setting,buff_data,"buff_color_timer_cooldown")
			end
			
			buff_settings[buff_id] = buff_setting
		end
	end
	return buff_settings
end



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
			focus_changed_callback_name = nil,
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
			focus_changed_callback_name = nil,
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
		skilltree_mastermind = {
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
		skilltree_enforcer = {
			id = "menu_kitr_buff_category_skilltree_enforcer",
			title = "st_menu_enforcer",
			desc = "menu_kitr_buff_category_skilltree_enforcer_desc",
			parent = "menu_kitr_buff_category_skill",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "skilltree_mastermind",
			subposition = "after"
		},
		skilltree_technician = {
			id = "menu_kitr_buff_category_skilltree_technician",
			title = "st_menu_technician",
			desc = "menu_kitr_buff_category_skilltree_technician_desc",
			parent = "menu_kitr_buff_category_skill",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "skilltree_enforcer",
			subposition = "after"
		},
		skilltree_ghost = {
			id = "menu_kitr_buff_category_skilltree_ghost",
			title = "st_menu_ghost",
			desc = "menu_kitr_buff_category_skilltree_ghost_desc",
			parent = "menu_kitr_buff_category_skill",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "skilltree_technician",
			subposition = "after"
		},
		skilltree_fugitive = {
			id = "menu_kitr_buff_category_skilltree_fugitive",
			title = "st_menu_hoxton_pack",
			desc = "menu_kitr_buff_category_skilltree_fugitive_desc",
			parent = "menu_kitr_buff_category_skill",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "skilltree_ghost",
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
		perkdeck_crew_chief = {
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
		perkdeck_muscle = {
			id = "menu_kitr_buff_category_perkdeck_muscle",
			title = "menu_st_spec_2",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_crew_chief",
			subposition = "after"
		},
		perkdeck_armorer = {
			id = "menu_kitr_buff_category_perkdeck_armorer",
			title = "menu_st_spec_3",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_muscle",
			subposition = "after"
		},
		perkdeck_rogue = {
			id = "menu_kitr_buff_category_perkdeck_rogue",
			title = "menu_st_spec_4",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_armorer",
			subposition = "after"
		},
		perkdeck_hitman = {
			id = "menu_kitr_buff_category_perkdeck_hitman",
			title = "menu_st_spec_5",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_rogue",
			subposition = "after"
		}, 
		perkdeck_crook = { --doesn't have any perks to change
			disabled = true,
			id = "menu_kitr_buff_category_perkdeck_crook",
			title = "menu_st_spec_6",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_crook",
			subposition = "after"
		},
		perkdeck_burglar = {
			id = "menu_kitr_buff_category_perkdeck_burglar",
			title = "menu_st_spec_7",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_hitman",
			subposition = "after"
		},
		perkdeck_infiltrator = {
			id = "menu_kitr_buff_category_perkdeck_infiltrator",
			title = "menu_st_spec_8",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_burglar",
			subposition = "after"
		},
		perkdeck_sociopath = {
			id = "menu_kitr_buff_category_perkdeck_sociopath",
			title = "menu_st_spec_9",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_infiltrator",
			subposition = "after"
		},
		perkdeck_gambler = {
			id = "menu_kitr_buff_category_perkdeck_gambler",
			title = "menu_st_spec_10",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_sociopath",
			subposition = "after"
		},
		perkdeck_grinder = {
			id = "menu_kitr_buff_category_perkdeck_grinder",
			title = "menu_st_spec_11",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_gambler",
			subposition = "after"
		},
		perkdeck_yakuza = {
			id = "menu_kitr_buff_category_perkdeck_yakuza",
			title = "menu_st_spec_12",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_grinder",
			subposition = "after"
		},
		perkdeck_ex_president = {
			id = "menu_kitr_buff_category_perkdeck_ex_president",
			title = "menu_st_spec_13",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_yakuza",
			subposition = "after"
		},
		perkdeck_maniac = {
			id = "menu_kitr_buff_category_perkdeck_maniac",
			title = "menu_st_spec_14",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_ex_president",
			subposition = "after"
		},
		perkdeck_anarchist = {
			id = "menu_kitr_buff_category_perkdeck_anarchist",
			title = "menu_st_spec_15",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_maniac",
			subposition = "after"
		},
		perkdeck_biker = {
			id = "menu_kitr_buff_category_perkdeck_biker",
			title = "menu_st_spec_16",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_anarchist",
			subposition = "after"
		},
		perkdeck_kingpin = {
			id = "menu_kitr_buff_category_perkdeck_kingpin",
			title = "menu_st_spec_17",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_biker",
			subposition = "after"
		},
		perkdeck_sicario = {
			id = "menu_kitr_buff_category_perkdeck_sicario",
			title = "menu_st_spec_18",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_kingpin",
			subposition = "after"
		},
		perkdeck_stoic = {
			id = "menu_kitr_buff_category_perkdeck_stoic",
			title = "menu_st_spec_19",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_sicario",
			subposition = "after"
		},
		perkdeck_tag_team = {
			id = "menu_kitr_buff_category_perkdeck_tag_team",
			title = "menu_st_spec_20",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_stoic",
			subposition = "after"
		},
		perkdeck_hacker = {
			id = "menu_kitr_buff_category_perkdeck_hacker",
			title = "menu_st_spec_21",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_tag_team",
			subposition = "after"
		},
		perkdeck_leech = {
			id = "menu_kitr_buff_category_perkdeck_leech",
			title = "menu_st_spec_22",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_hacker",
			subposition = "after"
		},
		perkdeck_copycat = {
			id = "menu_kitr_buff_category_perkdeck_copycat",
			title = "menu_st_spec_23",
			desc = "menu_kitr_buff_category_perkdeck_generic_desc",
			parent = "menu_kitr_buff_category_perk",
			area_bg = nil,
			back_callback_name = nil,
			focus_changed_callback_name = nil,
			menu_position = "perkdeck_leech",
			subposition = "after"
		}
	},
	skilltree_lookup = { --ordered
		"skilltree_mastermind",
		"skilltree_enforcer",
		"skilltree_technician",
		"skilltree_ghost",
		"skilltree_fugitive"
	},
	perkdeck_lookup = { --ordered
		"perkdeck_crew_chief",
		"perkdeck_muscle",
		"perkdeck_armorer",
		"perkdeck_rogue",
		"perkdeck_hitman",
		"perkdeck_crook",
		"perkdeck_burglar",
		"perkdeck_infiltrator",
		"perkdeck_sociopath",
		"perkdeck_gambler",
		"perkdeck_grinder",
		"perkdeck_yakuza",
		"perkdeck_ex_president",
		"perkdeck_maniac",
		"perkdeck_anarchist",
		"perkdeck_biker",
		"perkdeck_kingpin",
		"perkdeck_sicario",
		"perkdeck_stoic",
		"perkdeck_tag_team",
		"perkdeck_hacker",
		"perkdeck_leech",
		"perkdeck_copycat"
	},
	buffs_lookup = { --indexed by string buff_id; populated on MenuManagerSetupCustomMenus
	}
}

KineticTrackerCore._preview_buffs = {}

-------------------------------------------------------------
--*********************    Utils   *********************--
-------------------------------------------------------------
	
function KineticTrackerCore:Log(s,...)
	if self:IsLoggingEnabled() then 
		if Console then 
			return Console:Log("KineticTrackerCore: " .. tostring(s), ...)
		else
			return log(s)
		end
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

function KineticTrackerCore.table_traverse(tbl,cb,record,current_depth,max_depth)
	current_depth = (current_depth and current_depth + 1) or 0
	max_depth = max_depth or 3
	if not record[tbl] then
		record[tbl] = true
		
		for k,v in pairs(tbl) do 
			if type(v) == "table" then
				if current_depth <= max_depth then
					traverse(v,cb,record,current_depth,max_depth)
				end
			else
				cb(k,v)
			end
		end
	end
end

function KineticTrackerCore.format_time(seconds,precision,show_minutes)

--	local style_index = 1
--	local item_styles = {
--		KineticTrackerItemDestiny,
--		KineticTrackerItemWarframe
--	}
--	self._item_style = item_styles[style_index]
--	self._item_style = self.STYLES[style_index]

	local str = ""
	local SECONDS_ABBREV_STR = "s"
	local seconds_format = "%02d"
	local minutes_format = "%02i"
	
	local precision_threshold = 5
	if precision >= 1 and seconds < precision_threshold then 
--		seconds_format = "%02." .. string.format("%i",precision) .. "f"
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

-------------------------------------------------------------
--*********************    I/O    *********************--
-------------------------------------------------------------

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
	else
		self:SaveSettings()
	end
end

function KineticTrackerCore:SaveBuffSettings()
	local save_path = self._save_path_base .. string.gsub(KineticTrackerCore._save_path_buff_template,"$mode",self:GetOverhaulMode())
	local file = io.open(save_path,"w+")
	if file then
		file:write(json.encode(self.buff_settings))
		file:close()
	end
end

function KineticTrackerCore:LoadBuffSettings(mode)
	local save_path = self._save_path_base .. string.gsub(KineticTrackerCore._save_path_buff_template,"$mode",mode)
	local file = io.open(save_path, "r")
	if file then
		for k, v in pairs(json.decode(file:read("*all"))) do
			self.buff_settings[k] = v
		end
	else
		self:SaveBuffSettings(mode)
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


-------------------------------------------------------------
--*********************    Getters    *********************--
-------------------------------------------------------------

function KineticTrackerCore:IsLoggingEnabled()
	return self.settings.logs_enabled
end

-------------------------------------------------------------
--*********************    Core functionality    *********************--
-------------------------------------------------------------

function KineticTrackerCore:Setup(_managers)
	_managers = _managers or _G.managers
	
	local KineticTrackerHolder = self:require("classes/KineticTrackerHolder")
	local holder = KineticTrackerHolder:new(self.settings,self.buff_settings,self.tweak_data)
	self._holder = holder
	self:AddUpdater("kinetictracker_update_holder",callback(holder,holder,"Update"),true,false,false,false)
	
	local KineticTrackerEventHandler = self:require("classes/KineticTrackerEventHandler")
	_managers.kinetictracker = KineticTrackerEventHandler:new(self.settings,self.tweak_data,holder)
	
	local QuickAnimate = self:require("classes/QuickAnimate")
--	self._animator = QuickAnimate:new("kinetictracker_animator",{parent = self,updater_type = QuickAnimate.updater_types.none,paused = false})
end

function KineticTrackerCore:OnAddUpdaters()
--	if self._animator then
--		self:AddUpdater("kinetictracker_update_animate",callback(self._animator,self._animator,"UpdateAnimate"),true,false,false)
--	end
end

--aced/basic/cooldown text is applied later, on MenuManagerSetupCustomMenus
function KineticTrackerCore:LoadBuffData(mode)
	local td
	if mode == "crackdown" then 
		td = {}
	elseif mode == "resmod" then
		td = {}
	else
		td = {
			buff_id_lookups = {
				property = {
					revive_damage_reduction = "combat_medic", --while reviving other player
					shock_and_awe_reload_multiplier = "lock_n_load",
					trigger_happy = "trigger_happy",
					desperado = "desperado",
					copr_risen = "leech",
					copr_risen_cooldown_added = "leech_cooldown",
					primary_reload_secondary_kills = "copycat_primarykills", -- stack counter
					secondary_reload_primary_kills = "copycat_secondarykills" -- stack counter
				},
				temporary_property = {
					revive_damage_reduction = "painkillers", --needs testing
					bloodthirst_reload_speed = "bloodthirst_aced"
				},
				temporary_upgrade = {
					temporary = {
						revive_damage_reduction = "combat_medic", --on revive other player
						single_shot_fast_reload = "aggressive_reload",
						overkill_damage_multiplier = "overkill",
						dmg_multiplier_outnumbered = "underdog_basic",
						dmg_dampener_outnumbered = "underdog_aced",
						dmg_dampener_outnumbered_strong = "overdog",
						dmg_dampener_close_contact = "basic_close_combat", --crew chief marathon man/infiltrator basic close combat/sociopath clean hit
						loose_ammo_restore_health = "ammo_box_pickup_health",
						loose_ammo_give_team = "ammo_box_pickup_share",
						damage_speed_multiplier = "second_wind",
						combat_medic_enter_steelsight_speed_multiplier = "combat_medic_steelsight_mul", --hidden steelsight speed bonus after reviving a teammate
						combat_medic_damage_multiplier = "combat_medic_damage_mul", --hidden damage bonus after reviving a teammate
						first_aid_damage_reduction = "quick_fix",
						revived_damage_resist = "up_you_go",
						increased_movement_speed = "running_from_death_aced",
						swap_weapon_faster = "running_from_death_basic_swap_speed",
						reload_weapon_faster = "running_from_death_basic_reload_speed",
						berserker_damage_multiplier = "swan_song",
						team_damage_speed_multiplier_received = "second_wind_aced", --second wind aced (from team)
						unseen_strike = "unseen_strike"
					}
				},
				cooldown_upgrade = {
					cooldown = {
						long_dis_revive = "inspire_aced_cooldown"
					}
				},
				assault = { -- not used
					vip = "winters_resistance"
				}
			},
			buffs = {
		--[[
				example_skill = {
					disabled = false, -- if true, this buff will not be displayed; useful for properties that I want to acknowledge (not log) but not display (eg if they're trivial or irrelevant)
					text_id = "", --the localization id for this buff; this will be used to generate the label for in-game, and the menu if not otherwise specified
					name_id = "", -- if specified, this overrides the text_id
					icon_data = {
						source = "skill", --skill, perk, or hud_icon
						skill_id = "sadfasdf", --skill name, or hud_icon name
						tree = 1 --skilltree (to sort in menu options)
					},
					callback_check_value = function(value)
					
					end,
					get_display_string = function(buff,value) -- buff_value is this table (whose key is "example_skill"); value may be any type, timer may be float or nil (depending on what's passed to the buff)
						return tostring(value)
					end,
					
					default_settings = { -- this is only used for setting generation
					-- this section is only used if show_timer is true
						enabled = true,
						value_threshold_lower = 0, -- at or below this value, do not show the buff
						value_threshold_upper = 0, -- at or above this value, use the "full" color
						buff_color_value_normal = "ffffff", -- default value color
						buff_color_value_full = "ffd700", -- value color if value is above "max" threshold
						buff_color_timer_normal = "ffffff", -- default timer color
						buff_color_timer_cooldown = "ff4040", -- timer color if buff is a "cooldown" type
						timer_enabled = true, -- bool
						timer_minutes_display = 1, -- 1: minutes, 2: seconds
						timer_precision_places = 1, -- 1: integer. 2: 1 decimal place. 3: 2 decimal places
						timer_flashing_mode = 1, -- flash when: 1: under threshold. 2: always. 3: never.
						timer_flashing_threshold = 5 -- if timer is under this amount and flashing mode is 1, do flash
					}
					-- 
				},
				example_perk = {
					disabled = false,
					text_id = "",
					source = "perk",
					icon_data = {
						source = "perk",
						tree = 1,
						card = 1
					}
				},
				
		--]]
				--misc "fake" statuses
				flashbang = {
					disabled = false,
					show_timer = true,
					show_value = false,
					source = "general",
					text_id = "menu_kitr_buff_flashbanged_title",
					name_id = nil, --overrides generated name_id
					desc_id = "menu_kitr_buff_flashbanged_desc",
					icon_data = {
						source = "perk",
						tree = 1,
						card = 1
					},
					is_aced = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_inherit_global = true,
						timer_precision_places = 2,
						timer_flashing_mode = 2
					},
					preview = {
						value = 1, -- placeholder
						timer = 5
					}
				},
				winters_resistance = {
					disabled = false,
					show_timer = false,
					show_value = true,
					source = "general",
					text_id = "menu_kitr_buff_winters_present_title",
					desc_id = "menu_kitr_buff_winters_present_desc",
					icon_data = {
						source = "perk",
						tree = 1,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					get_display_string = function(buff,value)
						return string.format("%i%%",value) --> eg 1%
					end,
					menu_options = {
						enabled = true,
						value_inherit_global = true,
						buff_color_value_normal = "ff7777",
						buff_color_value_full = "ff5050",
						value_threshold_upper = {
							default_value = 0.5,
							min = 0,
							max = 0.5,
							step = 0.1
						},
						value_threshold_upper = {
							default_value = 0.5,
							min = 0,
							max = 0.5,
							step = 0.1
						}
					},
					preview = {
						value = 1
					}
				},
				absorption = { --(general absorption)
					disabled = false,
					show_timer = false,
					show_value = true,
					source = "general",
					text_id = "menu_kitr_buff_damage_absorption_title",
					desc_id = "menu_kitr_buff_damage_absorption_desc",
					upd_func = function(buff,t,dt)
						return managers.player:damage_absorption()
					end,
					get_display_string = function(buff,value)
						return string.format("%i",value*10)
					end,
					icon_data = {
						source = "perk",
						tree = 14,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_inherit_global = false,
						buff_color_value_normal = "76d2e2",
						buff_color_value_full = "3cd2ed",
						value_threshold_lower = {
							min = 0,
							max = 0.5,
							step = 0.1
						},
						value_threshold_upper = {
							min = 0,
							max = 0.5,
							step = 0.1
						}
					},
					preview = {
						value = 100
					}
				},
				dodge_chance = { --(general dodge chance)
					disabled = false,
					source = "general",
					text_id = "menu_kitr_buff_dodge_chance_title",
					desc_id = "menu_kitr_buff_dodge_chance_desc",
					show_timer = false,
					show_value = true,
					upd_func = function(buff_data,t,dt)
						local pm = managers.player
						local player = pm:local_player()
						if player then
							local movement_ext = player:movement()
							return pm:skill_dodge_chance(movement_ext:running(), movement_ext:crouching(), movement_ext:zipline_unit())
						end
					end,
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value*100)
					end,
					icon_data = {
						source = "skill",
						skill_id = "jail_diet",
						tree = 4
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_inherit_global = false,
						buff_color_value_normal = "76d2e2",
						buff_color_value_full = "3cd2ed",
						value_threshold_lower = {
							default_value = 0,
							min = -1,
							max = 1,
							step = 0.1
						},
						value_threshold_upper = {
							default_value = 1,
							min = -1,
							max = 1,
							step = 0.1
						}
					},
					preview = {
						value = 0.4
					}
				},
				crit_chance = { --(general crit chance)
					disabled = false,
					source = "general",
					text_id = "menu_kitr_buff_crit_chance_title",
					desc_id = "menu_kitr_buff_crit_chance_desc",
					show_timer = false,
					show_value = true,
					upd_func = function(t,dt,values,display_setting,buff_data)
						local detection_risk = math.round(managers.blackmarket:get_suspicion_offset_from_custom_data({
							armors = managers.blackmarket:equipped_armor(true,true)
						}, tweak_data.player.SUSPICION_OFFSET_LERP or 0.75) * 100)
						return managers.player:critical_hit_chance(detection_risk)
					end,
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value*100)
					end,
					icon_data = {
						source = "skill",
						skill_id = "backstab",
						tree = 4
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 1,
							step = 0.1
						},
						value_threshold_upper = {
							default_value = 1,
							min = 0,
							max = 1,
							step = 0.1
						}
					},
					preview = {
						value = 0.4
					}
				},
				damage_resistance = { --general damage resist
					disabled = false,
					source = "general",
					text_id = "menu_kitr_buff_damage_resistance_title",
					desc_id = "menu_kitr_buff_damage_resistance_desc",
					show_timer = false,
					show_value = true,
					upd_func = function(t,dt,values,display_setting,buff_data)
						return (1 - managers.player:damage_reduction_skill_multiplier())
					end,
					get_display_string = function(buff,value)
						return string.format("%i%%",value*100)
					end,
					icon_data = {
						source = "skill",
						skill_id = "juggernaut"
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					},
					preview = {
						value = 0.5
					}
				},
				fixed_health_regen = { --general health regen (heal +specific amount)
					disabled = false,
					source = "general",
					text_id = "menu_kitr_buff_fixed_health_regen_title",
					desc_id = "menu_kitr_buff_fixed_health_regen_desc",
					show_timer = false,
					show_value = true,
					--[[
					upd_func = function(t,dt,values,display_setting,buff_data)
						local pm = managers.player
						local player = pm:local_player()
						if player then
							local dmg_ext = player:character_damage()
							return pm:fixed_health_regen()
						end
					end,
					get_display_string = function(buff,value)
						return string.format("+%i%%",value*100)
					end,
					modify_timer_func = function(timer)
						local pm = managers.player
						local player = pm:local_player()
						local dmg_ext = player:character_damage()
						return dmg_ext._health_regen_update_timer or 0 
					end,
					--]]
					icon_data = {
						source = "hud_icon",
						skill_id = "csb_health" --temp
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					},
					preview = {
						value = 0.4
					}
				},
				health_regen = { --general fixed health regen (heal % of max health)
					disabled = false,
					source = "general",
					text_id = "menu_kitr_buff_health_regen_title",
					desc_id = "menu_kitr_buff_health_regen_desc",
					show_timer = false,
					show_value = true,
					--[[
					upd_func = function(t,dt,values,display_setting,buff_data)
						local pm = managers.player
						local player = pm:local_player()
						local dmg_ext = player:character_damage()
						local time_left = dmg_ext._health_regen_update_timer or 0
						values[1] = pm:health_regen()
					end,
					get_display_string = function(buff,value)
						return string.format("+%0.2f",value*100)
					end,
					modify_timer_func = function()
						local pm = managers.player
						local player = pm:local_player()
						local dmg_ext = player:character_damage()
						return dmg_ext._health_regen_update_timer or 0 
					end,
					--]]
					icon_data = {
						source = "perk",
						tree = 2,
						card = 9
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 10,
							step = 1
						}
					}
				},
				
				--todo weapon buffs
				weapon_reload_speed = {
					disabled = false,
					source = "general",
					text_id = "menu_kitr_buff_weapon_reload_speed_multiplier_title",
					desc_id = "menu_kitr_buff_weapon_reload_speed_multiplier_desc",
					show_timer = false,
					show_value = true,
					--[[
					upd_func = function(t,dt,values,display_setting,buff_data)
						local player = managers.player:local_player()
						local inv_ext = player:inventory()
						local equipped_unit = inv_ext:equipped_unit()
						if alive(equipped_unit) then 
							local base = equipped_unit:base()
							values[1] = base and base:reload_speed_multiplier() or values[1]
						end
					end,
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value*100)
					end,
					--]]
					icon_data = {
						source = "hud_icon",
						skill_id = "equipment_stapler"
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
				weapon_damage_bonus = {
					disabled = false,
					source = "general",
					text_id = "menu_kitr_buff_weapon_damage_multiplier_title",
					desc_id = "menu_kitr_buff_weapon_damage_multiplier_desc",
					show_timer = false,
					show_value = true,
					--[[
					upd_func = function(t,dt,values,display_setting,buff_data)
						local player = managers.player:local_player()
						local inv_ext = player:inventory()
						local equipped_unit = inv_ext:equipped_unit()
						if alive(equipped_unit) then 
							local base = equipped_unit:base()
							values[1] = base and base:damage_multiplier() or values[1]
						end
					end,
					--]]
					get_display_string = function(buff,value)
						return string.format("+%0.2f%%",value*100)
					end,
					icon_data = {
						source = "hud_icon",
						skill_id = "equipment_stapler"
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
				weapon_accuracy_bonus = {
					disabled = true,
					source = "general",
					text_id = "menu_kitr_buff_weapon_accuracy_multiplier_title",
					desc_id = "menu_kitr_buff_weapon_accuracy_multiplier_desc",
					show_timer = false,
					show_value = true,
					--[[
					upd_func = function(t,dt,values,display_setting,buff_data)
						values[1] = managers.player:get_accuracy_multiplier()
					end,
					--]]
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value*100)
					end,
					icon_data = {
						source = "hud_icon",
						skill_id = "equipment_stapler"
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
				melee_damage_bonus = { --this basically just checks the bloodthirst melee damage bonus
					disabled = true,
					source = "general",
					text_id = "menu_kitr_buff_melee_damage_multiplier_title",
					desc_id = "menu_kitr_buff_melee_damage_multiplier_desc",
					show_timer = false,
					show_value = true,
					--[[
					upd_func = function(t,dt,values,display_setting,buff_data)
						values[1] = managers.player:get_melee_dmg_multiplier()
					end,
					--]]
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value*100)
					end,
					icon_data = {
						source = "hud_icon",
						skill_id = "equipment_stapler"
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
				
				
				ecm_jammer = { --(ecm jammer timer)
					disabled = false,
					source = "general",
					name_id = "kitr_buff_ecm_jammer_title",
					show_timer = false,
					show_value = true,
					--[[
					upd_func = function(t,dt,values,display_setting,buff_data)
						local threshold = display_setting.value_threshold
						local groupaistate = managers.groupai:state()
						local ecm_jammers = groupaistate._ecm_jammers
						for u_key,ecm_data in pairs(ecm_jammers) do
							local unit = ecm_data.unit
							local jam_settings = ecm_data.settings
		--					if jam_settings.camera then 
							
		--					end
						end
		--				values[1] = "example"
					end,
					--]]
					icon_data = {
						source = "skill",
						skill_id = "ecm_2x",
						tree = 4
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				ecm_feedback = { --(ecm feedback timer) 
					disabled = false,
					source = "general",
					text_id = "kitr_buff_ecm_feedback_title",
					show_timer = true,
					show_value = false,
					icon_data = {
						source = "skill",
						skill_id = "ecm_booster",
						tree = 4
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
						-- has a value but don't add a threshold, as it's secondary/tied to the timer
					}
				},
			
			
		--mastermind
				combat_medic = { --combat medic (damage reduction during/after res)
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_combat_medic_beta",
					desc_id = "menu_kitr_buff_combat_medic_desc",
					icon_data = {
						source = "skill",
						skill_id = "combat_medic",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("%i%%",(1-value)*100)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = false,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 1,
							step = 0.1
						}
					}
				},
				combat_medic_damage_mul = {
					disabled = true, --actually disabled
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_combat_medic_beta",
					icon_data = {
						source = "skill",
						skill_id = "combat_medic",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f",value)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
				combat_medic_steelsight_mul = {
					disabled = true, --actually disabled
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_combat_medic_beta",
					icon_data = {
						source = "skill",
						skill_id = "combat_medic",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f",value)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
				quick_fix = { --quick fix (damage reduction after using health kit)
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_tea_time_beta",
					icon_data = {
						source = "skill",
						skill_id = "tea_time",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",(1-value)*100)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 1,
							step = 0.1
						}
					}
				},
				painkillers = { --painkillers (damage reduction for teammates you revive)
					disabled = false, --needs testing
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_fast_learner_beta",
					icon_data = {
						source = "skill",
						skill_id = "fast_learner",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
				inspire_basic = { --inspire basic (move speed + reload speed bonus for teammates you shout at);
					disabled = false, --not implemented; requires hooking to player movement ext
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_inspire_beta",
					icon_data = {
						source = "skill",
						skill_id = "inspire",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f",value)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				inspire_basic_cooldown = {
					disabled = false, --not implemented; requires checking var :rally_skill_data().morale_boost_delay_t in player movement ext
					show_timer = true,
					show_value = false,
					source = "skill",
					text_id = "menu_inspire_beta",
					icon_data = {
						source = "skill",
						skill_id = "inspire",
						tree = 1
					},
					is_aced = false,
					is_basic = true,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 10,
							step = 1
						}
					}
				},
				inspire_aced_cooldown = { --value is 1, which is evidently meaningless, so don't bother showing it, just the timer
					disabled = false,
					show_timer = true,
					show_value = false,
					source = "skill",
					text_id = "menu_inspire_beta",
					desc_id = "menu_kitr_buff_inspire_aced_cooldown_desc",
					icon_data = {
						source = "skill",
						skill_id = "inspire",
						tree = 1
					},
					is_aced = true,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 20,
							step = 1
						}
					}
				},
				forced_friendship = { --forced friendship aced (nearby civs give damage absorption)
					disabled = false, --not implemented
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_triathlete_beta",
					icon_data = {
						source = "skill",
						skill_id = "triathlete",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 4,
							step = 0.5
						},
						value_threshold_upper = {
							default_value = 4,
							min = 0,
							max = 4,
							step = 0.5
						}
					}
				},
				partners_in_crime = { --partners in crime (extra max health while you have a convert)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_control_freak_beta",
					icon_data = {
						source = "skill",
						skill_id = "control_freak",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("+%0.2f%%",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false
				},
				stockholm_syndrome = { --stockholm syndrome aced (hostages autotrade for your return)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_stockholm_syndrome_beta",
					icon_data = {
						source = "skill",
						skill_id = "stockholm_syndrome",
						tree = 1
					},
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				stable_shot = { --stable shot (bonus accuracy while standing still)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_stable_shot_beta",
					icon_data = {
						source = "skill",
						skill_id = "stable_shot",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				rifleman = { --rifleman (bonus accuracy while moving)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_rifleman_beta",
					icon_data = {
						source = "skill",
						skill_id = "rifleman",
						tree = 1
					},
					is_aced = true,
					is_basic = false,
					is_cooldown = false
				},
				ammo_efficiency = { --ammo efficiency (consecutive headshots refund ammo); show stacks and timer
					disabled = false, --not implemented; requires "guessing" or coroutine override
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_single_shot_ammo_return_beta",
					icon_data = {
						source = "skill",
						skill_id = "spotter_teamwork",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("x%0.2f",value)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 2,
							step = 1
						},
						value_threshold_upper = {
							default_value = 2,
							min = 0,
							max = 2,
							step = 1
						},
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 6,
							step = 1
						}
					}
				},
				aggressive_reload = { --aggressive reload aced (killing headshot reduces reload speed)
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_speedy_reload_beta",
					show_timer = true,
					icon_data = {
						source = "skill",
						skill_id = "speedy_reload",
						tree = 1
					},
					get_display_string = function(buff,value)
						return string.format("%0.2fx",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 4,
							min = 0,
							max = 4,
							step = 1
						}
					}
				},
				
		--enforcer
				underdog_basic = { --underdog (basic: damage bonus when targeted by enemies; aced: damage resist when targeted by enemies)
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_underdog_beta",
					icon_data = {
						source = "skill",
						skill_id = "underdog",
						tree = 2
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 7,
							step = 1
						}
					}
				},
				underdog_aced = { --underdog (basic: damage bonus when targeted by enemies; aced: damage resist when targeted by enemies)
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_underdog_beta",
					icon_data = {
						source = "skill",
						skill_id = "underdog",
						tree = 2
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 7,
							step = 1
						}
					}
				},
				far_away = { --far away basic (accuracy bonus while ads with shotguns)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_far_away_beta",
					icon_data = {
						source = "skill",
						skill_id = "far_away",
						tree = 2
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
				close_by = { --close by (rof increase while hipfire with shotguns)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_close_by_beta",
					icon_data = {
						source = "skill",
						skill_id = "close_by",
						tree = 2
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false
				},
				overkill = { --overkill (basic: damage bonus for saw/shotgun on kill with saw/shotgun)
					disabled = false, 
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_overkill_beta",
					icon_data = {
						source = "skill",
						skill_id = "overkill",
						tree = 2
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 20,
							step = 1
						}
					}
				},
				overkill_aced = { --overkill (aced: damage bonus for all ranged weapons on kill with saw/shotgun)
					disabled = true, 
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_overkill_beta",
					icon_data = {
						source = "skill",
						skill_id = "overkill",
						tree = 2
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 20,
							step = 1
						}
					}
				},
				die_hard = { --die hard basic (damage resist while interacting)
					disabled = false, --not implemented; requires manual checking via upd_func
					show_timer = false,
					show_value = false,
					source = "skill",
					text_id = "menu_show_of_force_beta",
					icon_data = {
						source = "skill",
						skill_id = "show_of_force",
						tree = 2
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				bullseye = { --bullseye (armorgate) cooldown
					disabled = false,
					show_timer = true,
					show_value = false,
					source = "skill",
					text_id = "menu_prison_wife_beta",
					icon_data = {
						source = "skill",
						skill_id = "prison_wife",
						tree = 2
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 2,
							min = 0,
							max = 2,
							step = 1
						}
					}
				},
				scavenger = { --scavenger aced: extra ammo box every 6 kills
					disabled = false, --not implemented; requires hooking to playermanager to get var ._num_kills % ._target_kills
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_scavenging_beta",
					icon_data = {
						source = "skill",
						skill_id = "scavenging",
						tree = 2
					},
					get_display_string = function(buff,value)
						return string.format("%i",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 5,
							step = 1
						}
					}
				},
				bullet_storm = { --bulletstorm (temp don't consume ammo after using your ammo bags)
					disabled = false,
					show_timer = true,
					show_value = false,
					source = "skill",
					text_id = "menu_ammo_reservoir_beta",
					icon_data = {
						source = "skill",
						skill_id = "ammo_reservoir",
						tree = 2
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 20,
							step = 1
						}
					}
				},
				fully_loaded = { --fully loaded aced (escalating throwable restore chance from ammo boxes)
					disabled = false, --not implemented; requires guessing FullyLoaded coroutine
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_bandoliers_beta",
					icon_data = {
						source = "skill",
						skill_id = "bandoliers",
						tree = 2
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0.05,
							max = 1,
							step = 0.1
						},
						value_threshold_upper = {
							default_value = 1,
							min = 0.05,
							max = 1,
							step = 0.1
						}
					}
				},

		--technician
				hardware_expert = { --hardware expert (drill upgrades)
					disabled = true, --not implemented
					show_timer = false,
					show_value = false,
					source = "skill",
					text_id = "menu_hardware_expert_beta",
					icon_data = {
						source = "skill",
						skill_id = "hardware_expert",
						tree = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false
				},
				drill_sawgeant = { --drill sawgeant (drill upgrades)
					disabled = true, --not implemented
					show_timer = false,
					show_value = false,
					source = "skill",
					text_id = "menu_drill_expert_beta",
					icon_data = {
						source = "skill",
						skill_id = "drill_expert",
						tree = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false
				},
				kick_starter = { --kickstarter (drill upgrades); also show when a drill has attempted kickstarter
					disabled = true, --not implemented
					show_timer = false,
					show_value = false,
					source = "skill",
					text_id = "menu_kick_starter_beta",
					icon_data = {
						source = "skill",
						skill_id = "kick_starter",
						tree = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false
				},
				fire_control = { --fire control (basic: accuracy while hipfiring; aced: accuracy penalty reduction when moving)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_fire_control_beta",
					icon_data = {
						source = "skill",
						skill_id = "fire_control",
						tree = 3
					},
					get_display_string = function(buff,value)
						return string.format("%0.2fx",value)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false
				},
				lock_n_load = { --lock n' load aced (reload time reduction after autofire kills with lmg/ar/smg/specials )
					disabled = false,
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_shock_and_awe_beta",
					icon_data = {
						source = "skill",
						skill_id = "shock_and_awe",
						tree = 3
					},
					get_display_string = function(buff,value)
						return string.format("%0.2fx",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0.4,
							max = 1,
							step = 1
						},
						value_threshold_upper = {
							default_value = 1,
							min = 0.4,
							max = 1,
							step = 1
						}
					}
				},
				
			--ghost
				chameleon = { --sixth sense basic (mark nearby enemies)
					disabled = false, --not implemented; requires hooking to playerstandard:_update_omniscience()
					show_timer = true,
					show_value = false,
					source = "skill",
					text_id = "menu_chameleon_beta",
					icon_data = {
						source = "skill",
						skill_id = "chameleon",
						tree = 4
					},
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_mode = 3,
						timer_flashing_threshold = {
							default_value = 3.5,
							min = 0,
							max = 3.5,
							step = 1
						}
					}
				},
				second_chances = { --nimble basic (camera loop)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "skill",
					text_id = "menu_second_chances_beta",
					icon_data = {
						source = "skill",
						skill_id = "second_chances",
						tree = 4
					},
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 25,
							step = 1
						}
					}
				},
				dire_chance = { --dire need (stagger chance when armor is broken)
					disabled = false,
					show_timer = true,
					show_value = false,
					source = "skill",
					text_id = "menu_dire_need_beta",
					icon_data = {
						source = "skill",
						skill_id = "dire_need",
						tree = 4
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f",value)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 6,
							step = 1
						}
					}
				},
				second_wind = { --second wind (speed bonus on armor break); aced from other players should also use this
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_scavenger_beta",
					icon_data = {
						source = "skill",
						skill_id = "scavenger",
						tree = 4
					},
					get_display_string = function(buff,value)
						return string.format("%0.2fx",value)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 5,
							step = 1
						}
					}
				},
				second_wind_aced = {
					disabled = true,
					show_timer = false,
					show_value = false,
					source = "skill",
					text_id = "menu_scavenger_beta",
					icon_data = {
						source = "skill",
						skill_id = "scavenger",
						tree = 4
					},
					get_display_string = function(buff,value)
						return string.format("%0.2fx",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
		--needs a proc countdown timer, and effect timer
				unseen_strike = { --unseen strike (crit chance when not taking damage)
					disabled = false, --not implemented (requires guessing coroutine UnseenStrike)
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_unseen_strike_beta",
					icon_data = {
						source = "skill",
						skill_id = "unseen_strike",
						tree = 4
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 18,
							step = 1
						}
					}
				},
			
			--fugitive
				desperado = { --desperado basic (stacking accuracy bonus per hit for pistols)
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_expert_handling",
					icon_data = {
						source = "skill",
						skill_id = "expert_handling",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",(1-value) * 100)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 0.4,
							step = 1
						},
						value_threshold_upper = {
							default_value = 0.4,
							min = 0,
							max = 0.4,
							step = 0.1
						},
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 10,
							step = 1
						}
					}
				},
				trigger_happy = { --trigger happy (stacking damage bonus per hit for pistols)
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_trigger_happy_beta",
					icon_data = {
						source = "skill",
						skill_id = "trigger_happy",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",n * 100)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_mode = 2,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 4,
							step = 1
						}
					}
				},
				running_from_death_basic_reload_speed = { --running_from_death (basic: reload/swap speed bonus after being revived; aced: move speed bonus after being revived)
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_running_from_death_beta",
					icon_data = {
						source = "skill",
						skill_id = "running_from_death",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%0.2fx",value)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = false,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 10,
							step = 1
						}
					}
				},
				running_from_death_basic_swap_speed = {
					disabled = true, --redundant; disabled
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_running_from_death_beta",
					icon_data = {
						source = "skill",
						skill_id = "running_from_death",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%0.2fx",value)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = false,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 10,
							step = 1
						}
					}
				},
				running_from_death_aced = {
					disabled = true, --redundant; disabled
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_running_from_death_beta",
					icon_data = {
						source = "skill",
						skill_id = "running_from_death",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%0.2fx",value)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 10,
							step = 1
						}
					}
				},
				up_you_go = { --up you go basic: damage resistance after being revived
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_up_you_go_beta",
					icon_data = {
						source = "skill",
						skill_id = "up_you_go",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%i%%",(1-value) * 100)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 15,
							step = 1
						}
					}
				},
				swan_song = { --swan song: temporarily continue fighting after reaching 0 health
					disabled = false,
					show_timer = true,
					show_value = false, --the value given is 1, as a damage multiplier, so don't bother showing it
					source = "skill",
					text_id = "menu_perseverance_beta",
					icon_data = {
						source = "skill",
						skill_id = "perseverance",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value*100)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 6,
							step = 1
						}
					}
				},
				messiah = { --messiah: kill an enemy to self-revive
					disabled = false, --not implemented; requires hooking to playermanager to get var ._messiah_charges
					show_timer = false,
					show_value = false,
					source = "skill",
					text_id = "menu_pistol_beta_messiah",
					icon_data = {
						source = "skill",
						skill_id = "messiah",
						tree = 5
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				bloodthirst_basic = { --bloodthirst basic: stacking melee damage bonus per kill
					disabled = false, --not implemented; requires guessing coroutine playerbloodthirstbase
					show_timer = true,
					show_value = false,
					source = "skill",
					text_id = "menu_bloodthirst",
					icon_data = {
						source = "skill",
						skill_id = "bloodthirst",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%0.2f%%",value*100)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 16,
							step = 1
						},
						value_threshold_upper = {
							default_value = 16,
							min = 0,
							max = 16,
							step = 1
						}
					}
				},
				bloodthirst_aced = { --bloodthirst aced: reload speed bonus on melee kill
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "skill",
					text_id = "menu_bloodthirst",
					icon_data = {
						source = "skill",
						skill_id = "bloodthirst",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%i%%",value*100)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 10,
							step = 1
						}
					}
				},
				counterstrike = { --counterstrike (counter melee/cloaker kick)
					disabled = false, --not implemented; requires upd_func to check playerstandard meleeing state
					show_timer = false,
					show_value = false,
					source = "skill",
					text_id = "menu_drop_soap_beta",
					icon_data = {
						source = "skill",
						skill_id = "drop_soap",
						tree = 5
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
				berserker_basic = { --berserker (melee damage bonus inverse to health ratio)
					disabled = false, --not implemented; requires upd_func
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_wolverine_beta",
					icon_data = {
						source = "skill",
						skill_id = "wolverine",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%i%%",value*100)
					end,
					is_aced = false,
					is_basic = true,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 0.5,
							step = 0.1
						},
						value_threshold_upper = {
							default_value = 1,
							min = 0,
							max = 0.5,
							step = 0.1
						}
					}
				},
				berserker_aced = { --berserker (ranged damage bonus inverse to health ratio)
					disabled = false, --not implemented; requires upd_func
					show_timer = false,
					show_value = true,
					source = "skill",
					text_id = "menu_wolverine_beta",
					icon_data = {
						source = "skill",
						skill_id = "wolverine",
						tree = 5
					},
					get_display_string = function(buff,value)
						return string.format("%i%%",value*100)
					end,
					is_aced = true,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 1,
							step = 1
						},
						value_threshold_upper = {
							default_value = 1,
							min = 0,
							max = 1,
							step = 1
						}
					}
				},
		--perkdecks

			--crew chief
				marathon_man = { --marathon man (damage reduction in medium range of enemies)
					disabled = false, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck1_1",
					icon_data = {
						source = "perk",
						tree = 1,
						card = 1
					},
					get_display_string = function(buff,value)
						return string.format("%i%%",value*100)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				hostage_situation = { --hostage situation (damage resistance per hostage)
					disabled = false, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck1_5",
					icon_data = {
						source = "perk",
						tree = 1,
						card = 5
					},
					get_display_string = function(buff,value)
						return string.format("%i%%",value*100)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 4, -- count stacks
							step = 1
						},
						value_threshold_upper = {
							default_value = 4,
							min = 0,
							max = 4,
							step = 1
						}
					}
				},
			--muscle
				meat_shield = { --meat shield (increased threat when close to allies)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck2_3",
					icon_data = {
						source = "perk",
						tree = 2,
						card = 3
					},
					get_display_string = function(buff,value)
						return string.format("%i%%",value*100)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
			--armorer
				reinforced_armor = { --reinforced armor (temporary invuln on armor break)
					disabled = false, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck3_7",
					icon_data = {
						source = "perk",
						tree = 3,
						card = 7
					},
					get_display_string = function(buff,value)
						return string.format("%i%%",value*100)
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_mode = 2,
						timer_flashing_threshold = {
							default_value = 2,
							min = 0,
							max = 2,
							step = 1
						}
					}
				},
				reinforced_armor_cooldown = { --(temp invuln cooldown)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck3_7",
					icon_data = {
						source = "perk",
						tree = 3,
						card = 7
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 15,
							step = 1
						}
					}
				},
			--rogue
				elusive = { --elusive (decreased threat when close to allies)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck4_3",
					icon_data = {
						source = "perk",
						tree = 4,
						card = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
			--hitman
				tooth_and_claw = { --tooth and claw (guaranteed armor regen timer after break)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck5_9",
					icon_data = {
						source = "perk",
						tree = 5,
						card = 9
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_mode = 3,
						timer_flashing_threshold = {
							default_value = 1.5,
							min = 0,
							max = 1.5,
							step = 1
						}
					}
				},
			--burglar
				bag_of_tricks = { --bag of tricks/luck of the irish/dutch courage (reduced target chance from crouching still)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck7_3",
					icon_data = {
						source = "perk",
						tree = 7,
						card = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				breath_of_fresh_air = { --breath of fresh air (increased armor recovery rate when standing still)
					disabled = true, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck7_9",
					icon_data = {
						source = "perk",
						tree = 7,
						card = 9
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false
					}
				},
			--infiltrator
				overdog = { --overdog (damage resist when surrounded, stacking melee hit damage) (shared with sociopath)
					disabled = false, --not implemented
					show_timer = true,
					show_value = true,
					source = "perk",
					text_id = "menu_deck8_1",
					icon_data = {
						source = "perk",
						tree = 8,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_precision_threshold = 5,
						timer_flashing_threshold = {
							default_value = 1,
							min = 0,
							max = 1,
							step = 0.1
						}
					}
				},
				basic_close_combat = { --basic close combat (damage resist when within medium range of enemy)
					disabled = false, --not implemented
					show_timer = true,
					show_value = true,
					source = "perk",
					text_id = "menu_deck8_3",
					icon_data = {
						source = "perk",
						tree = 8,
						card = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				life_leech = { --life drain (melee hit restores health cooldown)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck8_9",
					icon_data = {
						source = "perk",
						tree = 8,
						card = 9
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 10,
							step = 1
						}
					}
				},
			--sociopath
				tension = { --tension (armor gate on kill cooldown)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck9_3",
					icon_data = {
						source = "perk",
						tree = 9,
						card = 3
						
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 1,
							min = 0,
							max = 1,
							step = 0.1
						}
					}
				},
				clean_hit = { --clean hit (health on melee kill cooldown)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck9_5",
					icon_data = {
						source = "perk",
						tree = 9,
						card = 5
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 1,
							min = 0,
							max = 1,
							step = 0.1
						}
					}
				},
				overdose = { --overdose (armor gate on medium range kill cooldown)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck9_7",
					icon_data = {
						source = "perk",
						tree = 9,
						card = 7
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 1,
							min = 0,
							max = 1,
							step = 0.1
						}
					}
				},
			--gambler
				ammo_box_pickup_health = { --medical supplies (health on ammo box pickup cooldown); should also show 20% bonus lowest health status
					disabled = false,
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck10_1",
					icon_data = {
						source = "perk",
						tree = 10,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 3,
							step = 1
						}
					}
				},
				ammo_box_pickup_share = { --ammo give out (ammo box team share cooldown)
					disabled = false,
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck10_3",
					icon_data = {
						source = "perk",
						tree = 10,
						card = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 5,
							step = 1
						}
					}
				},
			--grinder
				histamine = { --histamine (current health on damage stacks/current duration); should show num stacks
					disabled = false, --not implemented
					show_timer = true,
					show_value = true,
					source = "perk",
					text_id = "menu_deck11_1",
					icon_data = {
						source = "perk",
						tree = 11,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 3,
							step = 1
						},
						value_threshold_upper = {
							default_value = 2,
							min = 0,
							max = 2,
							step = 1
						}
					}
				},
				histamine_cooldown = { --histamine (health on damage stacks cooldown)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck11_1",
					icon_data = {
						source = "perk",
						tree = 11,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 1.5,
							step = 1
						}
					}
				},
			--yakuza
				koi_irezumi = { --koi irezumi (armor recovery rate inverse to health)
					disabled = false, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck12_1",
					icon_data = {
						source = "perk",
						tree = 12,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = false,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 0.2,
							step = 0.01
						},
						value_threshold_upper = {
							default_value = 0.2,
							min = 0,
							max = 0.2,
							step = 0.01
						}
					}
				},
				hebi_irezumi = { --hebi irezumi (move speed inverse to health)
					disabled = false, --not implemented; redundant
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck12_3",
					icon_data = {
						source = "perk",
						tree = 12,
						card = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 0.2,
							step = 0.01
						},
						value_threshold_upper = {
							default_value = 0.2,
							min = 0,
							max = 0.2,
							step = 0.01
						}
					}
				},
			--ex-president
				point_break = { --point break (stored health per kill)
					disabled = false, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck13_1",
					icon_data = {
						source = "perk",
						tree = 13,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 100,
							step = 1
						}
						--[[
						,value_threshold_upper = {
							default_value = 10,
							min = 0,
							max = 10,
							step = 1
						}
						--]]
					}
				},
			--maniac
				excitement = { --excitement (hysteria stacks + decay timer)
					disabled = false, --not implemented
					show_timer = true,
					show_value = true,
					source = "perk",
					text_id = "menu_deck14_1",
					icon_data = {
						source = "perk",
						tree = 14,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_mode = 3,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 8,
							step = 1
						},
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 600,
							step = 1
						},
						value_threshold_upper = {
							default_value = 600,
							min = 0,
							max = 600,
							step = 1
						}
					}
				},
				excitement_conversion = { -- interval of conversion for damage dealt to stacks
					disabled = true, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck14_1",
					icon_data = {
						source = "perk",
						tree = 14,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
			--anarchist
				blitzkrieg_bop = { --blitzkrieg bop (armor regen timer)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck15_1",
					icon_data = {
						source = "perk",
						tree = 15,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_mode = 3,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 3, --todo
							step = 1
						}
					}
				},
				lust_for_life = { --lust for life (armor on damage cooldown)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck15_7",
					icon_data = {
						source = "perk",
						tree = 15,
						card = 7
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true
					}
				},
			--biker
				prospect = { --prospect (health/armor on any crew kill)
					disabled = false, --not implemented
					show_timer = true,
					show_value = true,
					source = "perk",
					text_id = "menu_deck16_1",
					--[[
					upd_func = function(t,dt,values,display_setting,buff_data)
						
					end,
					format_values_func = function(values,display_setting)
						return string.format("x%i",#values)
					end,
					get_display_string = function(buff,value)
						return string.format("%i%%",value*100)
					end,
					--]]
					icon_data = {
						source = "perk",
						tree = 16,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 1.5,
							min = 0,
							max = 1.5,
							step = 1
						}
					}
				},
			--kingpin
				kingpin_injector = { --injector throwable duration + damage resist
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck17_1",
					icon_data = {
						source = "perk",
						tree = 17,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_mode = 2,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 6,
							step = 1
						}
					}
				},
			--sicario
				sicario_smoke_bomb = { --smoke bomb (cooldown, in-screen effect)
					disabled = false, --not implemented
					show_timer = false,
					show_value = false,
					source = "perk",
					text_id = "menu_deck18_1",
					icon_data = {
						source = "perk",
						tree = 18,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				twitch = { --twitch shot dodge gain
					disabled = false, --not implemented
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "menu_deck18_3",
					icon_data = {
						source = "perk",
						tree = 18,
						card = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true
					}
				},
				twitch_cooldown = { --twitch (shot dodge cooldown)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck18_3",
					icon_data = {
						source = "perk",
						tree = 18,
						card = 3
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 4,
							step = 1
						}
					}
				},
			--stoic
				virtue = { --virtue (hip flask)
					disabled = true, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck19_1",
					icon_data = {
						source = "perk",
						tree = 19,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true
					}
				},
				delayed_damage = { --general delayed damage
					disabled = false, --not implemented
					show_timer = true,
					show_value = true,
					source = "perk",
					text_id = "menu_kitr_buff_delayed_damage_title",
					desc_id = "menu_kitr_buff_delayed_damage_desc",
					icon_data = {
						source = "perk",
						tree = 19,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 12,
							step = 1
						}
					}
				},
				calm = { --calm (4s countdown free delayed damage negation)
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck19_5",
					icon_data = {
						source = "perk",
						tree = 19,
						card = 5
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_mode = 3,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 4,
							step = 1
						}
					}
				},
			--tag team
				gas_dispenser = { --gas dispenser tagged/tagging status/duration?
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck20_1",
					icon_data = {
						source = "perk",
						tree = 20,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 15,
							step = 1
						}
					}
				},
				gas_dispenser_tagged = { --gas dispenser tagged by other player
					disabled = true, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck20_1",
					icon_data = {
						source = "perk",
						tree = 20,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 15,
							step = 1
						}
					}
				},
				gas_dispenser_cooldown = { --gas dispenser throwable cooldown
					disabled = true, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck20_1",
					icon_data = {
						source = "perk",
						tree = 20,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 12,
							step = 1
						}
					}
				},
			--hacker
				pocket_ecm_jammer = { --pocket ecm throwable (jammer mode)
					disabled = false,
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "kitr_buff_hacker_pecm_jammer_title",
					icon_data = {
						source = "perk",
						tree = 21,
						card = 1
					},
					get_display_string = nil,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 6,
							step = 1
						}
					}
				},
				pocket_ecm_feedback = { --pocket ecm throwable (feedback mode)
					disabled = false,
					show_timer = true,
					show_value = true,
					source = "perk",
					text_id = "kitr_buff_hacker_pecm_feedback_title",
					icon_data = {
						source = "perk",
						tree = 21,
						card = 1
					},
					get_display_string = function(buff,value)
						return string.format("x%i",value) -- number of ticks remaining
					end,
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 6,
							step = 1
						}
					}
				},
				kluge = { --kluge (dodge on kill while feedback active)
					disabled = false, --not implemented
					show_timer = true,
					show_value = true, -- dodge amount
					source = "perk",
					text_id = "menu_deck21_7",
					icon_data = {
						source = "perk",
						tree = 21,
						card = 7
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 30,
							step = 1
						}
					}
				},
			--leech 
				leech = { --leech throwable duration
					disabled = true, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck22_1",
					icon_data = {
						source = "perk",
						tree = 22,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 6,
							step = 1
						}
					}
				},
				leech_grace = { -- temp invuln on healthgate duration
					disabled = false, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck22_1",
					icon_data = {
						source = "perk",
						tree = 22,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = false,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 1,
							min = 0,
							max = 1,
							step = 0.1
						}
					}
				},
				leech_cooldown = {
					disabled = true, --not implemented
					show_timer = true,
					show_value = false,
					source = "perk",
					text_id = "menu_deck22_1",
					icon_data = {
						source = "perk",
						tree = 22,
						card = 1
					},
					is_aced = false,
					is_basic = false,
					is_cooldown = true,
					menu_options = {
						enabled = true,
						timer_flashing_threshold = {
							default_value = 3,
							min = 0,
							max = 30,
							step = 1
						}
					}
				},
				copycat_primarykills = { -- show only when primary is out
					disabled = false,
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "kitr_buff_copycat_primarykills_title",
					icon_data = {
						source = "perk",
						tree = 23,
						card = 1
					},
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 9,
							step = 1
						},
						value_threshold_upper = {
							default_value = 9,
							min = 0,
							max = 9,
							step = 1
						}
					}
				},
				copycat_secondarykills = { -- show only when secondary is out
					disabled = false,
					show_timer = false,
					show_value = true,
					source = "perk",
					text_id = "kitr_buff_copycat_secondarykills_title",
					icon_data = {
						source = "perk",
						tree = 23,
						card = 1
					},
					menu_options = {
						enabled = true,
						value_threshold_lower = {
							default_value = 0,
							min = 0,
							max = 9,
							step = 1
						},
						value_threshold_upper = {
							default_value = 9,
							min = 0,
							max = 9,
							step = 1
						}
					}
				}
			}
		}
		
	--todo overhaul-specific tweakdata
	end
	
	for k,v in pairs(td) do 
		self.tweak_data[k] = v
	end
	Hooks:Call("KineticTrackers_OnBuffDataLoaded",td)
	for k,v in pairs(self:GenerateBuffSettings(self.tweak_data)) do 
		self.buff_settings[k] = v
	end
end

--*************************************************--
		--colorpicker/menu preview callbacks
--************************************************--

function KineticTrackerCore:CreatePreviewPanel()
	if not (self._preview_panel and alive(self._preview_panel)) then
		local ws = managers.menu_component and managers.menu_component._fullscreen_ws
		if ws then
			self._preview_panel = ws:panel():panel({
				name = "preview_panel",
				layer = 1000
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
				x = 550,
				y = 24,
				alpha = 1,
				layer = 2
			})
			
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
				w = 0,
				h = 0
			})
			local x,y,w,h = preview_text:text_rect()
			local wmargin = 6
			local hmargin = 4
			preview_bg:set_size(w+wmargin+wmargin,h+hmargin+hmargin)
			preview_bg:set_position(x-wmargin,y-hmargin)
		end
	end
	return self._preview_panel
end

function KineticTrackerCore:RemovePreviewPanel()
	self:RemoveAllBuffPreviews()
	if self._preview_panel and alive(self._preview_panel) then
		self._preview_panel:parent():remove(self._preview_panel)
	end
	self._preview_panel = nil
end

function KineticTrackerCore:InitColorPicker()
	if _G.ColorPicker then 
		if not self._colorpicker then 
			local params = {
				palettes = self:GetColorPickerPalettes(),
				done_callback = callback(self,self,"callback_on_colorpicker_confirmed"),
				changed_callback = callback(self,self,"callback_on_colorpicker_selected")
			}
			self._colorpicker = ColorPicker:new("kinetictrackers",params,callback(self,self,"callback_on_colorpicker_created"))
		end
	end
end

function KineticTrackerCore:callback_on_colorpicker_created(colorpicker_menu)
	self._colorpicker = colorpicker_menu
end

function KineticTrackerCore:callback_on_colorpicker_selected(colorpicker_menu)
	--edit buff preview
end

function KineticTrackerCore:callback_on_colorpicker_confirmed(colorpicker_menu)
	--edit buff preview, save settings
end

function KineticTrackerCore:callback_on_colorpicker_save_palettes(palettes)
	for i,col_str in pairs(palettes) do 
		self.settings.palettes[i] = col_str
	end
	self:SaveSettings()
end

function KineticTrackerCore:callback_on_buffmenu_focus_changed(buff_id,this,focus)
	if focus then
		local buff_preview_panel = self:CreatePreviewPanel()
		if alive(buff_preview_panel) then
			self:CreateBuffPreview(buff_id,buff_preview_panel)
		end
	else
		self:RemoveBuffPreview(buff_id)
	end
end

function KineticTrackerCore:CreateBuffPreview(buff_id,buff_preview_panel)
	local settings = self.settings
	local buff_tweakdata = self.tweak_data.buffs[buff_id]
	local buff_display_setting = self.buff_settings[buff_id]
	local icon_data = buff_tweakdata.icon_data
	
	local preview_data = buff_tweakdata.preview
	local preview_value = preview_data and preview_data.value or 1
	local preview_timer = preview_data and preview_data.timer or 7
	
	local value_color
	if false then -- if value is full
		value_color = Color(buff_display_setting.buff_color_value_full)
	else
		value_color = Color(buff_display_setting.buff_color_value_normal)
	end
	
	local timer_color
	if buff_tweakdata.is_cooldown then
		timer_color = Color(buff_display_setting.buff_color_timer_cooldown)
	else	
		timer_color = Color(buff_display_setting.buff_color_timer_normal)
	end
	
	local texture_data = {}
	
	if icon_data.source == "skill" then 
		texture_data.texture = "guis/textures/pd2/skilltree_2/icons_atlas_2"
		local skill_icon_size = 80
		local x,y = unpack(tweak_data.skilltree.skills[icon_data.skill_id].icon_xy)
		texture_data.texture_rect = {x * skill_icon_size,y * skill_icon_size,skill_icon_size,skill_icon_size}
	elseif icon_data.source == "perk" then
		texture_data.texture,texture_data.texture_rect = self._holder.get_specialization_icon_data_by_tier(icon_data.tree,icon_data.card,false)
	elseif icon_data.source == "hud_icon" then 
		texture_data.texture,texture_data.texture_rect = tweak_data.hud_icons:get_icon_data(icon_data.skill_id)
	elseif icon_data.texture then 
		texture_data.texture,texture_data.texture_rect = icon_data.texture,icon_data.texture_rect
	end
	
	local value_str = ""
	if buff_tweakdata.show_value then
		if buff_tweakdata.get_display_string then
			value_str = buff_tweakdata.get_display_string(buff_tweakdata,preview_value)
		else
			value_str = tostring(preview_value)
		end
	end
	
	local gui_class = self:require("classes/KineticTrackerItemBase")
	local params = {
		name_text = buff_tweakdata.text_id and managers.localization:text(buff_tweakdata.text_id) or "ERROR",
		primary_text = value_str,
		secondary_text = "", -- timer text; set in update
		buff_data = buff_tweakdata,
		name_color = nil,
		primary_color = value_color,
		secondary_color = Color(buff_display_setting.buff_color_timer_normal),
		texture_data = texture_data
	}
	
	local item = gui_class:new(buff_id,params,buff_preview_panel)
	item._panel:set_position(500,360)
	
	local timer_flashing_speed = self.settings.timer_flashing_speed
	--local format_time_func = self._holder.get_format_time_func(buff_display_setting,settings)
	if buff_tweakdata.show_timer then
		item._secondary_label:set_visible(buff_display_setting.show_timer)
		
		local duration = preview_timer
		if duration then
			local updater_id = "kinetictracker_updater_buff_preview_" .. buff_id
			item._updater_id = updater_id

			local t1 = 0
			local function upd_flash(t,dt,o,a1,a2,frequency)
				local da = a2-a1
				local a = a1 + da * (math.cos(t1*frequency)^2)
				o:set_alpha(a)
				t1 = t1 + dt
			end
			self:AddUpdater(updater_id,function(t,dt)
				if alive(item._panel) then
					item._secondary_label:set_visible(buff_display_setting.show_timer)
					duration = duration - dt
					if duration < 0 then
						duration = preview_timer
						item:stop_animate(item._secondary_label,"secondary_flash")
						item._secondary_label:set_alpha(1)
					end
					-- bad practice for perf optimization but easier for updating preview with settings
					
					local flash_mode = buff_display_setting.timer_flashing_mode
					local timer_flashing_threshold = buff_display_setting.timer_flashing_threshold or 0
					if flash_mode == 2 or flash_mode == 1 and timer_flashing_threshold > duration then
						if Global.game_settings.single_player and Global.game_settings.is_playing then
							-- manually simulate alpha flashing
							upd_flash(t,dt,item._secondary_label,1,0,timer_flashing_speed * 90)
						else
							item:set_secondary_text_flash(timer_flashing_speed)
						end
					end
					
					local format_time_func = self._holder.get_format_time_func(buff_display_setting,settings)
					item:set_secondary_text(format_time_func(duration))
				end
			end,true,true,true)
		end
	end
	
	self._preview_buffs[buff_id] = item
end

function KineticTrackerCore:RemoveBuffPreview(buff_id)
	local item = self._preview_buffs[buff_id]
	if item then
		self:RemoveUpdater(item._updater_id)
		item:destroy()
		self._preview_buffs[buff_id] = nil
	end
end

function KineticTrackerCore:RemoveAllBuffPreviews()
	for k,item in pairs(self._preview_buffs) do 
		item:destroy()
		self._preview_buffs[k] = nil
	end
end

function KineticTrackerCore:UpdBuffPreviewFlash(buff_id)
	local item = self._preview_buffs[buff_id]
	if item then
		item:stop_animate(item._primary_label,"primary_flash")
		item._primary_label:set_alpha(1)
		item:stop_animate(item._secondary_label,"secondary_flash")
		item._secondary_label:set_alpha(1)
	end
end

function KineticTrackerCore:callback_show_dialogue_missing_colorpicker()
--[[
		local function confirm_reset()
			for _,key in pairs(AdvancedCrosshair.setting_categories.palettes) do 
				AdvancedCrosshair.settings[key] = AdvancedCrosshair.default_settings[key]
			end
			QuickMenu:new(
				managers.localization:text("menu_ach_reset_palettes_prompt_success_title"),managers.localization:text("menu_ach_reset_palettes_prompt_success_desc"),{
					{
						text = managers.localization:text("menu_ach_prompt_ok"),
						is_cancel_button = true,
						is_focused_button = true
					}
				}
			,true)
		end
		AdvancedCrosshair:Save()
		QuickMenu:new(
			managers.localization:text("menu_ach_reset_palettes_prompt_confirm_title"),managers.localization:text("menu_ach_reset_palettes_prompt_confirm_desc"),{
				{
					text = managers.localization:text("menu_ach_prompt_confirm"),
					callback = confirm_reset
				},
				{
					text = managers.localization:text("menu_ach_prompt_cancel"),
					is_focused_button = true,
					is_cancel_button = true
				}
			}
		,true)
--]]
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


function KineticTrackerCore:AddUpdater(id,cb,unpaused,paused,menu,pm)
	if unpaused then
		KineticTrackerCore._updaters.unpaused[id] = cb
	end
	if paused then
		KineticTrackerCore._updaters.paused[id] = cb
	end
	if menu then
		KineticTrackerCore._updaters.menu[id] = cb
	end
--	if pm then
--		KineticTrackerCore._updaters.pm[id] = cb
--	end
end

function KineticTrackerCore:RemoveUpdater(id,unpaused,paused,menu,pm)
	if unpaused then
		KineticTrackerCore._updaters.unpaused[id] = nil
	end
	if paused then
		KineticTrackerCore._updaters.paused[id] = nil
	end
	if menu then
		KineticTrackerCore._updaters.menu[id] = nil
	end
--	if pm then
--		KineticTrackerCore._updaters.pm[id] = nil
--	end
end


--function KineticTrackerCore:UpdatePlayerManager(t,dt)
--	for id,cb in pairs(self._updaters.pm) do 
--		cb(t,dt)
--	end
--end

function KineticTrackerCore:UpdateUnpaused(t,dt)
	for id,cb in pairs(self._updaters.unpaused) do 
		cb(t,dt)
	end
end

function KineticTrackerCore:UpdatePaused(t,dt)
	for id,cb in pairs(self._updaters.paused) do 
		cb(t,dt)
	end
end

function KineticTrackerCore:UpdateMenu(t,dt)
	for id,cb in pairs(self._updaters.menu) do 
		cb(t,dt)
	end
end


function KineticTrackerCore:GetPaletteColors()
	local result = {}
	for i,hex in ipairs(self.settings.palettes) do 
		result[i] = Color(hex)
	end
	return result
end

function KineticTrackerCore:SetPaletteCodes(tbl)
	if type(tbl) == "table" then 
		for i,color in ipairs(tbl) do 
			self.settings.palettes[i] = ColorPicker.color_to_hex(color)
		end
	else
		self:log("Error: SetPaletteCodes(" .. tostring(tbl) .. ") Bad palettes table from ColorPicker callback")
	end
end

function KineticTrackerCore:GetColorPickerPalettes()
	return self.settings.palettes
end
function KineticTrackerCore:GetColorPickerDefaultPalettes()
	return self.default_palettes
end

function KineticTrackerCore:UpdBuffPreviewColor(color)
	for buff_id,item in pairs(self._preview_buffs) do
		item:set_primary_text_color(color)
		item:set_secondary_text_color(color)
	end
end


Hooks:Add("GameSetupUpdate","kinetictrackers_updateunpaused",callback(KineticTrackerCore,KineticTrackerCore,"UpdateUnpaused"))
Hooks:Add("GameSetupPausedUpdate","kinetictrackers_updatepaused",callback(KineticTrackerCore,KineticTrackerCore,"UpdatePaused"))
Hooks:Add("MenuUpdate","kinetictrackers_updatemenu",callback(KineticTrackerCore,KineticTrackerCore,"UpdateMenu"))