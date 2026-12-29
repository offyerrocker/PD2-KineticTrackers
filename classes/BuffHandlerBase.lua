

-- this holds the buff's data in a neutral format,
-- so that it can recreate the gui buff in any style necessary if the user changes styles
local BuffHandlerBase = blt_class()

BuffHandlerBase.TIMER_SETTING_PRECISION_PLACES_LOOKUP = { 0,1,2 }
BuffHandlerBase.TIMER_SETTING_PRECISION_THRESHOLD_LOOKUP = { 0,3,5,10,math.huge }
	
-- gui classes
BuffHandlerBase._buff_guis = {
	KineticTrackerCore:require("classes/BuffItemGuiBase"),
	KineticTrackerCore:require("classes/BuffItemGuiBase")
}


BuffHandlerBase.decimal_to_color = KineticTrackerCore.decimal_to_color

function BuffHandlerBase.get_specialization_icon_data_by_tier(spec,tier,no_fallback)
	local sm = managers.skilltree
	local st = tweak_data.skilltree
	
	spec = spec or sm:get_specialization_value("current_specialization")

	local data = st.specializations[spec]
	local max_tier = sm:get_specialization_value(spec, "tiers", "max_tier")
	local tier_data = data and data[tier or max_tier] --this and the arg tier are the only things changed

	if not tier_data then
		if no_fallback then
			return
		else
			return tweak_data.hud_icons:get_icon_data("fallback")
		end
	end

	local guis_catalog = "guis/" .. (tier_data.texture_bundle_folder and "dlcs/" .. tostring(tier_data.texture_bundle_folder) .. "/" or "")
	local x = tier_data.icon_xy and tier_data.icon_xy[1] or 0
	local y = tier_data.icon_xy and tier_data.icon_xy[2] or 0

	return guis_catalog .. "textures/pd2/specialization/icons_atlas", {
		x * 64,
		y * 64,
		64,
		64
	},tier_data.name_id
end


function BuffHandlerBase:init(data)
	self._id = data.id -- buff tweakdata id lookup
	self._value = data.value -- this value should only be a primitive; ideally a number
	self._end_t = data.end_t -- float
	self._total_t = data.total_t or (data.end_t and data.end_t - Application:time()) -- float
	self._time_rem = self._total_t -- float
	self._peer_id = data.peer_id -- int
	self._user_data = data.user_data or {} -- any userdata that a custom handler might want to store; not used by the default handler
	self._visible = data.visible or false
	
	-- visual element representing a finite, bounded number of stacks;
	-- should NOT be used for "infinite" stacks or stacks where the maximum is large (above 5 or so)
	self._stacks = {}
	self._num_stacks = 0 -- refreshed every frame
	
	self._buff_settings = data.buff_settings
	self._user_settings = data.user_settings
	self._buff_tweakdata = data.buff_tweakdata
	self._manager = data.manager
	
	self._format_str = data.buff_tweakdata.format_str or "%s"
	self._clbk_format_time = self:generate_timer_display_callback()
	
	self._panel = data.panel
	local c_x,c_y = data.c_x,data.c_y
	
	local name_text = data.name_text or (self._buff_tweakdata.text_id and managers.localization:text(self._buff_tweakdata.text_id))
	if name_text then
		-- or self._buff_tweakdata.name_id, but that includes the "cooldown" text and it's unnecessarily wordy
		if self._buff_tweakdata.is_basic then
			name_text = name_text .. " " .. managers.localization:text("menu_kitr_buff_generic_basic_suffix")
		elseif self._buff_tweakdata.is_aced then
			name_text = name_text .. " " .. managers.localization:text("menu_kitr_buff_generic_aced_suffix")
		end
	else
		name_text = ""
	end
	self._name_text = name_text
	self._primary_text = self._buff_settings.value_enabled and (data.primary_text or self:get_value_display_string(data.value)) or ""
	
	self._secondary_text = self._buff_settings.timer_enabled and (data.secondary_text or (self._time_rem and self._clbk_format_time(self._time_rem))) or ""
	
	
	
	local gui_index = 1 -- style setting
	local gui_item = self:recreate_gui(gui_index)
	if gui_item and data.c_x and data.c_y then
		gui_item._panel:set_center(data.c_x,data.c_y)
	end
end

-- generic timer-based buff;
-- special behavior (eg. state checks like sicario in-smoke status) should be implemented as a child class with a method overload
function BuffHandlerBase:update(t,dt,chk_poll)
	local state 
	if chk_poll then
		state = self:upd_poll_value(t,dt)
	end

	state = state or self:upd_timer(t,dt)
	state = state or self:upd_stacks(t,dt)
	
	state = state or self:upd_chk_visible(t,dt)
	
	return state or self._manager.BUFF_STATES.RESUME
end

function BuffHandlerBase:upd_timer(t,dt)
	if self._end_t then
		local time_format_func = self._clbk_format_time
		if self._end_t <= t then
			-- indicate removal desired
			if self._buff_tweakdata.should_show_progress and self._buff_tweakdata.use_timer_progress then
				self:set_progress(0)
			end
			if self._buff_settings.timer_enabled and time_format_func then
				self:set_secondary_text(time_format_func(0))
			end
			self._time_rem = 0
--			KineticTrackerCore:Log("Buff expired " .. self._id,{color=Color("ffd700")})
			if not self._buff_tweakdata.no_timer_removal then
				return self._manager.BUFF_STATES.REMOVE
			end
		else
			local time_rem = math.max(self._end_t - t,0)
			self._time_rem = time_rem
			local buff_setting = self._buff_settings
			local user_settings = self._user_settings
			
			if buff_setting.timer_flashing_threshold then -- if it even should flash
				local flash_mode,timer_flashing_threshold,timer_flashing_speed
				if buff_setting.use_timer_override then
					flash_mode = buff_setting.timer_flashing_mode
					timer_flashing_threshold = buff_setting.timer_flashing_threshold or 0
					timer_flashing_speed = buff_setting.timer_flashing_speed
				else
					flash_mode = user_settings.global_timer_flashing_mode
					timer_flashing_threshold = user_settings.global_timer_flashing_threshold
					timer_flashing_speed = user_settings.global_timer_flashing_speed
				end
				
				if flash_mode == 2 or (flash_mode == 1 and timer_flashing_threshold > time_rem) then
					if self._gui_item then
						self._gui_item:set_secondary_text_flash(timer_flashing_speed)
					end
				end
			end
			
			if self._total_t and self._buff_tweakdata.should_show_progress and self._buff_tweakdata.use_timer_progress then
				-- feed visual progress
				self:set_progress(time_rem / self._total_t)
			end
			if self._buff_settings.timer_enabled and time_format_func then
				self:set_secondary_text(time_format_func(time_rem))
			end
		end
	end	
end

-- manually fetch/calculate values from the game, for cases where the buff's values are normally handled by an updater and polled on relevant event
-- eg. biker, which has stacks stored extraneously with per-stack timers;
-- coroutine-based buffs still need to be guessed or have their coroutine functions overloaded
-- note: only called in-game, not in-menu. 
-- this is the only method in the base class that is safe to call or access other game instance methods or members

-- return true if the buff has expired, which triggers removal
function BuffHandlerBase:upd_poll_value(t,dt)
	-- empty by default; should be overridden for special behaviors
	return nil
end

-- check whether the value is "empty" and should be hidden
function BuffHandlerBase:upd_chk_visible(t,dt)
	if self._buff_settings.always_show_persistent then
		return self._manager.BUFF_STATES.RESUME
	else
		local value = self:value()
		if value and self._buff_tweakdata.show_value then
			local visible = value > 0
			if visible ~= self:visible() then
				self:set_visible(visible)
				return self._manager.BUFF_STATES.CHANGE
			else
				return self._manager.BUFF_STATES.RESUME
			end
		end
--		if self._buff_tweakdata.show_timer then
			-- todo option to hide when timer <= 0
--		end
	end
end

function BuffHandlerBase:is_value_at_threshold_maximum()
	local value = self._value
	local display_settings = self._buff_settings
	return
		value and type(value) == "number"
		and (display_settings.value_threshold_upper and value >= display_settings.value_threshold_upper)
end

-- called on change in value, or when timer reaches 0;
-- check whether this item should be hidden
--function BuffHandlerBase:check_state(display_settings)
--end


function BuffHandlerBase:recreate_gui(gui_index)
	self._clbk_format_time = self:generate_timer_display_callback()
	-- slightly inefficient in that the timer format generation runs twice on init, 
	-- but on the plus side it enables my laziness so i don't need to add a manual callback to update the timer format when the user tweaks any part of the timer format setting at all
	
	if self._gui_item then
		self._gui_item:destroy()
		self._gui_item = nil
	end
	
	local buff_gui = self._buff_guis[gui_index or 1]
	
	local buff_tweakdata = self._buff_tweakdata
	local buff_settings = self._buff_settings
	local is_aced = buff_tweakdata.is_aced
	local is_cooldown = buff_tweakdata.is_cooldown
	
	local value_color = buff_tweakdata.show_value and self:get_value_display_color(self._value)
	local timer_color = buff_tweakdata.show_timer and self:get_timer_display_color(self._time_rem)
	local name_color = is_cooldown and self._user_settings.buff_color_timer_cooldown and self.decimal_to_color(self._user_settings.buff_color_timer_cooldown)
	local should_show_progress = buff_tweakdata.should_show_progress -- todo user option?
	local icon_data = buff_tweakdata.icon_data
	local texture_data = {}
	if icon_data.source == "skill" then 
		texture_data.texture = "guis/textures/pd2/skilltree_2/icons_atlas_2"
		local skill_icon_size = 80
		local x,y = unpack(tweak_data.skilltree.skills[icon_data.skill_id].icon_xy)
		texture_data.texture_rect = {x * skill_icon_size,y * skill_icon_size,skill_icon_size,skill_icon_size}
	elseif icon_data.source == "perk" then
		texture_data.texture,texture_data.texture_rect = self.get_specialization_icon_data_by_tier(icon_data.tree,icon_data.card,false)
	elseif icon_data.source == "hud_icon" then 
		texture_data.texture,texture_data.texture_rect = tweak_data.hud_icons:get_icon_data(icon_data.skill_id)
	elseif icon_data.texture then 
		texture_data.texture,texture_data.texture_rect = icon_data.texture,icon_data.texture_rect
	end
	
	local gui_class = assert(buff_gui,"No buff gui " .. gui_index)
	local gui_item = gui_class:new(self._id,{ -- todo simplify this by just passing the item to the gui in the constructor
		name_text = self._name_text,
		name_color = name_color,
		primary_text = self._buff_settings.value_enabled and self._primary_text or "",
		secondary_text = self._buff_settings.timer_enabled and self._secondary_text or "",
		aced = is_aced,
		stacks = self._stacks,
		cooldown = should_show_progress,
		primary_color = value_color,
		secondary_color = timer_color,
		progress = self._progress,
		texture_data = texture_data,
		visible = self._visible
	},self._panel)
	
	self._gui_item = gui_item
	
	return gui_item
end

function BuffHandlerBase:generate_timer_display_callback()
	local buff_settings = self._buff_settings
	local user_settings = self._user_settings
	local precision,precision_threshold,show_minutes
	
	if buff_settings.use_timer_override then
		precision = self.TIMER_SETTING_PRECISION_PLACES_LOOKUP[buff_settings.timer_precision_places or 0] or 0
		precision_threshold = self.TIMER_SETTING_PRECISION_THRESHOLD_LOOKUP[buff_settings.timer_precision_threshold or 0] or 0
		show_minutes = buff_settings.timer_minutes_display == 2
	else
		precision = self.TIMER_SETTING_PRECISION_PLACES_LOOKUP[user_settings.global_timer_precision_places or 0] or 0
		precision_threshold = self.TIMER_SETTING_PRECISION_THRESHOLD_LOOKUP[user_settings.global_timer_precision_threshold or 0] or 0
		show_minutes = user_settings.global_timer_minutes_display == 2
	end
	
	local _seconds_format = ".%0" .. string.format("%i",precision) .."i"
	local precision_pow = math.pow(10,precision)
	
	local SECONDS_ABBREV_STR = "s"
	local SECONDS_FORMAT_TEMPLATE
	if show_minutes then
		SECONDS_FORMAT_TEMPLATE = "%02d"
	else
		SECONDS_FORMAT_TEMPLATE = "%d"
	end
	local MINUTES_FORMAT = "%01i:"
	
	return function(seconds)
		local str = ""
		local seconds_format = SECONDS_FORMAT_TEMPLATE
		if precision >= 1 and seconds < precision_threshold then 
	--		seconds_format = "%02." .. string.format("%i",precision) .. "f"
			seconds_format = seconds_format .. string.format(_seconds_format,(seconds - math.floor(seconds)) * precision_pow)
		end
		
		if show_minutes then 
			local _minutes = math.min(seconds / 60,99)
			local _seconds = seconds % 60
			str = string.format(MINUTES_FORMAT .. seconds_format,_minutes,_seconds)
		else
			str = string.format(seconds_format,seconds) .. SECONDS_ABBREV_STR
		end
		return str
	end
end

-- buffs that modify their display value should be implemented as child classes that overload this method (eg. health is multiplied by 10 to get display value)
function BuffHandlerBase:get_value_display_string(value)
	value = value or self._value
	if value and self._buff_tweakdata.show_value then -- value_enabled is only set if _buff_tweakdata.show_value is enabled already
		return string.format(self._format_str,value) or ""
	end
	return ""
end

-- returns Color
function BuffHandlerBase:get_value_display_color(value)
	if not self._buff_tweakdata.show_value then return end
	
	local color_dec
	if self._buff_settings.use_value_color_override then -- overrides global settings
		if self:is_value_at_threshold_maximum() then
			color_dec = self._buff_settings.buff_color_value_full
		else
			color_dec = self._buff_settings.buff_color_value_normal
		end
	else
		if self:is_value_at_threshold_maximum() then
			color_dec = self._user_settings.buff_color_value_full
		else
			color_dec = self._user_settings.buff_color_value_normal
		end
	end
	return self.decimal_to_color(color_dec)
end

-- returns Color
function BuffHandlerBase:get_timer_display_color(n)
	if not self._buff_tweakdata.show_timer then return end
	local color_dec
	if self._buff_settings.use_timer_override then
		color_dec = self._buff_settings.buff_color_timer_normal
	else	
		color_dec = self._user_settings.buff_color_timer_normal
	end
	return self.decimal_to_color(color_dec)
end

function BuffHandlerBase:set_name_text(s,...) -- buff name text
	self._name_text = s
	if self._gui_item then
		self._gui_item:set_name_text(s,...)
	end
end

--[[
function BuffHandlerBase:set_name_text_color(color,...)
	self._name_text = s
	if self._gui_item then
		self._gui_item:set_name_text(color,...)
	end
end
--]]

function BuffHandlerBase:set_primary_text(s,color,...) -- stack text
	self._primary_text = s
	if self._gui_item then
		self._gui_item:set_primary_text(s,...)
		if color then
			self._gui_item:set_primary_text_color(color)
		end
	end
end

function BuffHandlerBase:set_primary_text_color(color,...)
	if self._gui_item then
		self._gui_item:set_primary_text_color(color,...)
	end
end

function BuffHandlerBase:set_secondary_text(s,color,...) -- timer text
	self._secondary_text = s
	if self._gui_item then
		self._gui_item:set_secondary_text(s,...)
		if color then
			self._gui_item:set_secondary_text_color(color)
		end
	end
end

function BuffHandlerBase:set_secondary_text_color(color,...)
	if self._gui_item then
		self._gui_item:set_secondary_text_color(color,...)
	end
end

function BuffHandlerBase:set_progress(n,...)
	self._progress = n
	if self._gui_item then
		self._gui_item:set_progress(n,...)
	end
end


function BuffHandlerBase:upd_stacks(t,dt)
	local gui_item = self:gui_item()
	local num_stacks = 0
	for id,stack in pairs(self._stacks) do
		num_stacks = num_stacks + 1
		if stack.end_t then
			if stack.end_t <= t then
				-- expired
				self:remove_stack(id)
			else
				-- not expired yet, upd progress
				if stack.total_t then
					local progress = (stack.end_t - t) / stack.total_t
					stack.progress = progress
					if gui_item then
						gui_item:set_stack_progress(id,progress)
					end
				end
			end
		end
	end
	self._num_stacks = num_stacks
end

-- stack management;
-- basically a miniature buff with only a few specific visual features.
-- no mutators!
function BuffHandlerBase:add_stack(id,data)
	local stack = self._stacks[id]
	local gui_item = self:gui_item()
	if stack then
		if data.end_t then
			stack.end_t = data.end_t
		end
		if data.total_t then
			stack.total_t = data.total_t
		end
		if data.progress then
			stack.progress = data.progress
			if gui_item then
				gui_item:set_stack_progress(id,data.progress)
			end
		elseif stack.total_t and stack.end_t then
--			local progress = (stack.end_t - Application:time()) / stack.total_t
--			stack.progress = progress
--			if gui_item then
--				gui_item:set_stack_progress(id,progress)
--			end
		end
		
		if data.color then
			stack.color = data.color
			if gui_item then
				gui_item:set_stack_color(id,data.color)
			end
		end
		
		return
	end
	
	local progress
	if data.progress then
		progress = data.progress
	elseif data.end_t and data.total_t then
		progress = (data.end_t - Application:time()) / data.total_t
	end
	local new_stack = {
		end_t = data.end_t,
		total_t = data.total_t,
		progress = progress,
		color = data.color
	}
	self._stacks[id] = new_stack
	if gui_item then
		gui_item:add_stack(id,new_stack)
	end
	self._num_stacks = self._num_stacks + 1 -- the number of stacks is polled every frame, but updating the count here will ensure that any queries to the count will still be accurate between updates
	return new_stack
end
function BuffHandlerBase:remove_stack(id)
	self._stacks[id] = nil
	local gui_item = self:gui_item()
	if gui_item then
		gui_item:remove_stack(id)
	end
end
function BuffHandlerBase:clear_stacks()
	local gui_item = self:gui_item()
	for id,stack in pairs(self._stacks) do 
		self._stacks[id] = nil
--		if gui_item then
--			gui_item:remove_stack(id)
--		end
	end
	if gui_item then
		gui_item:clear_stacks()
	end
end

function BuffHandlerBase:set_stack_color(id,color,...)
	local gui_item = self:gui_item()
	if gui_item then
		gui_item:set_stack_color(id,color,...)
	end
end

function BuffHandlerBase:set_stacks_visible(state,...)
	local gui_item = self:gui_item()
	if gui_item then
		gui_item:set_stacks_visible(state,...)
	end
end

function BuffHandlerBase:set_stack_progress(id,progress,...)
	local gui_item = self:gui_item()
	if gui_item then
		gui_item:set_stack_progress(id,progress,...)
	end
end


function BuffHandlerBase:set_value(value)
	if value ~= self._value then
		self:_set_value(value)
		self:set_primary_text(self:get_value_display_string(value),self:get_value_display_color(value))
	end
end

function BuffHandlerBase:_set_value(value)
	self._value = value
end

function BuffHandlerBase:set_end_t(end_t)
	self._end_t = end_t
end

function BuffHandlerBase:set_total_t(total_t)
	self._total_t = total_t
end

function BuffHandlerBase:set_user_data(user_data)
	self._user_data = user_data
end

function BuffHandlerBase:set_visible(state)
	self._visible = state and true or false
	if self._gui_item then
		self._gui_item:set_visible(self._visible)
	end
end

function BuffHandlerBase:visible()
	return self._visible
end

function BuffHandlerBase:id()
	return self._id
end
function BuffHandlerBase:value()
	return self._value
end
function BuffHandlerBase:end_t()
	return self._end_t
end
function BuffHandlerBase:total_t()
	return self._total_t
end
function BuffHandlerBase:peer_id()
	return self._peer_id
end
function BuffHandlerBase:user_data()
	return self._user_data
end
function BuffHandlerBase:gui_item()
	return self._gui_item
end

function BuffHandlerBase:pre_destroy()
	if self._gui_item then
		self._gui_item:destroy()
		self._gui_item = nil
	end
	self._manager = nil
	self._clbk_format_time = nil
end

function BuffHandlerBase:animate_move(x,y)
	if self._gui_item then
		self._gui_item:animate_move(x,y)
	end
end

return BuffHandlerBase