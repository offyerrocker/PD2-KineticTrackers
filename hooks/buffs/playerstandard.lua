Hooks:PostHook(PlayerStandard,"_start_action_intimidate","kt_playerstandard_onshout",function(self,t,secondary)
	local rally_skill_data = self._ext_movement:rally_skill_data()
	if rally_skill_data then
		-- note: this is based on managers.player:player_timer():time();
		-- may need to guess using the default cooldown t if this is inaccurate to the updater timer used by kt buffmanager
		
		if rally_skill_data.morale_boost_delay_t > managers.player:player_timer():time() then
			managers.kinetictrackers:AddBuff(
				"inspire_basic_cooldown",
				{
					end_t = rally_skill_data.morale_boost_delay_t,
					total_t = rally_skill_data.morale_boost_cooldown_t or 3.5
				}
			)
		end
	end
end)

Hooks:PostHook(PlayerStandard,"_do_melee_damage","kt_playerstandard_onmelee",function(self,t, bayonet_melee, melee_hit_ray, melee_entry, hand_id)
	if managers.player:has_category_upgrade("melee", "stacking_hit_damage_multiplier") then
		local stack = self._state_data.stacking_dmg_mul and self._state_data.stacking_dmg_mul.melee
		if stack then
			local end_t = stack[1]
			local mul = stack[2]
			if mul and end_t and t < end_t then
				local value = 1 + managers.player:upgrade_value("melee", "stacking_hit_damage_multiplier", 0) * mul
				managers.kinetictrackers:AddBuff("overdog_melee",{value = value,end_t = end_t,total_t = end_t - t})
				return
			end
		end
		managers.kinetictrackers:RemoveBuff("overdog_melee")
	end
end)