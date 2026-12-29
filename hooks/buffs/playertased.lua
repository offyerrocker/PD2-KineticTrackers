Hooks:PreHook(PlayerTased,"enter","kt_playertased_onenter",function(self,state_data,enter_data)
	-- state_data.electrocution_duration_multiplier is cleaned up after execution, so we gotta prehook this
	
	local t = Application:time()
	local buff_id,duration
	if state_data.non_lethal_electrocution then 
		buff_id = "tased_nonlethal"
		duration = tweak_data.player.damage.TASED_TIME * self._non_lethal_tase_time_mul * (state_data.electrocution_duration_multiplier or 1)
	else
		buff_id = "tased_lethal"
		duration = managers.modifiers:modify_value("PlayerTased:TasedTime", tweak_data.player.damage.TASED_TIME)
	end
	managers.kinetictrackers:AddBuff(buff_id,{end_t=t+duration,total_t=duration})
	
	if self._escape_tase_t then
	--	local taser_unit = self._taser_unit
		managers.kinetictrackers:AddBuff("shockproof_aced",{end_t=t+self._escape_tase_t,total_t=self._escape_tase_t})
	end
end)


Hooks:PreHook(PlayerTased,"exit","noblehud_buff_tased_remove",function(self,enter_data)
	--if self._state_data.non_lethal_electrocution then end
	managers.kinetictrackers:RemoveBuff("shockproof_aced")
	managers.kinetictrackers:RemoveBuff("tased_lethal")
	managers.kinetictrackers:RemoveBuff("tased_nonlethal")
end)
