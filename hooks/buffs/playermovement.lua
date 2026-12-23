Hooks:PostHook(PlayerMovement,"on_morale_boost","kt_on_buff_morale_boost",function(self,benefactor_unit) --inspire basic buff (receive)
	managers.kinetictrackers:AddBuff("inspire_basic",{end_t = Application:time() + tweak_data.upgrades.morale_boost_time,value = self._morale_boost and self._morale_boost.move_speed_bonus})
	--reload_speed_bonus or move_speed_bonus
end)