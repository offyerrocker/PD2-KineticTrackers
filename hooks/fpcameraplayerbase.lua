-- just needed a hook that's called both when the player first spawns and respawns [from custody], and not used for other players/units/npcs;
-- could have also picked NetworkPeer:spawn_unit(), PlayerManager:_internal_load(), PlayerMovementState:init(), or any other number of player extensions
Hooks:PostHook(FPCameraPlayerBase,"init","kt_playermovementstate_init",function(self,unit)
	managers.kinetictrackers:on_player_spawn(self,unit)
end)

Hooks:PostHook(FPCameraPlayerBase,"destroy","kt_playermovementstate_pre_destroy",function(self,unit)
	managers.kinetictrackers:on_player_despawn(self)
end)