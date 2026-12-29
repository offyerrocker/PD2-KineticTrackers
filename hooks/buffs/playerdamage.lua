Hooks:PostHook(PlayerDamage,"init","kt_playerdamage_init",function(self,unit)
	self:add_listener("kt_onplayerdamage", {"hurt"}, function(unit,damage_info)
		managers.kinetictrackers:on_player_damaged(self,unit,damage_info)
	end)
	
	self:add_listener("kt_onplayerbleedout", {"on_enter_bleedout"}, function()
		managers.kinetictrackers:on_enter_bleedout(self)
	end)
	
	self:add_listener("kt_onplayerrevived", {"on_revive"}, function()
		managers.kinetictrackers:on_revive_event(self)
	end)
end)

Hooks:PostHook(PlayerDamage,"pre_destroy","kt_playerdamage_pre_destroy",function(self)
	self:remove_listener("kt_onplayerdamage")
	self:remove_listener("kt_onplayerbleedout")
	self:remove_listener("kt_onplayerrevived")
end)

Hooks:PostHook(PlayerDamage,"set_health","kt_playerdamage_set_health",function(self,health)
	managers.kinetictrackers:on_player_set_health(self,health)
end)


Hooks:PostHook(PlayerDamage,"set_armor","kt_playerdamage_set_armor",function(self,armor,...)
	managers.kinetictrackers:on_player_set_armor(self, armor,...)
end)

Hooks:PostHook(PlayerDamage,"add_armor_stored_health","kt_playerdamage_add_stored_health",function(self,amount)
	managers.kinetictrackers:on_add_stored_health(self,amount)
end)
Hooks:PostHook(PlayerDamage,"clear_armor_stored_health","kt_playerdamage_clear_stored_health",function(self)
	managers.kinetictrackers:on_clear_stored_health(self)
end)
Hooks:PostHook(PlayerDamage,"consume_armor_stored_health","kt_playerdamage_consume_stored_health",function(self,amount)
	managers.kinetictrackers:on_consume_stored_health(self,amount)
end)

Hooks:PostHook(PlayerDamage,"_check_bleed_out","kt_playerdamage_check_bleed_out",function(self, can_activate_berserker, ignore_movement_state, ignore_reduce_revive,...)
	managers.kinetictrackers:on_check_bleed_out(self,can_activate_berserker, ignore_movement_state, ignore_reduce_revive, ...)
end)

Hooks:PostHook(PlayerDamage,"delay_damage","kt_playerdamage_delay_damage",function(self, damage, seconds,...)
	managers.kinetictrackers:on_delay_damage(self, damage, seconds,...)
end)

Hooks:PostHook(PlayerDamage,"clear_delayed_damage","kt_playerdamage_clear_delayed_damage",function(self,...)
	managers.kinetictrackers:on_clear_delayed_damage(self,...)
end)

Hooks:PostHook(PlayerDamage,"on_copr_killshot","kt_playerdamage_copr_killshot",function(self)
	managers.kinetictrackers:on_copr_killshot(self)
end)




do return end


Hooks:PostHook(PlayerDamage,"_upd_health_regen","noblehud_buff_hp_regen",function(self,t,dt)
	if self._health_regen_update_timer then
		if math.floor(managers.player:health_regen() * 100) > 0 then 
			NobleHUD:AddBuff("hp_regen",{value=health_value,duration=self._health_regen_update_timer})
		else
			NobleHUD:RemoveBuff("hp_regen")
		end
	else
		NobleHUD:RemoveBuff("hp_regen")
	end
	

	local hot_stacks = self._damage_to_hot_stack
	local next_doh = hot_stacks and hot_stacks[1]
	if next_doh then 
		local ticks_count = 0
		for k,doh in pairs(hot_stacks) do 

			if doh.ticks_left then 
				ticks_count = ticks_count + doh.ticks_left
			end
		end
		NobleHUD:AddBuff("grinder",{value=ticks_count})
	else
		NobleHUD:RemoveBuff("grinder")
	end
end)

Hooks:PreHook(PlayerDamage,"_update_regenerate_timer","noblehud_buff_dire_need_remove",function(self,no_sound)
	NobleHUD:RemoveBuff("dire_need")
end)

Hooks:PreHook(PlayerDamage,"set_armor","noblehud_buff_dire_need",function(self,armor)
	armor = math.clamp(armor, 0, self:_max_armor())

	if self._armor then
		if self:get_real_armor() ~= 0 and armor == 0 and self._dire_need then
			local duration = managers.player:upgrade_value("player", "armor_depleted_stagger_shot", 0)
			if duration > 0 then 
				NobleHUD:AddBuff("dire_need",{duration=duration})
			end
		end
	end
end)

