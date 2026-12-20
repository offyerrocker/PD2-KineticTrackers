local orig = PlayerAction.ExpertHandling.Function
function PlayerAction.ExpertHandling.Function(player_manager, accuracy_bonus, max_stacks, max_time,...)
	local data = player_manager:upgrade_value("pistol", "stacked_accuracy_bonus", nil)
--	Print("Trigger desperado",accuracy_bonus, max_stacks, max_time)
	managers.kinetictrackers:AddBuff("desperado",{value=accuracy_bonus,end_t = max_time,total_t = data.max_time})
	return orig(player_manager, accuracy_bonus, max_stacks, max_time,...)
end