local data = {
	id = "vanilla",
	default_l10n_path = "l10n/",
	buff_tweakdata = {
		bullseye_cooldown = {
			show_timer = true,
			show_value = false,
			text_id = "menu_prison_wife_beta",
			icon_data = {
				source = "skill",
				skill_id = "prison_wife",
				tree = 2
			},
			menu_source = "skill",
			sources = {
				custom = {"bullseye_cooldown"}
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
		inspire_aced_cooldown = {
			show_timer = true,
			show_value = false,
			text_id = "menu_inspire_beta",
			desc_id = "menu_kitr_buff_inspire_aced_cooldown_desc",
			icon_data = {
				source = "skill",
				skill_id = "inspire",
				tree = 1
			},
			menu_source = "skill",
			sources = {
				cooldown_upgrade = {
					cooldown = "long_dis_revive"
				}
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
		trigger_happy = { --trigger happy (stacking damage bonus per hit for pistols)
			show_timer = true,
			show_value = true,
			menu_source = "skill",
			sources = {
				property = {
					"trigger_happy"
				}
			},
			text_id = "menu_trigger_happy_beta",
			icon_data = {
				source = "skill",
				skill_id = "trigger_happy",
				tree = 5
			},
--			get_display_string = function(buff,value)
--				return string.format("%0.2f%%",n * 100)
--			end,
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
		bloodthirst_aced = { --bloodthirst aced: reload speed bonus on melee kill
			disabled = false,
			show_timer = true,
			show_value = true,
			menu_source = "skill",
			sources = {
				temporary_property = {
					"bloodthirst_reload_speed"
				}
			},
			text_id = "menu_bloodthirst",
			icon_data = {
				source = "skill",
				skill_id = "bloodthirst",
				tree = 5
			},
--			get_display_string = function(buff,value)
--				return string.format("%i%%",value*100)
--			end,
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
		aggressive_reload = { --aggressive reload aced (killing headshot reduces reload speed)
			disabled = false,
			show_timer = true,
			show_value = true,
			menu_source = "skill",
			sources = {
				temporary_upgrade = {
					temporary = {
						"single_shot_fast_reload"
					}
				}
			},
			text_id = "menu_speedy_reload_beta",
			show_timer = true,
			icon_data = {
				source = "skill",
				skill_id = "speedy_reload",
				tree = 1
			},
--			get_display_string = function(buff,value)
--				return string.format("%0.2fx",value)
--			end,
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
		}


	},
	handlers = {}
}

-- handlers are in a separate table so that the buff_tweakdata can all be (in theory) serialized
local BuffHandlerBase = KineticTrackerCore:require("classes/BuffHandlerBase")
local function new_handler(id)
	local buff_handler = blt_class(BuffHandlerBase)
	data.handlers[id] = buff_handler
	return buff_handler
end

local BuffHandlerBullseye = new_handler("bullseye")
function BuffHandlerBullseye:init(...)
	BuffHandlerBullseye.super.init(self,...)
	
end

function BuffHandlerBullseye.validate(...)
end


local BuffHandlerInspireAcedCooldown = new_handler("inspire_aced_cooldown")
function BuffHandlerInspireAcedCooldown:get_display_string(value)
	return string.format("%0.2fx",value)
end



return data