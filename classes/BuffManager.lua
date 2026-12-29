--local
BuffManager = blt_class()

BuffManager.ALIGNMENT = {
	TOP_LEFT = 1, -- anchored top, left aligned (fill left to right)
	TOP_CENTER = 2, -- anchored top, center aligned (fill left to right)
	TOP_RIGHT = 3, -- anchored top, right aligned (fill right to left)
	BOTTOM_LEFT = 4, -- anchored bottom, left aligned (fill left to right)
	BOTTOM_CENTER = 5, -- anchored bottom, center aligned (fill left to right)
	BOTTOM_RIGHT = 6, -- anchored bottom, right aligned (fill right to left)
	LEFT_TOP = 7, -- anchored left, top aligned (fill top to bottom)
	LEFT_CENTER = 8, -- anchored left, vertical center aligned (fill top to bottom)
	LEFT_BOTTOM = 9, -- anchored left, bottom aligned (fill bottom to top)
	RIGHT_TOP = 10, -- anchored right, top aligned (fill top to bottom)
	RIGHT_CENTER = 11, -- anchored right, vertical center aligned (fill top to bottom)
	RIGHT_BOTTOM = 12 -- anchored right, bottom aligned (fill bottom to top)
}


BuffManager.BUFF_STATES = {
	RESUME = 1, -- please do nothing to the cook
	CHANGE = 2, -- on state change; trigger a sort
	REMOVE = 3  -- remove buff queued
}


-- event handler/listener for various buff procs;
-- receives buff data, parses it, and gives the processed buff data to the buff instance

function BuffManager:init(params)
	
	-- general user settings
	self._settings = params.user_settings
	
	-- buff-specific settings
	self._buff_settings = params.buff_settings
	
	-- buff tweakdata (as defined by loaded modules)
	self._tweakdata = params.tweakdata
	
	self._handlers = params.handler_classes
	
	self._buff_lookups = params.buff_lookups
	
	self._buffhandler_baseclass = assert(self._handlers._default or KineticTrackerCore:require("classes/BuffHandlerBase"),"BuffHandlerBase class missing!")
	
	self._is_in_game = params.is_in_game
	
	-- active buffs
	self._buffs = {}
end

function BuffManager:Log(...)
	if _G.Console then
		Console:Log(...)
	end
end

function BuffManager:Print(...)
	if _G.Console then
		Console:Print(...)
	end
end


function BuffManager:SetPanel(panel)
	if panel and alive(panel) and not alive(self._panel) then
		local uid = string.match(tostring(self),"%x+$")
		self._panel = panel:panel({
			name = "tracker_display_panel_" .. uid,
			valign = "grow",
			halign = "grow",
			w = panel:w(),
			h = panel:h(),
			alpha = 1,
			visible = true,
			layer = 2
--			w = self._settings.buffs_w,
--			h = self._settings.buffs_h,
--			x = self._settings.buffs_x,
--			y = self._settings.buffs_y
		})
	end
end

function BuffManager:Panel()
	return self._panel
end

-- caution: dangerous to call this while buffs are active!
-- empty all buffs before using, or call recreation of all buff guis after using (BEFORE NEXT UPD FRAME)
function BuffManager:RemovePanel()
	if alive(self._panel) then
		self._panel:parent():remove(self._panel)
		self._panel = nil
	end
end

-- triggers all instantiated buffs to destroy and recreate their gui objects
function BuffManager:RecreateBuffGuis()
	for buff_id,buff in pairs(self._buffs) do 
		buff:recreate_gui(1) -- todo get buff style from settings
	end
end

function BuffManager:AddBuff(id,params,skip_sort,peer_id)

	local new_buff,priority = self:_AddBuff(id,params,skip_sort,peer_id)
	if not new_buff then
		return
	end
	
	table.insert(self._buffs,priority,new_buff)
	
	if not skip_sort then
		self:SortBuffs()
	end
	return new_buff
end

function BuffManager:_AddBuff(id,params,skip_sort,peer_id)
	self:Print("BuffManager:AddBuff()",id,"v=",params.value,"t=",params.end_t)
	
	--if not Utils:IsInHeist() then
	--	return
	--end
	if not alive(self._panel) then
		return
	end
	
	local settings = self._settings
	
	local buff_tweakdata = id and self._tweakdata[id]
	local buff_settings = self._buff_settings[id]
	if not buff_tweakdata then
		self:Print("BuffManager:AddBuff(): Invalid buff!",id)
		return
	end
	if buff_tweakdata.disabled then 
		--don't keep track of hard-disabled buffs;
		--unlike soft-disabled buffs, these have no possibility of being re-enabled in a session
		
--		self:Print("BuffManager:AddBuff(): buff is disabled!",id)
		return
	end
	
	local existing_buff = self:GetBuff(id,peer_id)
	if existing_buff then 
		self:_SetBuff(existing_buff,params,true)
--		self:Print("BuffManager:AddBuff(): buff already exists!",id)
		return -- don't return existing bc we don't want to return add a duplicate entry in AddBuff()
	end
	
	local handler_class = self._handlers[id] or self._buffhandler_baseclass
	
	-- default visible unless specified otherwise
	local visible = buff_settings.enabled and params.visible ~= false
	
	local c_x,c_y,toast_timer
	if settings.toast_timer > 0 then
		c_x = settings.toast_x
		c_y = settings.toast_y
		toast_timer = settings.toast_timer
	end
	
	-- fadein
	local new_buff = handler_class:new({
		id = id,
		value = params.value, -- O/nil, standard. whatever value represents the buff
		end_t = params.end_t, -- float/nil, standard. remaining duration of the timer
		total_t = params.total_t or (params.end_t and (params.end_t - Application:time())), -- float/nil, standard. default maximum of the timer
		peer_id = peer_id,
		user_data = params.user_data, -- table/nil, nonstandard
		visible = visible,
		buff_tweakdata = buff_tweakdata,
		buff_settings = buff_settings,
		user_settings = settings,
		manager = self,
		c_x = c_x,
		c_y = c_y,
		panel = self._panel
	})
	
	if toast_timer then
		local gui_item = new_buff:gui_item()
		local clbk_done = function(o)
			self:SortBuffs()
		end
		gui_item:animate_wait(gui_item._panel,"sort",1,clbk_done)
	end
	
	local buff_index = #self._buffs + 1
	--[[
	local panel_w,panel_h = self._panel:size()
	local w,h = new_buff:gui_item()._panel:size()
	local get_xy = self:get_align_callbacks(settings.buffs_orientation)
	local x2,y2 = get_xy(buff_index,buff_index,w,h,panel_w,panel_h)
	
	new_buff:animate_move(x2,y2)
	--]]
	
	return new_buff,buff_index
end

function BuffManager:RemoveBuff(id,peer_id,skip_sort)
	self:Print("Removing buff",id,peer_id,skip_sort)
	local check_peer_id = peer_id ~= nil
	for i,buff in pairs(self._buffs) do 
		if buff._id == id and (not check_peer_id or peer_id == buff._peer_id) then 
			self:_RemoveBuff(buff)
			table.remove(self._buffs,i)
			if not skip_sort then
				self:SortBuffs()
			end
			return buff
		end
	end
end

function BuffManager:_RemoveBuff(buff)
	buff:pre_destroy()
end

function BuffManager:_SetBuff(buff,params,skip_sort)
	if params.user_data ~= nil then
		buff:set_user_data(params.user_data)
	end
	
	if params.value ~= nil then
		buff:set_value(params.value)
	end
	
	--if setting the timer, assume it will be handled in the next update frame
	if params.end_t ~= nil then
		buff:set_end_t(params.end_t)
	end
	if params.total_t ~= nil then
		buff:set_total_t(params.total_t)
	end
	
	if not skip_sort then
		self:SortBuffs()
	end
	
	return buff
end

function BuffManager:SetBuff(id,params,skip_sort)
	local buff = self:GetBuff(id)
	if not buff then
		return --self:AddBuff(id,params)
	end
	return self:_SetBuff(buff,params,skip_sort)
end

function BuffManager:GetBuff(id,peer_id)
	local check_peer_id = peer_id ~= nil
	for i,buff_data in pairs(self._buffs) do 
		if buff_data._id == id and (not check_peer_id or peer_id == buff_data._peer_id) then 
			return buff_data,i
		end
	end
end


function BuffManager:ClearBuffs()
	for i,buff in pairs(self._buffs) do 
		self:_RemoveBuff(buff)
		self._buffs[i] = nil
	end
	
	-- could sort here but tbh what's the point lol
end

-- only arranges visual order according to internal order;
-- does not change internal order
function BuffManager:SortBuffs()
	if not alive(self._panel) then
		return
	end
	local get_xy = self:get_align_callbacks(self._settings.buffs_orientation)
	local anim_sort_duration_long = 1
	local anim_sort_duration_short = 0.5
	local panel_w,panel_h = self._panel:size()
	local num_buffs = #self._buffs
	local j = 1
	for i,buff in ipairs(self._buffs) do 
		local gui_item = buff:gui_item()
		if gui_item then 
			if gui_item:visible() then --and not is presenting
				local panel = gui_item._panel
				
				local w,h = panel:size()
				local x2,y2 = get_xy(j,num_buffs,w,h,panel_w,panel_h)
				
				local x1,y1 = panel:position()
				local dx,dy = x2-x1,y2-y1
				
				if gui_item:stop_animate(panel,"sort") then
					-- interrupt existing sort, so start a new, faster sort
					
					-- sort at full speed instead of sin
					gui_item:animate(panel,"sort",function(o)
						over(anim_sort_duration_short,function(lerp)
							local n = math.sin(lerp * 90)
							o:set_position(x1+dx*n,y1+dy*n)
						end)
						o:set_position(x2,y2)
					end)
				else
					gui_item:animate(panel,"sort",function(o)
						over(anim_sort_duration_long,function(lerp)
							local n = math.sin(lerp * 90) ^ 2
							o:set_position(x1+dx*n,y1+dy*n)
						end)
						o:set_position(x2,y2)
					end)
				end
				j = j + 1
			end
			
		end
	end
end

function BuffManager:Update(t,dt)
--	Console:SetTracker(string.format("%0.2f",t),1)
	local do_sort = false
	for i=#self._buffs,1,-1 do 
		local buff = self._buffs[i]
		local state = buff:update(t,dt,self._is_in_game)
		if state == self.BUFF_STATES.RESUME then
			-- nothing; buff is already hidden or shown, state not changed
		elseif state == self.BUFF_STATES.REMOVE then
			-- buff is done, so remove it
			buff:pre_destroy()
			table.remove(self._buffs,i)
			do_sort = true
		elseif state == self.BUFF_STATES.CHANGE then
			-- buff was hidden or shown on this frame after being previously shown or hidden (respectively)
			-- so update the buff order here
			
			-- new buff, so send to back
			buff = table.remove(self._buffs,i)
			table.insert(self._buffs,#self._buffs+1,buff)
			do_sort = true
		end
	end
	if do_sort then
		self:SortBuffs()
	end
end

-- only top left alignment is implemented
function BuffManager:get_align_callbacks(index)
	index = index or 1
	
	if 		index == self.ALIGNMENT.TOP_LEFT		then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_row = math.max(1,math.floor(panel_w / w))
			local j = i-1
			local x = (j % num_per_row) * w
			local y = math.floor(j / num_per_row) * h
			return x,y
		end
	elseif	index == self.ALIGNMENT.TOP_CENTER		then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_row = math.max(1,math.floor(panel_w / w))
			local j = i-1
			local x = panel_w/2 - (w * (j-(num_per_row/2)))
			local y = math.floor(j / num_per_row) * h
			return x,y
		end
	elseif	index == self.ALIGNMENT.TOP_RIGHT		then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_row = math.max(1,math.floor(panel_w / w))
			local j = i-1
			local x = panel_w - (j % num_per_row) * w
			local y = math.floor(j / num_per_row) * h
			return x,y
		end
	elseif	index == self.ALIGNMENT.BOTTOM_LEFT		then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_row = math.max(1,math.floor(panel_w / w))
			local j = i-1
			local x = (j % num_per_row) * w
			local y = math.ceil(j / num_per_row) * h
			return x,y
		end
	elseif	index == self.ALIGNMENT.BOTTOM_CENTER	then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_row = math.max(1,math.floor(panel_w / w))
			local j = i-1
			local x = panel_w/2 - (w * ((j % num_per_row)-(num_per_row/2)))
			local y = panel_h - math.ceil(j / num_per_row) * h
			return x,y
		end
	elseif	index == self.ALIGNMENT.BOTTOM_RIGHT	then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_row = math.max(1,math.floor(panel_w / w))
			local j = i-1
			local x = (j % num_per_row) * w
			local y = math.ceil(j / num_per_row) * h
			return x,y
		end
	elseif	index == self.ALIGNMENT.LEFT_TOP		then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_column = math.max(1,math.floor(panel_h / h))
			local j = i-1
			local x = math.floor(j / num_per_column) * w
			local y = (j % num_per_column) * h
			return x,y
		end
	elseif	index == self.ALIGNMENT.LEFT_CENTER		then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_column = math.max(1,math.floor(panel_h / h))
			local j = i-1
			local x = math.floor(j / num_per_column) * w
			local y = panel_h/2 - (h * ((j % num_per_column)-(num_per_column/2)))
			return x,y
		end
	elseif	index == self.ALIGNMENT.LEFT_BOTTOM		then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_column = math.max(1,math.floor(panel_h / h))
			local j = i-1
			local x = math.floor(j / num_per_column) * w
			local y = panel_h - (j % num_per_column) * h
			return x,y
		end
	elseif	index == self.ALIGNMENT.RIGHT_TOP		then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_column = math.max(1,math.floor(panel_h / h))
			local j = i-1
			local x = panel_w - math.ceil(j / num_per_column) * w
			local y = (j % num_per_column) * h
			return x,y
		end
	elseif	index == self.ALIGNMENT.RIGHT_CENTER	then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_column = math.floor(panel_h / h)
			local j = i-1
			local x = panel_w - math.ceil(j / num_per_column) * w
			local y = panel_h/2 - (h * ((j % num_per_column)-(num_per_column/2)))
			return x,y
		end
	elseif	index == self.ALIGNMENT.RIGHT_BOTTOM	then
		return function(i,total,w,h,panel_w,panel_h)
			local num_per_column = math.floor(panel_h / h)
			local j = i-1
			local x = panel_w - math.ceil(j / num_per_column) * w
			local y = panel_h - (j % num_per_column) * h
			return x,y
		end
	end
	error("Unknown alignment index:" .. tostring(index))
end

function BuffManager:SetPreviewAreaVisible(state)
	for _,buff in pairs(self._buffs) do 
		local gui_item = buff:gui_item()
		if gui_item then
			gui_item:set_preview_area_visible(state)
		end
	end
end



-- Buff ID getters

function BuffManager:GetBuffIdFromProperty(name)
	return self._buff_lookups.property[name]
end

function BuffManager:GetBuffIdFromTemporaryProperty(name)
	return self._buff_lookups.temporary_property[name]
end

function BuffManager:GetBuffIdFromTemporaryUpgrade(category,upgrade)
	return self._buff_lookups.temporary_upgrade[category] and self._buff_lookups.temporary_upgrade[category][upgrade]
end

function BuffManager:GetBuffIdFromCooldownUpgrade(category,upgrade)
	return self._buff_lookups.cooldown_upgrade[category] and self._buff_lookups.cooldown_upgrade[category][upgrade]
end


-- there's no getter for temp property time in vanilla;
-- may as well get both time and value
function BuffManager.get_temporary_property(pm,prop)
	local time = Application:time()

	local property = pm._temporary_properties._properties[prop]
	if property and time <= property[2] then
		return property[1],property[2]
--	elseif pm._properties[prop] then
--		pm._properties[prop] = nil
	end

	return
end


-- Property events

function BuffManager:on_set_property(pm,name,value)
	local buff_id = self:GetBuffIdFromProperty(name)
	if buff_id then
		self:AddBuff(buff_id,{value=value})
	else
		self:Print("on_set_property() Bad buff_id for property",name)
	end
end

function BuffManager:on_add_to_property(pm,name,value)
	local buff_id = self:GetBuffIdFromProperty(name)
	if buff_id then
		local _value = pm:get_property(name)
		self:AddBuff(buff_id,{value=_value,add=value})
	else
		self:Print("on_add_to_property() Bad buff_id for property",name)
	end
end

function BuffManager:on_mul_to_property(pm,name,value)
	local buff_id = self:GetBuffIdFromProperty(name)
	if buff_id then
		local _value = pm:get_property(name)
		self:AddBuff(buff_id,{value=_value,mul=value})
	else
		self:Print("on_mul_to_property() Bad buff_id for property",name)
	end
end

function BuffManager:on_remove_property(pm,name)
	local buff_id = self:GetBuffIdFromProperty(name)
	if buff_id then
		self:RemoveBuff(buff_id)
	else
		self:Print("on_remove_property() Bad buff_id for property",name)
	end
end


-- Temporary property events

function BuffManager:on_activate_temporary_property(pm,name,time,value)
	 -- don't believe UnitNetworkHandler:revive_player(), time is the end_time, not duration
	local buff_id = self:GetBuffIdFromTemporaryProperty(name)
	if buff_id then
		local current_value,current_time = self.get_temporary_property(pm,name)
--		Print("on_activate_temporary_property",name,"t",current_time,"v",current_value)
		if current_value and current_time then
			self:AddBuff(buff_id,{value=current_value,end_t = current_time,total_t = current_time - Application:time()})
		end
	end
end

function BuffManager:on_add_to_temporary_property(pm,name,time,value)
	local buff_id = self:GetBuffIdFromTemporaryProperty(name)
	if buff_id then
		local current_value,current_time = self.get_temporary_property(pm,name)
--		Print("on_add_to_temporary_property",name,"t",current_time,"v",current_value)
		if current_value and current_time then
			self:AddBuff(buff_id,{value=current_value,end_t = current_time})
		end
	end
end

function BuffManager:on_remove_temporary_property(pm,name)
	local buff_id = self:GetBuffIdFromTemporaryProperty(name)
	if buff_id then
		self:RemoveBuff(buff_id)
	end
end


-- Temporary upgrade events

function BuffManager:on_activate_temporary_upgrade(pm,category,upgrade)
	local upgrade_value = pm:upgrade_value(category,upgrade,0)
	if upgrade_value == 0 then
		return
	end
	local temp_upgrade = pm._temporary_upgrades[category] and pm._temporary_upgrades[category][upgrade]
	if temp_upgrade then
		local buff_id = self:GetBuffIdFromTemporaryUpgrade(category,upgrade)
		if buff_id then
--			local expire_t = pm:get_activate_temporary_expire_time(category,upgrade)
			local expire_t = temp_upgrade.expire_time
			local value = upgrade_value[1]
			local total_t = upgrade_value[2]
			self:AddBuff(buff_id,{value=value,end_t = expire_t,total_t = total_t})
		end
	end
end

function BuffManager:on_extend_temporary_upgrade(pm,category,upgrade,time)
	local temp_upgrade = pm._temporary_upgrades[category] and pm._temporary_upgrades[category][upgrade]
	if temp_upgrade then
		local buff_id = self:GetBuffIdFromTemporaryUpgrade(category,upgrade)
		if buff_id then
			self:SetBuff(buff_id,{expire_t = temp_upgrade.expire_time},true)
		end
	end
end

function BuffManager:on_deactivate_temporary_upgrade(pm,category,upgrade)
	local buff_id = self:GetBuffIdFromTemporaryUpgrade(category,upgrade)
	if buff_id then
		self:RemoveBuff(buff_id)
	end
end

function BuffManager:on_activate_temporary_upgrade_by_level(pm,category,upgrade,level)
	local upgrade_level = pm:upgrade_level(category, upgrade, 0) or 0

	if upgrade_level < level then
		return
	end
	
	local upgrade_value = pm:upgrade_value_by_level(category,upgrade,level,0)
	if upgrade_value == 0 then 
		return
	end

	local temp_upgrade = pm._temporary_upgrades[category] and pm._temporary_upgrades[category][upgrade]
	if temp_upgrade then
		local buff_id = self:GetBuffIdFromTemporaryUpgrade(category,upgrade)
		if buff_id then
--			local expire_t = pm:get_activate_temporary_expire_time(category,upgrade)
			local expire_t = temp_upgrade.expire_time
			local value = upgrade_value[1]
			local total_t = upgrade_value[2]
			self:AddBuff(buff_id,{value=value,end_t = expire_t,total_t = total_t})
		end
	end
end


-- Cooldown upgrade events

function BuffManager:on_aquire_cooldown_upgrade(pm,upgrade) -- upgrade is a table
	-- used when acquiring the skill from the skill tree (or loading a skill loadout from save file);
	-- not very useful for the buff tracker
end

function BuffManager:on_unaquire_cooldown_upgrade(pm,upgrade) -- upgrade is a table
	local buff_id = self:GetBuffIdFromCooldownUpgrade(upgrade.category,upgrade.upgrade)
	if buff_id then
		self:RemoveBuff(buff_id,nil,false)
	end
end

function BuffManager:on_disable_cooldown_upgrade(pm,category,upgrade)
	local buff_id = self:GetBuffIdFromCooldownUpgrade(category,upgrade)
	if buff_id then
		local data = managers.player:upgrade_value("cooldown", "long_dis_revive", 0)
		if data and data ~= 0 then
			local value = data[1] -- cooldown upgrades are only used for inspire aced cooldown; value 1 is success chance (100% as of U100), so not useful to us
			local total_t = data[2]
			local expire_t = pm:get_disabled_cooldown_time(category,upgrade)
			self:AddBuff(buff_id,{value=value,end_t = expire_t,total_t = total_t})
		end
	end
end



-- Pocket ECM Jammer events

function BuffManager:on_start_pocket_ecm_jammer(inv_ext,end_time)
	local session = managers.network:session()
	local peer = session and session:peer_by_unit(inv_ext._unit)
	local peer_id = peer and peer:id() or 1
	
	--if not peer_id then
	--	self:Print("ERROR: BuffManager:on_start_pocket_jammer() Bad peer/peer_id for inventory extension",inv_ext)
	--	return
	--end
	
	end_time = end_time or inv_ext:get_jammer_time()
	self:AddBuff("pocket_ecm_jammer",
		{
			value = true, -- filler
			end_t = TimerManager:game():time() + end_time,
			total_t = end_time
		},
		false,
		peer_id
	)
end

function BuffManager:on_stop_pocket_ecm_jammer(inv_ext)
	local session = managers.network:session()
	local peer = session and session:peer_by_unit(inv_ext._unit)
	local peer_id = peer and peer:id() or 1
	
	--if not peer_id then
	--	self:Print("ERROR: BuffManager:on_stop_pocket_jammer() Bad peer/peer_id for inventory extension",inv_ext)
	--	return
	--end
	
	self:RemoveBuff("pocket_ecm_jammer",peer_id)
end

function BuffManager:on_start_pocket_ecm_feedback(inv_ext,end_time)
	local session = managers.network:session()
	local peer = session and session:peer_by_unit(inv_ext._unit)
	local peer_id = peer and peer:id() or 1
	
	--if not peer_id then
	--	self:Print("ERROR: BuffManager:on_start_pocket_ecm_feedback() Bad peer/peer_id for inventory extension",inv_ext)
	--	return
	--end
	
	end_time = end_time or inv_ext:get_jammer_time()
	
	local interval,range = inv_ext:get_feedback_values()
	if interval == 0 or range == 0 then
		return false
	end
	local nr_ticks = math.max(1, math.floor(end_time / interval))
	
	self:AddBuff("pocket_ecm_feedback",
		{
			value = nr_ticks,
			end_t = TimerManager:game():time() + end_time,
			total_t = end_time
		},
		false,
		peer_id
	)
end

function BuffManager:on_stop_pocket_ecm_feedback(inv_ext)
	local session = managers.network:session()
	local peer = session and session:peer_by_unit(inv_ext._unit)
	local peer_id = peer and peer:id() or 1
	
	--if not peer_id then
	--	self:Print("ERROR: BuffManager:on_stop_pocket_ecm_feedback() Bad peer/peer_id for inventory extension",inv_ext)
	--	return
	--end
	
	self:RemoveBuff("pocket_ecm_feedback",peer_id)
end

function BuffManager:on_pocket_ecm_feedback_tick(inv_ext)
	local session = managers.network:session()
	local peer = session and session:peer_by_unit(inv_ext._unit)
	local peer_id = peer and peer:id() or 1
	
	--if not peer_id then
	--	self:Print("ERROR: BuffManager:on_pocket_ecm_feedback_tick() Bad peer/peer_id for inventory extension",inv_ext)
	--	return
	--end
	
	local jammer_data = inv_ext._jammer_data
	if not jammer_data then
		return
	end
	
	self:SetBuff("pocket_ecm_feedback",
		{
			value = jammer_data.nr_ticks
		},
		false,
		peer_id
	)
end





-- from here onward, buff-specific events

function BuffManager:on_headshot_dealt(pm)
	-- bullseye
	if pm._on_headshot_dealt_t then
		if pm:has_category_upgrade("player", "headshot_regen_armor_bonus", 0) then
--			Print("end_t",pm._on_headshot_dealt_t,"total_t",tweak_data.upgrades.on_headshot_dealt_cooldown,"appt",Application:time(),"timer_t",TimerManager:game():time())
			self:AddBuff("bullseye_cooldown",{value=value,end_t = pm._on_headshot_dealt_t,total_t = tweak_data.upgrades.on_headshot_dealt_cooldown})
			
--			Console:SetTracker(string.format("hs %0.3f",pm._on_headshot_dealt_t),2)
		end
	end
end

function BuffManager:on_killshot(pm,killed_unit,variant,headshot,weapon_id)
	if pm._target_kills_double_drop then
		self:AddBuff("scavenger",{value = pm._target_kills_double_drop - (pm._num_kills % pm._target_kills_double_drop)})
	end
	
	local gain_throwable_per_kill = pm:upgrade_value("team", "crew_throwable_regen", 0)
	if gain_throwable_per_kill ~= 0 then
		self:AddBuff("crew_throwable_per_kill",{value=gain_throwable_per_kill - pm._throw_regen_kills})
	end

	
	local end_t = pm._on_killshot_t
	local total_t = Application:time() - end_t
	if pm:has_category_upgrade("player","killshot_regen_armor_bonus") then
		self:AddBuff("tension",{end_t = end_t,total_t = total_t})
	end
	if pm:has_category_upgrade("player","killshot_close_regen_armor_bonus") then
		self:AddBuff("overdose",{end_t = end_t,total_t = total_t})
	end
	if pm:has_category_upgrade("player","melee_kill_life_leech") then
		self:AddBuff("clean_hit",{end_t = end_t,total_t = total_t})
	end
	if pm:has_category_upgrade("player","killshot_close_panic_chance") then
		self:AddBuff("showdown",{end_t = end_t,total_t = total_t})
	end
	
	
end

-- for some reason this is called directly from the temporarypropertymanager and not through the playermanager wrapper
function BuffManager:on_enemy_killed_bloodthirst(pm,equipped_unit,variant,killed_unit)	
	--local data = pm:upgrade_value("player", "melee_kill_increase_reload_speed", 0)
	local temp_prop = pm._temporary_properties._properties.bloodthirst_reload_speed
	if temp_prop then
		self:on_activate_temporary_property(pm,"bloodthirst_reload_speed",temp_prop[2],temp_prop[1])
	end
end

function BuffManager:on_reset_melee_dmg_multiplier(pm)
	self:RemoveBuff("bloodthirst_basic")
end

function BuffManager:on_set_melee_dmg_multiplier(pm,value)
	self:AddBuff("bloodthirst_basic",{value=pm._melee_dmg_mul or value})
end

-- desperado
-- since the timer is not extended [without mods], i don't need to modify the coroutine to get the time
function BuffManager:on_expert_handling_event(pm,unit,attack_data)
	local attacker_unit = attack_data.attacker_unit
	local variant = attack_data.variant

	if attacker_unit == pm:player_unit() and pm:is_current_weapon_of_category("pistol") and variant == "bullet" and not pm._coroutine_mgr:is_running(PlayerAction.ExpertHandling) then
		local data = pm:upgrade_value("pistol", "stacked_accuracy_bonus", nil)

		if data and type(data) ~= "number" then
			-- we only need to supply the time; the value will automatically be updated as the coroutine sets the property after each kill
			self:AddBuff("desperado",{value = pm:get_property("desperado"),end_t = Application:time() + data.max_time,total_t = data.max_time})
		end
	end
end

-- trigger happy
function BuffManager:on_enter_trigger_happy_event(pm,unit,attack_data)
	-- switched around the order of some of these conditionals but it should yield the same results
	local data = pm:upgrade_value("pistol", "stacking_hit_damage_multiplier", 0)
	if data ~= 0 then
		if not pm._coroutine_mgr:is_running("trigger_happy") then
			local attacker_unit = attack_data.attacker_unit
			local variant = attack_data.variant
			if attacker_unit == pm:player_unit() and variant == "bullet" and pm:is_current_weapon_of_category("pistol") then
				self:AddBuff("trigger_happy",{end_t = Application:time() + data.max_time,value = data.damage_bonus,total_t = data.max_time})
			end
		else
			-- guess time extension;
			-- if the other conditions are incorrect then it'll only be incorrect for a frame anyway, and then it'll be removed
			self:SetBuff("trigger_happy",{end_t = Application:time() + data.max_time,total_t = data.max_time})
		end
	end
end

-- may need to modify the coroutine for true accuracy
function BuffManager:on_enter_shock_and_awe_event(pm)
--[[
	if NobleHUD:IsBuffEnabled("shock_and_awe_reload_multiplier") and not self._coroutine_mgr:is_running("automatic_faster_reload") then
		local equipped_unit = self:get_current_state()._equipped_unit
		local data = self:upgrade_value("player", "automatic_faster_reload", nil)
		local is_grenade_launcher = equipped_unit:base():is_category("grenade_launcher")

		if data and equipped_unit and not is_grenade_launcher and (equipped_unit:base():fire_mode() == "auto" or equipped_unit:base():is_category("bow", "flamethrower")) then

			local reload_multiplier = data.max_reload_increase
			local ammo = equipped_unit:base():get_ammo_max_per_clip()
			if self:has_category_upgrade("player", "automatic_mag_increase") and equipped_unit:base():is_category("smg", "assault_rifle", "lmg") then
				ammo = ammo - self:upgrade_value("player", "automatic_mag_increase", 0)
			end
			
			local min_bullets = data.min_bullets
			if min_bullets < ammo then 
				local num_bullets = ammo - min_bullets
				for i = 1, num_bullets, 1 do
					reload_multiplier = math.max(data.min_reload_increase, reload_multiplier * data.penalty)
				end
			end
			
			NobleHUD:AddBuff("shock_and_awe_reload_multiplier",{value = string.format("%.1f",reload_multiplier)})

		end
	end
	
--]]
end

function BuffManager:on_enter_ammo_efficiency(pm)

	if pm._ammo_efficiency then
		if not pm._coroutine_mgr:is_running("ammo_efficiency") then
			local weapon_unit = pm:equipped_weapon_unit()

			if weapon_unit and weapon_unit:base():fire_mode() == "single" and weapon_unit:base():is_category("smg", "assault_rifle", "snp") then
				managers.kinetictrackers:AddBuff("ammo_efficiency",{
					value = 1, -- counter starts at 1; threshold is pm._ammo_efficiency.headshots
					end_t = Application:time() + pm._ammo_efficiency.time
				})
			end
		else
			-- guess increase counter;
			-- note: needs a custom handler (upd poll) to detect when the buff is "removed" ie. when you hit the threshold and the coroutine ends.
			-- todo maybe countdown required headshots intead?
			-- as it stands, the counter goes up TO the threshold, which essentially should be 0/removed, but the buff and its timer keep ticking
			local buff = managers.kinetictrackers:GetBuff("ammo_efficiency")
			if buff then
				managers.kinetictrackers:SetBuff("ammo_efficiency",{
					value = buff:value() + 1
				})
			end
		end
	end
end

function BuffManager:on_enter_aggressive_reload(pm,attack_data)
	-- should be handled already through the temporary upgrade
end

function BuffManager:on_messiah_recharge_event(pm)
	local count = pm._messiah_charges
	if count > 0 then 
		self:AddBuff("messiah",{value = count})
	else
		self:RemoveBuff("messiah")
	end
end

-- should be posthooked to the coroutine
function BuffManager:on_messiah_event(pm)
-- todo flash the existing buff
--	if pm._messiah_charges > 0 and pm._current_state == "bleed_out" and not pm._coroutine_mgr:is_running("get_up_messiah") then
--		self:AddBuff("messiah_ready",{value=true})
--	end
end

function BuffManager:on_use_messiah_charge(pm)
	--self:RemoveBuff("messiah_ready")
	local count = pm._messiah_charges
	if count > 0 then 
		self:AddBuff("messiah",{value = count})
	else
		self:RemoveBuff("messiah")
	end
end

function BuffManager:on_set_damage_absorption(absorption)
	-- only three sources of absorption in the base game:
	-- 1) and 2): tag team and forced friendship use the key-value pairs,
	-- 3): ...while maniac uses the best damage absorption out of the team
	-- it's too difficult to show all individual sources in one buff, so they're all aggregated here instead
	-- (hostage taker will show number of hostages anyway)
	
	if absorption > 0 then
		self:AddBuff("damage_absorption",{value = absorption})
	else
		self:RemoveBuff("damage_absorption")
	end
end

function BuffManager:on_set_dire_need(pm,a,b,c,...)
	local total_t = managers.player:upgrade_value("player", "armor_depleted_stagger_shot", 0)
	self:AddBuff("dire_need",{end_t = Application:time() + total_t,total_t = total_t})
end

function BuffManager:on_reset_dire_need(pm,a,b,c,...)
	self:RemoveBuff("dire_need")
end

function BuffManager:chk_unseen_strike(pm,attack_data)
	if pm:has_inactivate_temporary_upgrade("temporary","unseen_strike") and pm._coroutine_mgr:is_running(PlayerAction.UnseenStrike) then
		local data = pm:upgrade_value("player", "unseen_increased_crit_chance")
		local countdown = data.min_time
		self:AddBuff("unseen_strike",{user_data = { proc_end_t = Application:time() + countdown,proc_total_t = countdown }})
	end
end

-- need to rethink how to measure biker stacks
function BuffManager:on_chk_wild_kill_counter(pm,killed_unit,variant)
	local trigger_cooldown = tweak_data.upgrades.wild_trigger_time or 30
	
	local kill_triggers = pm._wild_kill_triggers
	if kill_triggers then
		local num_triggers = #kill_triggers -- number of consumed stacks [on cooldown]
		if num_triggers == 0 then
			self:RemoveBuff("prospect")
			return
		end
		
		local buff = self:GetBuff("prospect")
		if not buff then
			buff = self:AddBuff("prospect",{value=num_triggers,end_t=Application:time()+trigger_cooldown})
			if not buff then 
				return
			end
		end
		
		local max_end_t = 0
		buff:clear_stacks()
		for i=num_triggers,1,-1 do -- reverse order so that newer cooldowns are at the left of the stack list, which is itself left-aligned
			local end_t = kill_triggers[i]
		--for i,end_t in ipairs(kill_triggers) do -- use if you want newer cooldowns at the end (right most) of the stack list
			buff:add_stack(i,{end_t=end_t,total_t=trigger_cooldown})
			max_end_t = math.max(max_end_t,end_t)
		end
		buff:set_value(num_triggers)
		buff:set_end_t(max_end_t)
	end
end

function BuffManager:on_dodge_shot_gain(pm,gain_value)
	if gain_value then
		local value = pm._dodge_shot_gain_value
		self:AddBuff("twitch",{value=value})
	end
end

function BuffManager:on_dodge_shot_cooldown(pm,cooldown)
	self:AddBuff("twitch",{end_t=Application:time() + cooldown,total_t=cooldown})
end

-- tag team
function BuffManager:on_attempt_tag_team(pm)
	self:AddBuff("tag_team_owner",{})
end
function BuffManager:on_sync_tag_team(pm,tagged,owner)
	if tagged == pm:local_player() then
--		local tagged_id = managers.network:session():peer_by_unit(tagged):id()
		local owner_id = managers.network:session():peer_by_unit(owner):id()
--		local coroutine_key = "tag_team_" .. tagged_id .. owner_id
		
		self:AddBuff("tag_team_helper",{peer_id=owner_id})
	end
end
function BuffManager:on_end_tag_team(pm,tagged,owner)
	-- the original function that this hooks to calls a listener holder event, theoretically i could listen to that instead... but i won't
	-- no benefits to that over this method, so in this case, better to have everything tagteam related in one place imo
	
	if tagged == pm:local_player() then
		local owner_id = managers.network:session():peer_by_unit(owner):id()
		self:RemoveBuff("tag_team_helper",owner_id)
	end
end


-- berserker basic/aced, and yakuza perks
function BuffManager:chk_health_ratio(dmg_ext)
	local pm = managers.player
	local health_ratio = dmg_ext and dmg_ext:health_ratio()
	if not pm or not health_ratio then return end
	
	if pm:has_category_upgrade("player","melee_damage_health_ratio_multiplier") then
		local value = pm:get_damage_health_ratio(health_ratio,"melee")
		self:SetBuff("berserker_basic",{value=value * pm:upgrade_value("player", "melee_damage_health_ratio_multiplier", 0)})
	end
	if pm:has_category_upgrade("player","damage_health_ratio_multiplier") then
		local value = pm:get_damage_health_ratio(health_ratio,"damage")
		self:SetBuff("berserker_aced",{value=value * pm:upgrade_value("player", "damage_health_ratio_multiplier", 0)})
	end
	if pm:has_category_upgrade("player","armor_regen_damage_health_ratio_multiplier") then
		local value = pm:get_damage_health_ratio(health_ratio,"armor_regen")
		self:SetBuff("koi_irezumi",{value=value * pm:upgrade_value("player", "armor_regen_damage_health_ratio_multiplier", 0)})
	end
	if pm:has_category_upgrade("player","movement_speed_damage_health_ratio_multiplier") then
		local value = pm:get_damage_health_ratio(health_ratio,"movement_speed")
		self:SetBuff("hebi_irezumi",{value=value * pm:upgrade_value("player", "movement_speed_damage_health_ratio_multiplier", 0)})
	end
end

function BuffManager:on_add_stored_health(dmg_ext,amount)
	self:chk_stored_health(dmg_ext)
end

function BuffManager:on_clear_stored_health(dmg_ext)
	self:chk_stored_health(dmg_ext)
end

function BuffManager:on_consume_stored_health(dmg_ext,amount)
--	self:chk_stored_health(dmg_ext) 
-- this calls clear_armor_stored_health() anyway
end

function BuffManager:chk_stored_health(dmg_ext)
	local amount = dmg_ext:armor_stored_health()
	if amount and amount > 0 then
		self:AddBuff("point_break",{value=amount,user_data = {max=dmg_ext:max_armor_stored_health()}})
	else
		self:RemoveBuff("point_break")
	end
end

function BuffManager:on_check_bleed_out(dmg_ext, can_activate_berserker, ignore_movement_state, ignore_reduce_revive)
	local t = Application:time()
	if dmg_ext._uppers_elapsed then
		local end_t = dmg_ext._uppers_elapsed + dmg_ext._UPPERS_COOLDOWN
		if t < end_t then
			self:AddBuff("uppers_aced",{end_t = end_t,total_t = dmg_ext._UPPERS_COOLDOWN})
		end
	end
end

function BuffManager:on_copr_killshot(dmg_ext)
	-- annoyingly, the grace invuln duration isn't in upgradestweakdata or anywhere reference-able
	if dmg_ext._next_allowed_dmg_t then
		local next_t = Application:digest_value(dmg_ext._next_allowed_dmg_t, false)
		if next_t and next_t > managers.player:player_timer():time() then
			self:AddBuff("leech_grace",{end_t=next_t,total_t = 1})
		end
	end
end

function BuffManager:on_enter_custody(pm,player,already_dead)
--[[
	if player == pm:local_player() then
		self:ClearBuffs()
	end
--]]
end

function BuffManager:on_revive_event(dmg_ext)
--	self:chk_health_ratio(dmg_ext)
end

function BuffManager:on_enter_bleedout(dmg_ext)
	--self:chk_health_ratio(dmg_ext)
end

-- does not trigger from environmental damage
function BuffManager:on_player_damaged(dmg_ext,unit,damage_info)
--	self:chk_health_ratio(dmg_ext)
end

-- use this as the true universal "on damage from any source" event
function BuffManager:on_player_set_health(dmg_ext,health)
	-- check berserker
	self:chk_health_ratio(dmg_ext)
	
	if dmg_ext._can_take_dmg_timer and dmg_ext._can_take_dmg_timer > 0 then -- armorer invuln
		self:AddBuff("reinforced_armor",{end_t=Application:time() + dmg_ext._can_take_dmg_timer,total_t=dmg_ext._can_take_dmg_timer})
	end
	
	-- hitman guaranteed regen; todo hook to PlayerDamage:_start_regen_on_the_side() for optimization
	if dmg_ext._regen_on_the_side_timer and dmg_ext._regen_on_the_side_timer > 0 then
		self:AddBuff("tooth_and_claw",{end_t=Application:time() + dmg_ext._regen_on_the_side_timer,total_t=dmg_ext._regen_on_the_side_timer})
	end
end

-- or this i guess, doesn't matter
function BuffManager:on_player_set_armor(dmg_ext,armor)
	-- nothing
end

-- stoic: on incoming damage
function BuffManager:on_delay_damage(dmg_ext, damage, seconds)
	local delayed_damage = dmg_ext._delayed_damage
	local chunks = delayed_damage and delayed_damage.chunks
	if chunks then
		local num_stacks = #chunks
		if num_stacks > 0 then
			-- guess autoshrug timer
			local auto_shrug_delay = managers.player:has_category_upgrade("player", "damage_control_auto_shrug") and managers.player:upgrade_value("player", "damage_control_auto_shrug")
			local user_data = auto_shrug_delay and {auto_shrug_delay = auto_shrug_delay,auto_shrug_t = Application:time() + auto_shrug_delay}
			
			local next_tick_t = delayed_damage.next_tick

			local num_ticks = 0
			local total_damage = 0
			for _,chunk in pairs(chunks) do 
				num_ticks = math.max(num_ticks,math.floor(chunk.remaining / chunk.tick))
				total_damage = total_damage + chunk.remaining
			end
			local end_t = next_tick_t + (num_ticks-1) -- assume each tick takes 1 second; would love to attach this to an upgrade value but it's just. written as the magic number 1.

			-- either show total damage, remaining ticks, or number of damage chunks
			-- not sure what most people would prefer, but i'm going with total damage since auto shrug kind of obviates the utility of number of ticks, and number of damage chunks isn't actionable info
			-- IMPORTANT NOTE: If you want to change which is displayed, make sure you update the upd_poll_value function in the module.lua script
			-- or it'll just be overridden in the next frame anyway
			
			-- end_t does not assume that you have autoshrug, but the cooldown progress display will convey that info anyway
			self:AddBuff("delayed_damage",{end_t=end_t,value=total_damage,user_data=user_data})
			return
		end
	end
	self:RemoveBuff("delayed_damage")
end

function BuffManager:on_clear_delayed_damage(dmg_ext)
	self:RemoveBuff("delayed_damage")
end


function BuffManager:on_player_spawn(base,unit)
	local whisper_mode = managers.groupai and managers.groupai:state():whisper_mode()
	local equipped_grenade = managers.blackmarket:equipped_grenade()
	local grenade_tweak = tweak_data.blackmarket.projectiles[equipped_grenade]
	
	for buff_id,buff_data in pairs(self._tweakdata) do 
		if buff_data.is_persistent and not buff_data.disabled then
--			self:Print("Checking persistent buff",buff_id)
			local missing_req 
			local value = 0
			local autoadd_data = buff_data.autoadd_req 
			if autoadd_data then
				local upgrade_data = autoadd_data.upgrade
				if upgrade_data then
					missing_req = not managers.player:has_category_upgrade(upgrade_data.category,upgrade_data.upgrade) -- TODO "missing_req or..."
--					self:Print("Missing upgrade?",missing_req)
					if upgrade_data.should_set_value then
						value = managers.player:upgrade_value(upgrade_data.category,upgrade_data.upgrade,value)
					end
				end
				if autoadd_data.whisper_mode ~= nil then
					missing_req = autoadd_data.whisper_mode ~= whisper_mode
--					self:Print("Missing groupaistate",missing_req)
				end
				if autoadd_data.grenade then
					if autoadd_data.grenade.attributes then
						for k,v in pairs(autoadd_data.grenade.attributes) do 
							local _v = grenade_tweak[k]
							if type(v) == "boolean" then
								if (not not _v) ~= (not not v) then
									missing_req = true
--									self:Print("Missing grenade attribute1",missing_req,k,_v,v)
									break
								end
							else
								if _v ~= v then
									missing_req = true
--									self:Print("Missing grenade attribute2",missing_req,k,_v,v)
									break
								end
							end
						end
					end
					if autoadd_data.grenade.equipped then
						local has_any
						-- equipped grenade whitelist
						for _,v in pairs(autoadd_data.grenade.equipped) do 
							if v == equipped_grenade then
								has_any = true
								break
							end
						end
						
						if not has_any then
							missing_req = true
--							self:Print("Missing grenade whitelist",missing_req)
						end
					end
				end
			else
				missing_req = false
			end
			if not missing_req then
				self:AddBuff(buff_id,{value=value})
			end
		end
	end
	
end
function BuffManager:on_player_despawn(base,unit)
	self:ClearBuffs()
end

function BuffManager:on_whisper_mode_changed(groupaistate,enabled)
	if enabled and managers.player:has_category_upgrade("player","standstill_omniscience") then
		self:AddBuff("sixth_sense",{})
	else
		self:RemoveBuff("sixth_sense")
	end
end


return BuffManager