Hooks:PostHook(PlayerManager,"check_skills","kt_pm_checkskills",function(self,...)
	--Hooks:Call("PlayerManager_OnCheckSkills",self,...)
	
	--[[
	
	-- only copycat uses these but for some reason the property for these is added unconditionally
	-- so they always show up on the kt hud even if you don't have the buff
	if self._has_primary_reload_swap_secondary or self:has_category_upgrade("weapon", "primary_reload_swap_secondary") then
	else
		self:remove_property("primary_reload_secondary_kills")
	end
	if self._has_secondary_reload_swap_primary or self:has_category_upgrade("weapon", "secondary_reload_swap_primary") then
	else
		self:remove_property("secondary_reload_primary_kills")
	end
	--]]
	--[[ -- this is great except it doesn't trigger on environmental damage (fire or gas), and players sure do be molotov'ing themselves to proc berserker
	if
	   self:has_category_upgrade("player","melee_damage_health_ratio_multiplier")
	or self:has_category_upgrade("player","damage_health_ratio_multiplier")
	or self:has_category_upgrade("player","movement_speed_damage_health_ratio_multiplier")
	or self:has_category_upgrade("player","armor_regen_damage_health_ratio_multiplier")
	then
		self:register_message(Message.OnPlayerDamage, "kt_chk_berserker", function(attack_data) managers.kinetictrackers:on_player_damaged(self,attack_data) end)
	else
		self:unregister_message(Message.OnPlayerDamage, "kt_chk_berserker")
	end
	--]]
	
	-- Sicario Twitch
	-- i hate this but it's a local variable in an anonymous function
	-- so "guessing" by duplicating its functionality is the only way to go
	if self:has_category_upgrade("player", "dodge_shot_gain") then
		local last_gain_time = 0
		local cooldown = self:upgrade_value("player", "dodge_shot_gain")[2]

		local function on_player_damage(attack_data)
			local t = TimerManager:game():time()
			
			if attack_data.variant == "bullet" and t > last_gain_time + cooldown then
				last_gain_time = t
				managers.kinetictrackers:on_dodge_shot_cooldown(self,cooldown)
			end
		end

		self:register_message(Message.OnPlayerDamage, "kt_dodge_shot_gain_damage", on_player_damage)
	else
		self:unregister_message(Message.OnPlayerDamage, "kt_dodge_shot_gain_damage")
	end
	
	-- Unseen Strike pre-proc timer
	if self:has_category_upgrade("temporary", "unseen_strike") then
		self:register_message(Message.OnPlayerDamage, "kt_chk_unseen_strike", function(attack_data)
			managers.kinetictrackers:chk_unseen_strike(self,attack_data)
		end)
	else
		self:unregister_message(Message.OnPlayerDamage, "kt_chk_unseen_strike")
	end
	
	-- Dire Need
	if self:has_category_upgrade("player","armor_depleted_stagger_shot") then
		self:register_message(Message.SetWeaponStagger, "kt_set_dire_need", callback(managers.kinetictrackers,managers.kinetictrackers,"on_set_dire_need",self))
		self:register_message(Message.ResetStagger, "kt_reset_dire_need", callback(managers.kinetictrackers,managers.kinetictrackers,"on_reset_dire_need",self))
	else
		self:unregister_message(Message.SetWeaponStagger, "kt_set_dire_need")
		self:unregister_message(Message.ResetStagger, "kt_reset_dire_need")
	end
	
end)

-- property type
Hooks:PostHook(PlayerManager,"set_property","kt_pm_on_set_property",function(self,name,value)
	managers.kinetictrackers:on_set_property(self,name,value)
end)

Hooks:PostHook(PlayerManager,"add_to_property","kt_pm_on_add_property",function(self,name,value)
	managers.kinetictrackers:on_add_to_property(self,name,value)
end)

Hooks:PostHook(PlayerManager,"mul_to_property","kt_pm_on_mul_property",function(self,name,value)
	managers.kinetictrackers:on_mul_to_property(self,name,value)
end)

Hooks:PostHook(PlayerManager,"remove_property","kt_pm_on_rem_property",function(self,name)
	managers.kinetictrackers:on_remove_property(self,name)
end)


-- temporary_property type
Hooks:PostHook(PlayerManager,"activate_temporary_property","kt_pm_on_activate_temp_property",function(self,name,time,value)
	managers.kinetictrackers:on_activate_temporary_property(self,name,time,value)
end)

Hooks:PostHook(PlayerManager,"add_to_temporary_property","kt_pm_on_add_temp_property",function(self,name,time,value)
	managers.kinetictrackers:on_add_to_temporary_property(self,name,time,value)
end)

Hooks:PostHook(PlayerManager,"remove_temporary_property","kt_pm_on_add_temp_property",function(self,name)
	managers.kinetictrackers:on_remove_temporary_property(self,name)
end)

Hooks:PostHook(PlayerManager,"activate_temporary_upgrade","kt_pm_on_activate_temp_upgrade",function(self,category,upgrade)
	managers.kinetictrackers:on_activate_temporary_upgrade(self,category,upgrade)
end)

Hooks:PostHook(PlayerManager,"extend_temporary_upgrade","kt_pm_on_extend_temp_upgrade",function(self,category,upgrade,time)
	managers.kinetictrackers:on_extend_temporary_upgrade(self,category,upgrade,time)
end)

Hooks:PostHook(PlayerManager,"deactivate_temporary_upgrade","kt_pm_on_deactivate_temp_upgrade",function(self,category,upgrade)
	managers.kinetictrackers:on_deactivate_temporary_upgrade(self,category,upgrade)
end)

Hooks:PostHook(PlayerManager,"activate_temporary_upgrade_by_level","kt_pm_on_activate_temp_upgrade_level",function(self,category,upgrade,level)
	managers.kinetictrackers:on_activate_temporary_upgrade_by_level(self,category,upgrade,level)
end)


-- cooldown_upgrade type
Hooks:PostHook(PlayerManager,"aquire_cooldown_upgrade","kt_pm_on_acquire_cooldown_upgrade",function(self,upgrade)
	managers.kinetictrackers:on_aquire_cooldown_upgrade(self,upgrade)
end)

Hooks:PostHook(PlayerManager,"unaquire_cooldown_upgrade","kt_pm_on_unacquire_cooldown_upgrade",function(self,upgrade)
	managers.kinetictrackers:on_unaquire_cooldown_upgrade(self,upgrade)
end)

Hooks:PostHook(PlayerManager,"disable_cooldown_upgrade","kt_pm_on_disable_cooldown_upgrade",function(self,category,upgrade)
	-- start cooldown buff; triggered from activating inspire aced
	managers.kinetictrackers:on_disable_cooldown_upgrade(self,category,upgrade)
end)



Hooks:PostHook(PlayerManager,"on_headshot_dealt","kt_pm_on_headshot",function(self)
	managers.kinetictrackers:on_headshot_dealt(self)
end)

Hooks:PostHook(PlayerManager,"on_killshot","kt_pm_on_killshot",function(self,killed_unit,variant,headshot,weapon_id)
	managers.kinetictrackers:on_killshot(self)
end)

Hooks:PostHook(PlayerManager,"_on_enemy_killed_bloodthirst","kt_pm_on_bloodthirst",function(self,equipped_unit,variant,killed_unit)
	managers.kinetictrackers:on_enemy_killed_bloodthirst(self,equipped_unit,variant,killed_unit)
end)

Hooks:PostHook(PlayerManager,"reset_melee_dmg_multiplier","kt_pm_on_reset_melee_dmg_mul",function(self)
	managers.kinetictrackers:on_reset_melee_dmg_multiplier(self)
end)

Hooks:PostHook(PlayerManager,"set_melee_dmg_multiplier","kt_pm_on_set_melee_dmg_mul",function(self,value)
	managers.kinetictrackers:on_set_melee_dmg_multiplier(self,value)
end)

Hooks:PreHook(PlayerManager,"_on_expert_handling_event","kt_pm_on_expert_handling",function(self,unit,attack_data)
	managers.kinetictrackers:on_expert_handling_event(self,unit,attack_data)
end)

Hooks:PreHook(PlayerManager,"_on_enter_trigger_happy_event","kt_pm_on_trigger_happy",function(self,unit,attack_data)
	managers.kinetictrackers:on_enter_trigger_happy_event(self,unit,attack_data)
end)

Hooks:PreHook(PlayerManager,"_on_enter_shock_and_awe_event","kt_pm_on_shockandawe",function(self)
	managers.kinetictrackers:on_enter_shock_and_awe_event(self)
end)

Hooks:PreHook(PlayerManager,"_on_enter_ammo_efficiency_event","kt_pm_on_ammoefficiency",function(self)
	managers.kinetictrackers:on_enter_ammo_efficiency(self)
end)

Hooks:PostHook(PlayerManager,"_on_activate_aggressive_reload_event","kt_pm_on_aggressivereload",function(self,attack_data)
	managers.kinetictrackers:on_enter_aggressive_reload(self,attack_data)
end)

Hooks:PostHook(PlayerManager,"_on_messiah_recharge_event","kt_pm_on_messiah_recharge",function(self)
	managers.kinetictrackers:on_messiah_recharge_event(self)
end)

Hooks:PreHook(PlayerManager,"_on_messiah_event","kt_pm_on_messiah_event",function(self)
	managers.kinetictrackers:on_messiah_event(self)
end)

Hooks:PostHook(PlayerManager,"use_messiah_charge","kt_pm_on_messiah_use",function(self)
	managers.kinetictrackers:on_use_messiah_charge(self)
end)

-- total absorption, including (but not limited to) maniac 
Hooks:PostHook(PlayerManager,"set_damage_absorption","kt_pm_on_set_damage_absorption",function(self,key,value)
	local absorption = self:damage_absorption()
	managers.kinetictrackers:on_set_damage_absorption(absorption)
end)

Hooks:PostHook(PlayerManager,"set_synced_cocaine_stacks","kt_pm_on_set_synced_cocaine_stacks",function(self,peer_id, amount, in_use, upgrade_level, power_level)
	-- set own cocaine
	-- set best cocaine
end)

Hooks:PreHook(PlayerManager,"on_enter_custody","kt_pm_on_enter_custody",function(self,_player,already_dead)
	managers.kinetictrackers:on_enter_custody(self,_player,already_dead)
end)

Hooks:PostHook(PlayerManager,"chk_wild_kill_counter","kt_pm_chk_biker",function(self,killed_unit,variant)
	managers.kinetictrackers:on_chk_wild_kill_counter(self,killed_unit,variant)
end)

Hooks:PostHook(PlayerManager,"_dodge_shot_gain","kt_pm_on_dodge_shot_gain",function(self,gain_value)
	managers.kinetictrackers:on_dodge_shot_gain(self,gain_value)
end)

Hooks:PostHook(PlayerManager,"_attempt_tag_team","kt_pm_on_attempt_tag_team",function(self)
	if Hooks:GetReturn() then -- if successfully starteed tag team
		managers.kinetictrackers:on_attempt_tag_team(self)
	end
end)

Hooks:PostHook(PlayerManager,"sync_tag_team","kt_pm_on_sync_tag_team",function(self,tagged,owner,end_time)
	managers.kinetictrackers:on_sync_tag_team(self,tagged,owner)
end)

Hooks:PostHook(PlayerManager,"end_tag_team","kt_pm_on_end_tag_team",function(self,tagged,owner)
	managers.kinetictrackers:on_end_tag_team(self,tagged,owner)
end)
















do return end

Hooks:PostHook(PlayerManager,"update","kt_pm_update",function(self,t,dt)
	KineticTrackerCore:UpdatePlayerManager(t,dt)
end)

Hooks:PostHook(PlayerManager,"set_property","noblehud_set_property",function(self,name,value)
	local buff_id = KineticTrackerCore:GetBuffIdFromProperty(name)
	if buff_id then 
		KineticTrackerCore:AddBuff(buff_id,{value=value})
	else
		KineticTrackerCore:Log("PlayerManager:set_property(" .. tostring(name) .. "," .. tostring(value) .. ")",{color=Color.yellow})
	end
end)

Hooks:PostHook(PlayerManager,"mul_to_property","noblehud_set_property",function(self,name,value)
	local buff_id = KineticTrackerCore:GetBuffIdFromProperty(name)
	if buff_id then 
		local current_value = self:get_property(name)
		KineticTrackerCore:AddBuff(buff_id,{value=current_value})
	else
		KineticTrackerCore:Log("PlayerManager:mul_to_property(" .. tostring(name) .. "," .. tostring(value) .. ")",{color=Color.yellow})
	end
end)

Hooks:PostHook(PlayerManager,"add_to_property","noblehud_set_property",function(self,name,value)
	local buff_id = KineticTrackerCore:GetBuffIdFromProperty(name)
	if buff_id then 
		local current_value = self:get_property(name)
		KineticTrackerCore:AddBuff(buff_id,{value=current_value})
	else
		KineticTrackerCore:Log("PlayerManager:add_to_property(" .. tostring(name) .. "," .. tostring(value) .. ")",{color=Color.yellow})
	end
end)

Hooks:PostHook(PlayerManager,"remove_property","noblehud_remove_property",function(self,name)
	local buff_id = KineticTrackerCore:GetBuffIdFromProperty(name)
	if buff_id then 
		KineticTrackerCore:RemoveBuff(buff_id)
	else
		KineticTrackerCore:Log("PlayerManager:remove_property(" .. tostring(name) .. ")",{color=Color.yellow})
	end
end)

Hooks:PostHook(PlayerManager,"activate_temporary_upgrade","noblehud_activate_temporary_upgrade",function(self,category, upgrade)
	local buff_id = KineticTrackerCore:GetBuffIdFromTemporaryUpgrade(category,upgrade)
	local end_t = self:get_activate_temporary_expire_time(category,upgrade)
	local value = self:temporary_upgrade_value(category,upgrade)
	if buff_id then 
		KineticTrackerCore:AddBuff(buff_id,{end_t = end_t,value = value}) --i'd have to re-calculate stuff or overwrite the function to use duration instead of end_t. i'd rather risk having desynced end times
	else
		KineticTrackerCore:Log("PlayerManager:activate_temporary_upgrade(" .. KineticTrackerCore.concat_tbl_with_keys({category=category,upgrade=upgrade,end_t=end_t,value=value},",","=") .. ")",{color=Color.yellow})
	end
end)

Hooks:PostHook(PlayerManager,"activate_temporary_property","noblehud_activate_temporary_property",function(self,name, time, value)
	local buff_id = KineticTrackerCore:GetBuffIdFromTemporaryProperty(name)
	if buff_id then 
		KineticTrackerCore:AddBuff(buff_id,{duration=time,value=value})
	else
		KineticTrackerCore:Log("PlayerManager:activate_temporary_property(" .. KineticTrackerCore.concat_tbl_with_keys({name=name,time=time,value=value},",","=") .. ")",{color=Color.yellow})
	end
end)

Hooks:PostHook(PlayerManager,"activate_temporary_upgrade_by_level","noblehud_activate_temporary_upgrade_by_level",function(self,category, upgrade, level)
	local buff_id = KineticTrackerCore:GetBuffIdFromTemporaryUpgrade(category,upgrade)
	local end_t = self:get_activate_temporary_expire_time(category,upgrade)
	local value = self:temporary_upgrade_value(category,upgrade,0)
	if buff_id then 
		KineticTrackerCore:AddBuff(buff_id,{end_t = end_t,value = value})
	else
		KineticTrackerCore:Log("PlayerManager:activate_temporary_upgrade_by_level(" .. KineticTrackerCore.concat_tbl_with_keys({category=category,upgrade=upgrade,level=level,end_t=end_t,value=value},",","=") .. ")",{color=Color.yellow})
	end
end)

Hooks:PostHook(PlayerManager,"add_to_temporary_property","noblehud_add_temporary_property",function(self,name, time, value)
	local buff_id = KineticTrackerCore:GetBuffIdFromTemporaryProperty(name)
	if buff_id then 
		local current_value,current_time = KineticTrackerCore.get_temporary_property(self._temporary_properties,name,time)
		KineticTrackerCore:AddBuff(buff_id,{duration = current_time,value=current_value})
	else
		KineticTrackerCore:Log("PlayerManager:add_to_temporary_property(" .. KineticTrackerCore.concat_tbl_with_keys({name=name,time=time,value=value},",","=") .. ")",{color=Color.yellow})
	end
end)

Hooks:PostHook(PlayerManager,"aquire_cooldown_upgrade","noblehud_aquire_cooldown_upgrade",function(self,upgrade)
--upgrade is a table. whoops.
	local name = upgrade.upgrade
	local upgrade_value = self:upgrade_value(upgrade.category,name)
	
	KineticTrackerCore:Log("PlayerManager:aquire_cooldown_upgrade() upgrade = " .. tostring(name) .. ", category = " .. tostring(upgrade.category) .. ", value = " .. tostring(upgrade_value))
end)

Hooks:PostHook(PlayerManager,"disable_cooldown_upgrade","noblehud_disable_cooldown_upgrade",function(self,category,upgrade)
	local upgrade_value = self:upgrade_value(category, upgrade)
	if upgrade_value == 0 then
		return
	end

	
	local value = upgrade_value[1]
	local duration = upgrade_value[2]
	
	local buff_id = KineticTrackerCore:GetBuffIdFromCooldownUpgrade(category,upgrade)
	if buff_id then 
		KineticTrackerCore:AddBuff(buff_id,{value = value,end_t = Application:time() + duration})
	else
		KineticTrackerCore:Log("PlayerManager:disable_cooldown_upgrade(" .. KineticTrackerCore.concat_tbl_with_keys({category=category,upgrade=upgrade},",","=") .. "), value=" .. tostring(value) .. ", duration = " .. tostring(duration))
		if type(upgrade_value) == "table" then 
	--		logall(upgrade_value)
		end
	end
end)



-------------------
--case-specific buffs
-------------------



--bloodthirst aced
Hooks:PostHook(PlayerManager,"_on_enemy_killed_bloodthirst","kitr_proc_bloodthirst_aced",function(self,equipped_unit, variant, killed_unit)
	local name = "bloodthirst_reload_speed"
	
	local buff_id = KineticTrackerCore:GetBuffIdFromTemporaryProperty(name)
	if buff_id then
		local current_value,time = KineticTrackerCore.get_temporary_property_time(self._temporary_properties,name)
		KineticTrackerCore:AddBuff(buff_id,{end_t=time,value=current_value})
		
--		KineticTrackerCore:Log("PlayerManager:_on_enemy_killed_bloodthirst(" .. KineticTrackerCore.concat_tbl_with_keys({name=name,time=time,value=current_value},",","=") .. ")",{color=Color.yellow})
	end
end)


--trigger happy
Hooks:PostHook(PlayerManager,"_on_enter_trigger_happy_event","noblehud_buff_trigger_happy",function(self,unit, attack_data)
	--todo check for the thing actually proccing
	--this event is called on any CopShot message
	
	local upgrade_data = self:upgrade_value("pistol", "stacking_hit_damage_multiplier", 0)
	if upgrade_data ~= 0 then 
		local max_time = upgrade_data.max_time
		local value = self:get_property("trigger_happy")
		
		local buff_id = KineticTrackerCore:GetBuffIdFromProperty("trigger_happy")
		KineticTrackerCore:AddBuff(buff_id,{value=value,duration = max_time})
	end
end)

--desperado basic
Hooks:PostHook(PlayerManager,"_on_expert_handling_event","noblehud_buff_desperado",function(self,unit, attack_data)
	--todo check for the thing actually proccing
	--this event is called on any CopShot message
	
	local upgrade_data = self:upgrade_value("pistol", "stacked_accuracy_bonus", 0)
	if upgrade_data ~= 0 then 
		local max_time = upgrade_data.max_time
		local value = self:get_property("desperado")
		local buff_id = KineticTrackerCore:GetBuffIdFromProperty("desperado")
		KineticTrackerCore:AddBuff(buff_id,{value=value,duration = max_time})
		--specifically do not override timer as end_t since desperado's timer doesn't refresh on hit
	end
end)

do return end



--[[
Hooks:PreHook(PlayerManager,"_change_player_state","noblehud_on_game_state_changed",function(self)
	if not (NobleHUD and game_state_machine) then
		return 
	end
	local previous_state = game_state_machine:last_queued_state_name()
	local state = self._player_states[self._current_state]
	NobleHUD:OnGameStateChanged(previous_state,state)
end)
--]]


--[[
Hooks:PostHook(PlayerManager,"sync_tag_team","noblehud_buff_tag_team",function(self,tagged,owner,end_time)
	
end)
--]]

Hooks:PreHook(PlayerManager,"on_headshot_dealt","noblehud_buff_bullseye",function(self)
	if not self:player_unit() then return end

	if self._on_headshot_dealt_t and Application:time() < self._on_headshot_dealt_t then
		return
	end

	if self:upgrade_value("player", "headshot_regen_armor_bonus", 0) > 0 then 
		if self._on_headshot_dealt_t then 
			NobleHUD:AddBuff("bullseye",{end_t = self._on_headshot_dealt_t})
		else --just in case
			NobleHUD:AddBuff("bullseye",{duration = (tweak_data.upgrades.on_headshot_dealt_cooldown or 0)})
		end
	end
end)

Hooks:PostHook(PlayerManager,"reset_melee_dmg_multiplier","noblehud_buff_bloodthirst_melee_remove",function(self)
	NobleHUD:RemoveBuff("bloodthirst_melee")
end)

Hooks:PostHook(PlayerManager,"set_melee_dmg_multiplier","noblehud_buff_bloodthirst_melee",function(self,value)
	NobleHUD:AddBuff("bloodthirst_melee",{value=value})
end)

Hooks:PreHook(PlayerManager,"_on_expert_handling_event","noblehud_buff_desperado",function(self,unit, attack_data)
	local attacker_unit = attack_data.attacker_unit
	local variant = attack_data.variant

	if attacker_unit == self:player_unit() and self:is_current_weapon_of_category("pistol") and variant == "bullet" and not self._coroutine_mgr:is_running(PlayerAction.ExpertHandling) then
		local data = self:upgrade_value("pistol", "stacked_accuracy_bonus", nil)

		if data and type(data) ~= "number" then
			NobleHUD:AddBuff("desperado",{end_t = Application:time() + data.max_time,value = data.max_stacks})
		end
	end
end)

Hooks:PreHook(PlayerManager,"_on_enter_trigger_happy_event","noblehud_buff_trigger_happy",function(self,unit, attack_data)
	local attacker_unit = attack_data.attacker_unit
	local variant = attack_data.variant

	if attacker_unit == self:player_unit() and variant == "bullet" and not self._coroutine_mgr:is_running("trigger_happy") and self:is_current_weapon_of_category("pistol") then
		local data = self:upgrade_value("pistol", "stacking_hit_damage_multiplier", 0)

		if data ~= 0 then
			NobleHUD:AddBuff("trigger_happy",{end_t = Application:time() + data.max_time,value = data.damage_bonus})
--			NobleHUD:log("_on_enter_trigger_happy_event(" .. NobleHUD.table_concat({damage_bonus = data.damage_bonus,max_stacks = data.max_stacks,end_t = ,time = Application:time()},",","="))
--			self._coroutine_mgr:add_coroutine("trigger_happy", PlayerAction.TriggerHappy, self, data.damage_bonus, data.max_stacks, Application:time() + data.max_time)
		end
	end
end)

Hooks:PreHook(PlayerManager,"_on_enter_shock_and_awe_event","noblehud_buff_lock_n_load",function(self)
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
	
end)

Hooks:PostHook(PlayerManager,"_on_messiah_recharge_event","noblehud_buff_messiah",function(self)
	local count = self._messiah_charges
	if count > 0 then 
		NobleHUD:AddBuff("messiah_charge",{value = count})
	else
		NobleHUD:RemoveBuff("messiah_charge")
	end
end)

Hooks:PreHook(PlayerManager,"_on_messiah_event","noblehud_buff_messiah_event",function(self)
	if self._messiah_charges > 0 and self._current_state == "bleed_out" and not self._coroutine_mgr:is_running("get_up_messiah") then
		NobleHUD:AddBuff("messiah_ready")
	end
end)

Hooks:PostHook(PlayerManager,"use_messiah_charge","noblehud_buff_messiah_remove",function(self)
	NobleHUD:RemoveBuff("messiah_ready")
	local count = self._messiah_charges
	if count > 0 then 
		NobleHUD:AddBuff("messiah_charge",{value = count})
	else
		NobleHUD:RemoveBuff("messiah_charge")
	end
end)

Hooks:PostHook(PlayerManager,"chk_wild_kill_counter","noblehud_buff_biker",function(self,killed_unit,variant)
	local player = self:local_player()
	if not player then 
		return
	end
	if not (self:has_category_upgrade("player", "wild_health_amount") or self:has_category_upgrade("player", "wild_armor_amount")) then
		return
	end
	
--	local max_trigger_time
	local wild_kill_triggers = self._wild_kill_triggers or {}
	local triggers_count = #wild_kill_triggers
	local triggers_left = tweak_data.upgrades.wild_max_triggers_per_time - triggers_count
	if triggers_left > 0 then 
		for i,trigger_time in pairs(wild_kill_triggers) do 
			--NobleHUD:log("Triggered wild kill counter: " .. tostring(i) .. ": " .. tostring(trigger_time),{color=Color.green})
--			max_trigger_time = 
		end
		NobleHUD:AddBuff("wild_kill_counter",{value=triggers_left,start_t = Application:time(),end_t=wild_kill_triggers[#wild_kill_triggers]})
	end
end)
