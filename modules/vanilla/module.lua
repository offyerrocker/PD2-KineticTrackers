local data = {
	id = "vanilla",
	selected_l10n_file = "en.json", -- this will be the filename of the user's selected language for this module- in this data definition this acts as the default, but the user can override it with their own preference
	l10n_path = "l10n/",
	name_id = "menu_kitr_module_vanilla_title",
	buff_tweakdata = {
	
	
--misc "fake" statuses
		flashbang = {
			menu_source = "general",
			sources = nil, -- custom proc, give direct buff id
			show_timer = true,
			show_value = false,
			text_id = "menu_kitr_buff_flashbanged_title",
			name_id = nil, --overrides generated name_id
			desc_id = "menu_kitr_buff_flashbanged_desc",
			icon_data = {
				source = "hud_icon",
				skill_id = "concussion_grenade"
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false, -- affects submenu name only
			use_cooldown_color = true,
			should_show_progress = false, -- if true, use the radial cooldown timer over the icon to visualize timer progression
			menu_options = {
				enabled = false,
				timer_precision_places = 2,
				timer_flashing_mode = 2,
				timer_flashing_threshold = {
					default_value = 2,
					min = 0,
					max = 2,
					step = 1
				}
			}
		},
		tased_nonlethal = {
			menu_source = "general",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_kitr_buff_tased_nonlethal_title",
			desc_id = "menu_kitr_buff_tased_nonlethal_desc",
			icon_data = {
				source = "hud_icon",
				skill_id = "pd2_power"
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			use_cooldown_color = true,
			no_timer_removal = true,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 15,
					step = 1
				}
			}
		},
		tased_lethal = {
			menu_source = "general",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_kitr_buff_tased_yeslethal_title",
			desc_id = "menu_kitr_buff_tased_yeslethal_desc",
			icon_data = {
				source = "hud_icon",
				skill_id = "pd2_power"
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			use_cooldown_color = true,
			no_timer_removal = true,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 15,
					step = 1
				}
			}
		},
		winters_resistance = {
			menu_source = "general",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_kitr_buff_winters_present_title",
			desc_id = "menu_kitr_buff_winters_present_desc",
			icon_data = {
				source = "texture",
				texture = "guis/textures/pd2/hud_buff_shield"
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			use_cooldown_color = true,
			menu_options = {
				enabled = true,
				value_threshold_upper = {
					default_value = 0.5,
					min = 0,
					max = 0.5,
					step = 0.1
				}
			}
		},
		damage_absorption = { --(general absorption)
			menu_source = "general",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_kitr_buff_damage_absorption_title",
			desc_id = "menu_kitr_buff_damage_absorption_desc",
			icon_data = {
				source = "perk",
				tree = 14,
				card = 1
			},
			is_persistent = true, -- buff is added automatically and only shown when relevant 
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_threshold_upper = {
					enabled = false,
					always_show_persistent = false,
					min = 0,
					max = 100,
					step = 1
				}
			}
		},
		dodge_chance = { --(general dodge chance)
			menu_source = "general",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_kitr_buff_dodge_chance_title",
			desc_id = "menu_kitr_buff_dodge_chance_desc",
			icon_data = {
				source = "skill",
				skill_id = "jail_diet",
				tree = 4
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_threshold_upper = {
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
		crit_chance = { --(general crit chance)
			text_id = "menu_kitr_buff_crit_chance_title",
			desc_id = "menu_kitr_buff_crit_chance_desc",
			show_timer = false,
			show_value = true,
			menu_source = "general",
			sources = nil,
			icon_data = {
				source = "skill",
				skill_id = "backstab",
				tree = 4
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false,
				always_show_persistent = false,
				value_threshold_upper = {
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
		damage_resistance = { --general damage resist
			menu_source = "general",
			sources = nil,
			text_id = "menu_kitr_buff_damage_resistance_title",
			desc_id = "menu_kitr_buff_damage_resistance_desc",
			show_timer = false,
			show_value = true,
--			upd_func = function(t,dt,values,display_setting,buff_data)
--				return (1 - managers.player:damage_reduction_skill_multiplier())
--			end,
--			get_display_string = function(buff,value)
--				return string.format("%i%%",value*100)
--			end,
			icon_data = {
				source = "skill",
				skill_id = "juggernaut"
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_threshold_upper = {
					enabled = false,
					always_show_persistent = false,
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
		fixed_health_regen = { --general health regen (heal +specific amount)
			menu_source = "general",
			sources = nil,
			text_id = "menu_kitr_buff_fixed_health_regen_title",
			desc_id = "menu_kitr_buff_fixed_health_regen_desc",
			show_timer = true,
			show_value = true,
			icon_data = {
				source = "hud_icon",
				skill_id = "csb_health" --temp
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			no_timer_removal = true,
			menu_options = {
				enabled = false,
				always_show_persistent = false
			}
		},
		health_regen = { --general fixed health regen (heal % of max health)
			menu_source = "general",
			sources = nil,
			text_id = "menu_kitr_buff_health_regen_title",
			desc_id = "menu_kitr_buff_health_regen_desc",
			show_timer = true,
			show_value = true,
			icon_data = {
				source = "perk",
				tree = 2,
				card = 9
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false,
				always_show_persistent = false
			}
		},
		ecm_jammer = { --(ecm jammer timer) -- not implemented
			menu_source = "general",
			sources = nil,
			text_id = "kitr_buff_ecm_jammer_title",
			desc_id = "kitr_buff_ecm_jammer_desc",
			show_timer = true,
			show_value = false,
			--[[
			upd_func = function(t,dt,values,display_setting,buff_data)
				local threshold = display_setting.value_threshold
				local groupaistate = managers.groupai:state()
				local ecm_jammers = groupaistate._ecm_jammers
				for u_key,ecm_data in pairs(ecm_jammers) do
					local unit = ecm_data.unit
					local jam_settings = ecm_data.settings
--					if jam_settings.camera then 
					
--					end
				end
--				values[1] = "example"
			end,
			--]]
			icon_data = { -- the custom handler will handle swapping the skill icon according to the upgrade level
				source = "skill",
				skill_id = "ecm_2x",
				tree = 4
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			should_show_progress = true,
			use_timer_progress = nil, -- not sure about this one
			menu_options = {
				enabled = true,
				timer_precision_places = 2,
				timer_flashing_mode = 1,
				timer_flashing_threshold = {
					default_value = 5,
					min = 0,
					max = 10,
					step = 1
				}
			}
		},
		ecm_feedback = { --(ecm feedback timer) -- not implemented
			menu_source = "general",
			sources = nil,
			text_id = "kitr_buff_ecm_feedback_title",
			show_timer = true,
			show_value = false,
			icon_data = {
				source = "skill", -- the custom handler will handle swapping the skill icon according to the upgrade level
				skill_id = "ecm_booster",
				tree = 4
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			should_show_progress = true,
			use_timer_progress = nil, -- not sure about this one
			menu_options = {
				enabled = true,
				timer_precision_places = 2,
				timer_flashing_mode = 1,
				timer_flashing_threshold = {
					default_value = 5,
					min = 0,
					max = 10,
					step = 1
				}
				-- has a value but don't add a threshold, as it's secondary/tied to the timer
			}
		},
		crew_throwable_per_kill = { -- stockpiler (team crew_throwable_regen upgrade) (gain a throwable for every 36 kills)
			-- note: unlike fully loaded, this does appear to work on abilities like sicario's smoke bomb
			menu_source = "general",
			sources = nil, --manual proc from on_killshot
			show_timer = true,
			show_value = true,
			text_id = "kitr_buff_crew_throwable_regen_title",
			desc_id = "kitr_buff_crew_throwable_regen_desc",
			icon_data = {
				source = "hud_icon",
				skill_id = "csb_throwables"
			},
			autoadd_req = {
				upgrade = {
					should_set_value = true,
					category = "team",
					upgrade = "crew_throwable_regen"
				}
			},
			is_persistent = true, -- technically not necessary since it's added on kill but whatevs
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				always_show_persistent = true
			}
		},
		
		
--------------------------------------------------------------------------------------------------------------------------------------------------------------
-- mastermind
		combat_medic = { --combat medic (damage reduction during/after res)
			menu_source = "st_mastermind",
			sources = {
				property = {
					"revive_damage_reduction" -- while reviving other player
				},
				temporary_upgrade = {
					temporary = {
						"revive_damage_reduction" -- after reviving other player
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_combat_medic_beta",
			desc_id = "menu_kitr_buff_combat_medic_desc",
			icon_data = {
				source = "skill",
				skill_id = "combat_medic",
				tree = 1
			},
			is_aced = false,
			is_basic = true,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 5,
					min = 0,
					max = 5,
					step = 1
				}
			}
		},
		combat_medic_damage_mul = { --hidden damage bonus after reviving a teammate; not useful
			disabled = true
		},
		combat_medic_steelsight_mul = { --hidden steelsight speed bonus after reviving a teammate; not useful
			disabled = true
		},
		quick_fix = { --quick fix (damage reduction after using health kit)
			menu_source = "st_mastermind",
			sources = {
				temporary_upgrade = {
					temporary = {
						"first_aid_damage_reduction"
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_tea_time_beta",
			icon_data = {
				source = "skill",
				skill_id = "tea_time",
				tree = 1
			},
			is_aced = true,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 5,
					min = 0,
					max = 120,
					step = 1
				}
			}
		},
		uppers_aced = {
			menu_source = "st_mastermind",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_tea_cookies_beta",
			icon_data = {
				source = "skill",
				skill_id = "tea_time",
				tree = 1
			},
			is_aced = true,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 0,
					min = 0,
					max = 20,
					step = 1
				}
			}
		},

		painkillers = { --painkillers (damage reduction for teammates you revive)
			menu_source = "st_mastermind",
			sources = {
				temporary_property = {
					"revive_damage_reduction"
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_fast_learner_beta",
			icon_data = {
				source = "skill",
				skill_id = "fast_learner",
				tree = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false,
				timer_flashing_threshold = {
					default_value = 5,
					min = 0,
					max = 5,
					step = 1
				}
			}
		},
		inspire_basic = { --inspire basic (move speed + reload speed bonus for teammates you shout at);
			menu_source = "st_mastermind",
			sources = nil,
			show_timer = true,
			show_value = true,
			text_id = "menu_inspire_beta",
			icon_data = {
				source = "skill",
				skill_id = "inspire",
				tree = 1
			},
			is_aced = false,
			is_basic = true,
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
		inspire_basic_cooldown = {
			menu_source = "st_mastermind",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_inspire_beta",
			icon_data = {
				source = "skill",
				skill_id = "inspire",
				tree = 1
			},
			is_aced = false,
			is_basic = true,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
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
		inspire_aced_cooldown = {
			menu_source = "st_mastermind",
			sources = {
				cooldown_upgrade = {
					cooldown = "long_dis_revive"
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_inspire_beta",
			desc_id = "menu_kitr_buff_inspire_aced_cooldown_desc",
			icon_data = {
				source = "skill",
				skill_id = "inspire",
				tree = 1
			},
			is_aced = true,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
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
		forced_friendship = { --not implemented: forced friendship aced (nearby civs give damage absorption)
			--GroupAIStateBase:sync_hostage_headcount(nr_hostages)
			disabled = true,
			menu_source = "st_mastermind",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_triathlete_beta",
			icon_data = {
				source = "skill",
				skill_id = "triathlete",
				tree = 1
			},
			is_persistent = false, -- not sure whether to make this one persistent or not
			is_aced = true,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false, -- disabled by default because honestly it's just not a very useful buff
				always_show_persistent = false,
				value_threshold_upper = {
					default_value = 4,
					min = 0,
					max = 4,
					step = 0.5
				}
			}
		},
		partners_in_crime = { --not implemented: partners in crime (extra max health while you have a convert)
			disabled = true, --haven't decided if i'd rather just have a converts tracker
			menu_source = "st_mastermind",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_control_freak_beta",
			icon_data = {
				source = "skill",
				skill_id = "control_freak",
				tree = 1
			},
--			get_display_string = function(buff,value)
--				return string.format("+%0.2f%%",value)
--			end,
			is_aced = true,
			is_basic = false,
			is_cooldown = false
		},
		stockholm_syndrome = { --not implemented: stockholm syndrome aced (hostages autotrade for your return)
			disabled = true, --probably not worth it
			menu_source = "st_mastermind",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_stockholm_syndrome_beta",
			icon_data = {
				source = "skill",
				skill_id = "stockholm_syndrome",
				tree = 1
			},
			is_aced = true,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
			}
		},
		stable_shot = { --stable shot (bonus accuracy while standing still); not useful
			disabled = true
		},
		rifleman = { --rifleman (bonus accuracy while moving); not useful
			disabled = true
		},
		ammo_efficiency = { --ammo efficiency (consecutive headshots refund ammo); show stacks and timer. note: overrides coroutine
			menu_source = "st_mastermind",
			sources = nil, --manual proc from coroutine overload
			show_timer = true,
			show_value = true,
			text_id = "menu_single_shot_ammo_return_beta",
			icon_data = {
				source = "skill",
				skill_id = "spotter_teamwork",
				tree = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_threshold_upper = {
					default_value = 2,
					min = 0,
					max = 2,
					step = 1
				},
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 6,
					step = 1
				}
			}
		},
		aggressive_reload = { --aggressive reload aced (killing headshot reduces reload speed)
			menu_source = "st_mastermind",
			sources = {
				temporary_upgrade = {
					temporary = {
						"single_shot_fast_reload"
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_speedy_reload_beta",
			show_timer = true,
			icon_data = {
				source = "skill",
				skill_id = "speedy_reload",
				tree = 1
			},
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
		},
		hostage_taker = { --not implemented: passive hp regen from hostages
			disabled = true,
			menu_source = "st_mastermind",
			sources = nil,
			show_value = true,
			show_timer = true,
			text_id = "menu_black_marketeer_beta",
			icon_data = {
				source = "skill",
				skill_id = "black_marketeer",
				tree = 2
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
			}
			--"player","hostage_health_regen_addend"
			
		},
--------------------------------------------------------------------------------------------------------------------------------------------------------------
-- enforcer
		underdog = { --underdog (basic: damage bonus when targeted by enemies; aced: damage resist when targeted by enemies)
			-- custom handler will handle swapping icon and not duplicating the buff, since in vanilla they have identical proc conditions and durations
			menu_source = "st_enforcer",
			sources = {
				temporary_upgrade = {
					temporary = {
						"dmg_multiplier_outnumbered",
						"dmg_dampener_outnumbered"
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_underdog_beta",
			icon_data = {
				source = "skill",
				skill_id = "underdog",
				tree = 2
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 7,
					step = 1
				}
			}
		},
		far_away = { --far away basic (accuracy bonus while ads with shotguns)
			disabled = true --not implemented; not worth
		},
		close_by = { --close by (rof increase while hipfire with shotguns)
			disabled = true 
		},
		overkill = { --overkill (basic: damage bonus for saw/shotgun on kill with saw/shotgun; aced: damage bonus for all ranged weapons on kill with saw/shotgun)
			menu_source = "st_enforcer",
			sources = {
				temporary_upgrade = {
					temporary = {
						"overkill_damage_multiplier"
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_overkill_beta",
			icon_data = {
				source = "skill",
				skill_id = "overkill",
				tree = 2
			},
--			get_display_string = function(buff,value)
--				return string.format("%0.2f%%",value)
--			end,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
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
		die_hard = { --die hard basic (damage resist while interacting)
			menu_source = "st_enforcer",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_show_of_force_beta",
			icon_data = {
				source = "skill",
				skill_id = "show_of_force",
				tree = 2
			},
			autoadd_req = {
				upgrade = {
					should_set_value = true,
					category = "player",
					upgrade = "interacting_damage_multiplier"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = true,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				show_value = false -- default false since it's a static value
			}
		},
		bullseye_cooldown = {
			menu_source = "st_enforcer",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_prison_wife_beta",
			icon_data = {
				source = "skill",
				skill_id = "prison_wife",
				tree = 2
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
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
		scavenger = { --scavenger aced: extra ammo box every 6 kills
			menu_source = "st_enforcer",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_scavenging_beta",
			icon_data = {
				source = "skill",
				skill_id = "scavenging",
				tree = 2
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "double_drop"
				}
			},
			is_persistent = true,
			is_aced = true,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				always_show_persistent = true
			}
		},
		bulletstorm = { --bulletstorm (temp don't consume ammo after using your ammo bags)
			menu_source = "st_enforcer",
			sources = {
				temporary_property = {
					"bullet_storm"
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_ammo_reservoir_beta",
			icon_data = {
				source = "skill",
				skill_id = "ammo_reservoir",
				tree = 2
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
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
		fully_loaded = { --fully loaded aced (escalating throwable restore chance from ammo boxes); requires guessing FullyLoaded coroutine
			menu_source = "st_enforcer",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_bandoliers_beta",
			icon_data = {
				source = "skill",
				skill_id = "bandoliers",
				tree = 2
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "regain_throwable_from_ammo"
				},
				grenade = { -- checks for one of the equipped grenade
					attributes = {
						base_cooldown = false
					}
				}
			},
			is_persistent = true,
			is_aced = true,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				always_show_persistent = true,
				value_threshold_upper = {
					default_value = 1,
					min = 0.05,
					max = 1,
					step = 0.1
				}
			}
		},
		
--------------------------------------------------------------------------------------------------------------------------------------------------------------
-- technician
		fire_control = { --fire control (basic: accuracy while hipfiring; aced: accuracy penalty reduction when moving)
			disabled = true
		},
		lock_n_load = { --lock n' load aced (reload time reduction after autofire kills with lmg/ar/smg/specials )
			menu_source = "st_technician",
			sources = {
				property = {
					"shock_and_awe_reload_multiplier"
				}
			},
			show_timer = false,
			show_value = true,
			text_id = "menu_shock_and_awe_beta",
			icon_data = {
				source = "skill",
				skill_id = "shock_and_awe",
				tree = 3
			},
--			get_display_string = function(buff,value)
--				return string.format("%0.2fx",value)
--			end,
			is_aced = true,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_threshold_upper = {
					default_value = 1,
					min = 0.4,
					max = 1,
					step = 1
				}
			}
		},
--------------------------------------------------------------------------------------------------------------------------------------------------------------
-- ghost
		sixth_sense = { --sixth sense basic (mark nearby enemies)
			menu_source = "st_ghost",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_chameleon_beta",
			icon_data = {
				source = "skill",
				skill_id = "chameleon",
				tree = 4
			},
			autoadd_req = {
				whisper_mode = true
			},
			is_persistent = true,
			is_aced = false,
			is_basic = true,
			is_cooldown = false,
			should_show_progress = true,
			use_timer_progress = true, -- if true, uses the buff's timer as the progress (if total_t is also defined)
			no_timer_removal = true,
			menu_options = {
				enabled = true,
				always_show_persistent = false,
				timer_flashing_mode = 3,
				timer_flashing_threshold = {
					default_value = 3.5,
					min = 0,
					max = 3.5,
					step = 1
				}
			}
		},
		second_chances = { --nimble basic (camera loop)
			disabled = true, --not implemented; probably requires hooking to SecurityCamera base
			menu_source = "st_ghost",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_second_chances_beta",
			icon_data = {
				source = "skill",
				skill_id = "second_chances",
				tree = 4
			},
			is_aced = false,
			is_basic = true,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 25,
					step = 1
				}
			}
		},
		dire_need = { --dire need (stagger chance when armor is broken); custom proc; needs coroutine guessing
			menu_source = "st_ghost",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_dire_need_beta",
			icon_data = {
				source = "skill",
				skill_id = "dire_need",
				tree = 4
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			no_timer_removal = true, -- timer is a guess anyway, and removal events are provided
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 6,
					step = 1
				}
			}
		},		
		shockproof_aced = { --time window to use shockproof aced countershock interaction
			menu_source = "st_ghost",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_insulation_beta",
			icon_data = {
				source = "skill",
				skill_id = "scavenger",
				tree = 4
			},
			is_aced = true,
			is_basic = false,
			is_cooldown = false,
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
		second_wind = { --second wind (speed bonus on armor break); aced from other players should also use this
			menu_source = "st_ghost", -- may need a custom handler for distinguishing aced
			sources = {
				temporary_upgrade = {
					temporary = {
						"damage_speed_multiplier", -- self proc
						"team_damage_speed_multiplier_received" -- teammate proc
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_scavenger_beta",
			icon_data = {
				source = "skill",
				skill_id = "scavenger",
				tree = 4
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 5,
					step = 1
				}
			}
		},
		unseen_strike = { --unseen strike (crit chance when not taking damage)
			menu_source = "st_ghost",
			sources = {
				temporary_upgrade = {
					temporary = {
						"unseen_strike"
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_unseen_strike_beta",
			icon_data = {
				source = "skill",
				skill_id = "unseen_strike",
				tree = 4
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			use_cooldown_color = false,
			should_show_progress = true,
			use_timer_progress = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 18,
					step = 1
				}
			}
		},
--------------------------------------------------------------------------------------------------------------------------------------------------------------
-- fugitive
		desperado = { --desperado basic (stacking accuracy bonus per hit for pistols)
			menu_source = "st_fugitive",
			sources = {
				property = {
					"desperado"
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_expert_handling",
			icon_data = {
				source = "skill",
				skill_id = "expert_handling",
				tree = 5
			},
			is_aced = false,
			is_basic = true,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_threshold_upper = {
					default_value = 0.4,
					min = 0,
					max = 0.4,
					step = 0.1
				},
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 10,
					step = 1
				}
			}
		},
		trigger_happy = { --trigger happy (stacking damage bonus per hit for pistols)
			menu_source = "st_fugitive",
			sources = {
				property = {
					"trigger_happy"
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_trigger_happy_beta",
			icon_data = {
				source = "skill",
				skill_id = "trigger_happy",
				tree = 5
			},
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
		running_from_death = { --running_from_death (basic: reload/swap speed bonus after being revived; aced: move speed bonus after being revived)
			menu_source = "st_fugitive",
			sources = {
				temporary_upgrade = {
					temporary = {
						"increased_movement_speed",
						"swap_weapon_faster",
						"reload_weapon_faster"
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_running_from_death_beta",
			icon_data = {
				source = "skill",
				skill_id = "running_from_death",
				tree = 5
			},
--			get_display_string = function(buff,value)
--				return string.format("%0.2fx",value)
--			end,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 10,
					step = 1
				}
			}
		},
		up_you_go = { --up you go basic: damage resistance after being revived
			menu_source = "st_fugitive",
			sources = {
				temporary_upgrade = {
					temporary = {
						"revived_damage_resist"
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_up_you_go_beta",
			icon_data = {
				source = "skill",
				skill_id = "up_you_go",
				tree = 5
			},
--			get_display_string = function(buff,value)
--				return string.format("%i%%",(1-value) * 100)
--			end,
			is_aced = false,
			is_basic = true,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 15,
					step = 1
				}
			}
		},
		swan_song = { --swan song: temporarily continue fighting after reaching 0 health
			menu_source = "st_fugitive",
			sources = {
				temporary_upgrade = {
					temporary = {
						"berserker_damage_multiplier"
					}
				}
			},
			show_timer = true,
			show_value = false, --the value given is 1, as a damage multiplier, so don't bother showing it
			text_id = "menu_perseverance_beta",
			icon_data = {
				source = "skill",
				skill_id = "perseverance",
				tree = 5
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 6,
					step = 1
				}
			}
		},
		messiah = { --messiah: kill an enemy to self-revive
			menu_source = "st_fugitive",
			sources = nil,
			show_timer = false,
			show_value = false,
			text_id = "menu_pistol_beta_messiah",
			icon_data = {
				source = "skill",
				skill_id = "messiah",
				tree = 5
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false,
				always_show_persistent = false
			}
		},
		bloodthirst_basic = { --bloodthirst basic: stacking melee damage bonus per kill
			menu_source = "st_fugitive",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_bloodthirst",
			icon_data = {
				source = "skill",
				skill_id = "bloodthirst",
				tree = 5
			},
			is_aced = false,
			is_basic = true,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 5,
					min = 0,
					max = 16,
					step = 1
				},
				value_threshold_upper = {
					default_value = 16,
					min = 0,
					max = 16,
					step = 1
				}
			}
		},
		bloodthirst_aced = { --bloodthirst aced: reload speed bonus on melee kill
			menu_source = "st_fugitive",
			sources = {
				temporary_property = {
					"bloodthirst_reload_speed"
				}
			},
			show_timer = true,
			show_value = true,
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
		counterstrike = { --counterstrike (counter melee/cloaker kick)
			disabled = true, --not implemented; requires upd_func to check playerstandard meleeing state
			menu_source = "st_fugitive",
			sources = nil,
			show_timer = false,
			show_value = false,
			text_id = "menu_drop_soap_beta",
			icon_data = {
				source = "skill",
				skill_id = "drop_soap",
				tree = 5
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false
			}
		},
		berserker_basic = { --berserker basic: melee damage bonus inverse to health ratio
			menu_source = "st_fugitive",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_wolverine_beta",
			icon_data = {
				source = "skill",
				skill_id = "wolverine",
				tree = 5
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "melee_damage_health_ratio_multiplier"
				}
			},
			is_persistent = false, -- i should be able to pull off using OnPlayerDamage message event
			is_aced = false,
			is_basic = true,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				always_show_persistent = true,
				value_threshold_upper = {
					default_value = 2.5,
					min = 0,
					max = 2.5,
					step = 0.1
				}
			}
		},
		berserker_aced = { --berserker aced: ranged damage bonus inverse to health ratio
			menu_source = "st_fugitive",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_wolverine_beta",
			icon_data = {
				source = "skill",
				skill_id = "wolverine",
				tree = 5
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "damage_health_ratio_multiplier"
				}
			},
			is_aced = true,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_threshold_upper = {
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
--------------------------------------------------------------------------------------------------------------------------------------------------------------
--------------------------------------------------------------------------------------------------------------------------------------------------------------
--crew chief
		-- marathon man: see sociopath 1
		hostage_situation = { --hostage situation (health/stamina/damage resistance per hostage)
			disabled = true, -- not implemented, needs adjustments
			menu_source = "spec_crewchief",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_deck1_5",
			icon_data = {
				source = "perk",
				tree = 1,
				card = 5
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false,
				always_show_persistent = true,
				value_threshold_upper = {
					default_value = 4,
					min = 0,
					max = 4,
					step = 1
				}
			}
		},
--muscle
		meat_shield = { --meat shield (increased threat when close to allies)
			disabled = true, --not implemented; looks like "close to allies" just means both within targeting range of enemy (and that can vary), so not worth implementing
			menu_source = "spec_muscle",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_deck2_3",
			icon_data = {
				source = "perk",
				tree = 2,
				card = 3
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false
			}
		},
--armorer
		reinforced_armor = { -- also used by anarchist; reinforced armor (temporary invuln on armor break); needs to poll PlayerDamage._can_take_dmg_timer or _update_can_take_dmg_timer()
			menu_source = "spec_armorer",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_deck3_7",
			icon_data = {
				source = "perk",
				tree = 3,
				card = 7
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_mode = 2,
				timer_flashing_threshold = {
					default_value = 2,
					min = 0,
					max = 2,
					step = 1
				}
			}
		},
		reinforced_armor_cooldown = { -- also used by anarchist; invuln cooldown
			menu_source = "spec_armorer",
			sources = {
				temporary_upgrade = {
					temporary = {
						"armor_break_invulnerable"
					}
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_deck3_7",
			icon_data = {
				source = "perk",
				tree = 3,
				card = 7
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 15,
					step = 1
				}
			}
		},
--rogue
		elusive = { --elusive (decreased threat when close to allies)
			disabled = true, --not implemented; same as meat shield, nothing to check
			menu_source = "spec_rogue",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_deck4_3",
			icon_data = {
				source = "perk",
				tree = 4,
				card = 3
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false
			}
		},
--hitman
		tooth_and_claw = { --tooth and claw (guaranteed armor regen timer after break)
			menu_source = "spec_hitman",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_deck5_9",
			icon_data = {
				source = "perk",
				tree = 5,
				card = 9
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_mode = 3,
				timer_flashing_threshold = {
					default_value = 1.5,
					min = 0,
					max = 1.5,
					step = 1
				}
			}
		},
	--burglar
		bag_of_tricks = { --bag of tricks/luck of the irish/dutch courage (reduced target chance from crouching still)
			disabled = true, --not implemented
			menu_source = "spec_burglar",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_deck7_3",
			icon_data = {
				source = "perk",
				tree = 7,
				card = 3
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false
			}
		},
		breath_of_fresh_air = { --breath of fresh air (increased armor recovery rate when standing still)
			disabled = true, --not implemented
			menu_source = "spec_burglar",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_deck7_9",
			icon_data = {
				source = "perk",
				tree = 7,
				card = 9
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false
			}
		},

--infiltrator
		basic_close_combat = { --basic close combat/advanced close combat/expert close combat (damage resist when within medium range of enemy)
			-- (also used for crew chief 3, infiltrator 3/5/7)
			menu_source = "spec_infiltrator",
			sources = {
				temporary_upgrade = {
					temporary = {
						"dmg_dampener_close_contact"
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "menu_deck8_3",
			icon_data = {
				source = "perk",
				tree = 8,
				card = 3
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
			}
		},
		life_leech = { --life drain (melee hit restores health cooldown)
			menu_source = "spec_infiltrator",
			sources = {
				temporary_upgrade = {
					temporary = {
						"melee_life_leech"
					}
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_deck8_9",
			icon_data = {
				source = "perk",
				tree = 8,
				card = 9
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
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
		overdog_resist = { -- (also used for infiltrator 1, sociopath 1): damage reduction in medium range of 3 enemies
			menu_source = "spec_infiltrator",
			sources = {
				temporary_upgrade = {
					temporary = {
						"dmg_dampener_outnumbered_strong"
					}
				}
			},
			show_timer = true,
			show_value = true,
			text_id = "kitr_buff_overdog_resist_title", -- was menu_deck8_1 or menu_deck9_1, but there's two buffs that need to be differentiated
			desc_id = "kitr_buff_overdog_resist_desc",
			icon_data = {
				source = "perk",
				tree = 9,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false -- redundant proc with basic close combat
			}
		},
		overdog_melee = { -- (also used for infiltrator 1, sociopath 1): stacking melee damage mul within n seconds
			menu_source = "spec_infiltrator",
			sources = nil,
			show_timer = true,
			show_value = true,
			text_id = "kitr_buff_overdog_melee_title",
			desc_id = "kitr_buff_overdog_melee_desc",
			icon_data = {
				source = "perk",
				tree = 9,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_threshold_upper = {
					default_value = 10,
					min = 0,
					max = 10,
					step = 1
				}
			}
		},

-- sociopath
		tension = { --tension (armor gate on kill cooldown)
			menu_source = "spec_sociopath",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_deck9_3",
			icon_data = {
				source = "perk",
				tree = 9,
				card = 3
				
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
		clean_hit = { --clean hit (health on melee kill cooldown)
			menu_source = "spec_sociopath",
			sources = nil,
			show_timer = true,
			show_value = false,
			source = "perk",
			text_id = "menu_deck9_5",
			icon_data = {
				source = "perk",
				tree = 9,
				card = 5
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = false,
				timer_flashing_threshold = {
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
		overdose = { --overdose (armor gate on medium range kill cooldown)
			menu_source = "spec_sociopath",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_deck9_7",
			icon_data = {
				source = "perk",
				tree = 9,
				card = 7
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = false,
				timer_flashing_threshold = {
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
		showdown = { --showdown (panic chance on close range kill)
			menu_source = "spec_sociopath",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_deck9_9",
			icon_data = {
				source = "perk",
				tree = 9,
				card = 9
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = false,
				timer_flashing_threshold = {
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
-- gambler
		ammo_box_pickup_health = { --medical supplies (health on ammo box pickup cooldown); should also show 20% bonus lowest health status
			menu_source = "spec_gambler",
			sources = {
				temporary_upgrade = {
					temporary = {
						"loose_ammo_restore_health"
					}
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_deck10_1",
			icon_data = {
				source = "perk",
				tree = 10,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 3,
					step = 1
				}
			}
		},
		ammo_box_pickup_share = { --ammo give out (ammo box team share cooldown)
			menu_source = "spec_gambler",
			sources = {
				temporary_upgrade = {
					temporary = {
						"loose_ammo_give_team"
					}
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_deck10_3",
			icon_data = {
				source = "perk",
				tree = 10,
				card = 3
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 5,
					step = 1
				}
			}
		},
-- grinder
		histamine = { --histamine (current health on damage stacks/current duration); should show num stacks
			menu_source = "spec_grinder",
			sources = nil,
			show_timer = true,
			show_value = true,
			text_id = "menu_deck11_1",
			icon_data = {
				source = "perk",
				tree = 11,
				card = 1
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "damage_to_hot"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			should_show_progress = true,
			use_timer_progress = false,
			no_timer_removal = true,
			menu_options = {
				enabled = true,
				always_show_persistent = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 3,
					step = 1
				}
			}
		},
--yakuza
		koi_irezumi = { --koi irezumi/tora irezumi/ryu irezumi (armor recovery rate inverse to health)
			menu_source = "spec_yakuza",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_deck12_1",
			icon_data = {
				source = "perk",
				tree = 12,
				card = 1
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "armor_regen_damage_health_ratio_multiplier"
				}
			},
			is_persistent = true, -- not strictly needed since this fires from its own event, not polling, but i want the "always show" menu option to be populated for this buff
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				always_show_persistent = true,
				value_threshold_upper = {
					default_value = 0.6,
					min = 0,
					max = 0.6,
					step = 0.01
				}
			}
		},
		hebi_irezumi = { --hebi irezumi (move speed inverse to health)
			menu_source = "spec_yakuza",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_deck12_3",
			icon_data = {
				source = "perk",
				tree = 12,
				card = 3
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "movement_speed_damage_health_ratio_multiplier"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				always_show_persistent = true,
				value_threshold_upper = {
					default_value = 0.2,
					min = 0,
					max = 0.2,
					step = 0.01
				}
			}
		},
--ex-president
		point_break = { --point break (stored health per kill) (this was renamed to Break after the great de-licensing update lmao)
			menu_source = "spec_expresident",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_deck13_1",
			icon_data = {
				source = "perk",
				tree = 13,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
				-- upper threshold is skill dependent
			}
		},
		perfect_line = { --card 9, the perfect line: speed up armor recovery on kill
			disabled = true, -- not practical to show, as it is not visible for more than a frame lol
			menu_source = "spec_expresident",
			sources = nil,
			show_timer = false,
			show_value = true,
			text_id = "menu_deck13_9",
			icon_data = {
				source = "perk",
				tree = 13,
				card = 9
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "kill_change_regenerate_speed"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = false
			}
		},
--maniac
		hysteria = { --excitement (hysteria stacks + decay timer)
			menu_source = "spec_maniac",
			sources = nil,
			show_timer = true,
			show_value = true,
			text_id = "menu_deck14_1",
			icon_data = {
				source = "perk",
				tree = 14,
				card = 1
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "armor_grinding"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			should_show_progress = true,
			use_timer_progress = false,
			no_timer_removal = true,
			menu_options = {
				enabled = true,
				always_show_persistent = false,
				timer_flashing_mode = 3,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 8,
					step = 1
				}
			}
		},
--anarchist
		blitzkrieg_bop = { --blitzkrieg bop (armor regen timer)
			menu_source = "spec_anarchist",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_deck15_1",
			icon_data = {
				source = "perk",
				tree = 15,
				card = 1
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "armor_grinding"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			no_timer_removal = true,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = true,
				always_show_persistent = true,
				timer_enabled = false, -- default off since it shows the progress bar instead
				timer_flashing_mode = 3,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 3, --todo
					step = 1
				}
			}
		},
		lust_for_life = { --lust for life (armor on damage cooldown)
			menu_source = "spec_anarchist",
			sources = nil,
			show_timer = true,
			show_value = true,
			text_id = "menu_deck15_9",
			icon_data = {
				source = "perk",
				tree = 15,
				card = 9
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "damage_to_armor"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = true,
			should_show_progress = true,
			use_timer_progress = true,
			no_timer_removal = true,
			menu_options = {
				enabled = true,
				value_enabled = false -- default false
			}
		},
--biker
		prospect = { --prospect (health/armor on any crew kill)
			menu_source = "spec_biker",
			sources = nil,
			show_timer = true,
			show_value = true,
			text_id = "menu_deck16_1",
			icon_data = {
				source = "perk",
				tree = 16,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			use_cooldown_color = false, -- wouldn't want to show the cooldown color when there are still stacks that can be consumed
			should_show_progress = true,
			use_timer_progress = false,
			menu_options = {
				enabled = true,
				timer_enabled = false,
				value_enabled = false
			}
		},
--kingpin
		kingpin_injector = { --injector throwable duration + damage resist
			menu_source = "spec_kingpin",
			sources = {
				temporary_upgrade = {
					temporary = {
						"chico_injector"
					}
				}
			},
			show_timer = true,
			show_value = true,
			source = "perk",
			text_id = "menu_deck17_1",
			icon_data = {
				source = "perk",
				tree = 17,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_enabled = false,
				timer_flashing_mode = 2,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 6,
					step = 1
				}
			}
		},
--sicario
		sicario_smoke_bomb = { --smoke bomb (in-screen indicator)
			menu_source = "spec_sicario",
			sources = nil,
			show_timer = true,
			show_value = true,
			source = "perk",
			text_id = "menu_deck18_1",
			icon_data = {
				source = "perk",
				tree = 18,
				card = 1
			},
			autoadd_req = {
				grenade = {
					equipped = {
						"smoke_screen_grenade"
					}
				}
			},
			is_persistent = true, -- no option to always show
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_enabled = false
			}
		},
		twitch = { --twitch shot dodge gain amount + cooldown
			menu_source = "spec_sicario",
			sources = nil,
			show_timer = true,
			show_value = true,
			text_id = "menu_deck18_3",
			icon_data = {
				source = "perk",
				tree = 18,
				card = 3
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "dodge_shot_gain"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			should_show_progress = true,
			use_timer_progress = false,
			no_timer_removal = true,
			menu_options = {
				enabled = true
			}
		},
--stoic
		delayed_damage = { --virtue (general delayed damage); also includes calm (card 5, auto-cooldown after 4s)
			menu_source = "spec_stoic",
			sources = nil,
			show_timer = true,
			show_value = true,
			text_id = "menu_deck19_1",
--			text_id = "menu_kitr_buff_delayed_damage_title",
			desc_id = "menu_kitr_buff_delayed_damage_desc",
			icon_data = {
				source = "perk",
				tree = 19,
				card = 1
			},
--			autoadd_req = {
--				upgrade = {
--					category = "player",
--					upgrade = "damage_control_passive"
--				}
--			},
			is_persistent = false, -- triggered by actual playerdamage event, though i guess it wouldn't really hurt to set it to auto
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			should_show_progress = true,
			use_timer_progress = false,
			menu_options = {
				enabled = true
			}
		},
-- tag team
		tag_team_helper = { -- tagged by another player 
			-- just a status; i don't want to bother guessing the duration when it's displayed anyway, and there's nothing else useful to display
			menu_source = "spec_tagteam",
			sources = nil,
			show_timer = false,
			show_value = false,
			text_id = "kitr_buff_tagteam_tagged",
--			desc_id = "",
			icon_data = {
				source = "perk",
				tree = 20,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
			}
		},
		tag_team_owner = { -- used tag team on another player
			menu_source = "spec_tagteam",
			sources = nil,
			show_timer = false,
			show_value = false,
			text_id = "menu_deck20_1",
--			desc_id = "",
			icon_data = {
				source = "perk",
				tree = 20,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
			}
		},
-- iou pocket ecm jammer tracker(s)
		pocket_ecm_jammer = { --pocket ecm throwable (jammer mode)
			disabled = true, -- not implemented
			menu_source = "spec_hacker",
			sources = nil,
			show_timer = true,
			show_value = true,
			text_id = "kitr_buff_hacker_pecm_jammer_title",
			icon_data = {
				source = "perk",
				tree = 21,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 6,
					step = 1
				}
			}
		},
		pocket_ecm_feedback = { --pocket ecm throwable (feedback mode)
			disabled = true, -- not implemented
			menu_source = "spec_hacker",
			sources = nil,
			show_timer = true,
			show_value = true,
			source = "perk",
			text_id = "kitr_buff_hacker_pecm_feedback_title",
			icon_data = {
				source = "perk",
				tree = 21,
				card = 1
			},
--			get_display_string = function(buff,value)
--				return string.format("x%i",value) -- number of ticks remaining
--			end,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 6,
					step = 1
				}
			}
		},
		kluge = { --kluge (dodge on kill while feedback active)
			menu_source = "spec_hacker",
			sources = {
				temporary_upgrade = {
					temporary = {
						"pocket_ecm_kill_dodge"
					}
				}
			},
			show_timer = true,
			show_value = true, -- dodge amount
			source = "perk",
			text_id = "menu_deck21_7",
			icon_data = {
				source = "perk",
				tree = 21,
				card = 7
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				value_enabled = false,
				timer_flashing_threshold = {
					default_value = 3,
					min = 0,
					max = 30,
					step = 1
				}
			}
		},
		leech_ampule = { -- throwable ability duration
			menu_source = "spec_leech",
			sources = {
				temporary_upgrade = {
					temporary = {
						"copr_ability"
					}
				}
			},
			show_timer = true,
			show_value = false,
			source = "perk",
			text_id = "menu_deck22_1",
			icon_data = {
				source = "perk",
				tree = 22,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
		leech_grace = { -- temp invuln on 2 kills
			menu_source = "spec_leech",
			sources = nil,
			show_timer = true,
			show_value = false,
			text_id = "menu_kitr_buff_leech_grace_title",
			desc_id = "menu_kitr_buff_leech_grace_desc",
			icon_data = {
				source = "perk",
				tree = 22,
				card = 1
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			should_show_progress = true,
			use_timer_progress = true,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 1,
					min = 0,
					max = 1,
					step = 0.1
				}
			}
		},
-- copycat
		copycat_primary_reload_secondary = { -- kills with primary weapon reload secondary
			menu_source = "spec_copycat",
			sources = {
				property = {
					"primary_reload_secondary_kills"
				}
			},
			show_timer = false,
			show_value = true,
			text_id = "menu_kitr_buff_copycat_primary_reload_secondary_title",
			desc_id = "menu_kitr_buff_copycat_primary_reload_secondary_desc",
			icon_data = {
				source = "perk",
				tree = 23,
				card = 1
			},
			autoadd_req = {
				upgrade = {
					should_set_value = true,
					category = "player",
					upgrade = "primary_reload_secondary"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
			}
		},
		copycat_secondary_reload_primary = { -- kills with secondary weapon reload primary
			menu_source = "spec_copycat",
			sources = {
				property = {
					"secondary_reload_primary_kills"
				}
			},
			show_timer = false,
			show_value = true,
			text_id = "menu_kitr_buff_copycat_secondary_reload_primary_title",
			desc_id = "menu_kitr_buff_copycat_secondary_reload_primary_desc",
			icon_data = {
				source = "perk",
				tree = 23,
				card = 1
			},
			autoadd_req = {
				upgrade = {
					should_set_value = true,
					category = "player",
					upgrade = "secondary_reload_primary"
				}
			},
			is_persistent = true,
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
			}
		},
		copycat_swap_speed_primary = { -- increased swap speed to primary
			menu_source = "spec_copycat",
			sources = {
				temporary_property = { -- i'd prefer to route both temp properties to the same buff, but then i couldn't distinguish removing one from the other
					"intant_swap_to_primary" --[sic]
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_kitr_buff_copycat_instant_swap_primary_title",
			desc_id = "menu_kitr_buff_copycat_instant_swap_primary_desc",
			icon_data = {
				source = "perk",
				tree = 23,
				card = 1
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "secondary_reload_primary"
				}
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
			}
		},
		copycat_swap_speed_secondary = { -- increased swap speed to secondary
			menu_source = "spec_copycat",
			sources = {
				temporary_property = {
					"intant_swap_to_secondary"
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_kitr_buff_copycat_instant_swap_secondary_title",
			desc_id = "menu_kitr_buff_copycat_instant_swap_secondary_desc",
			icon_data = {
				source = "perk",
				tree = 23,
				card = 1
			},
			autoadd_req = {
				upgrade = {
					category = "player",
					upgrade = "secondary_reload_primary"
				}
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			menu_options = {
				enabled = true
			}
		},
		copycat_grace_invuln = { -- temp invuln on 50% healthgate
			menu_source = "spec_copycat",
			sources = {
				temporary_upgrade = {
					temporary = {
						"mrwi_health_invulnerable"
					}
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_kitr_buff_copycat_grace_period_title",
			desc_id = "menu_kitr_buff_copycat_grace_period_desc",
			icon_data = {
				source = "perk",
				tree = 23,
				card = 7
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = false,
			should_show_progress = true,
			use_timer_progress = true,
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
		copycat_grace_cooldown = { -- temp invuln cooldown
			menu_source = "spec_copycat",
			sources = {
				temporary_property = {
					"mrwi_health_invulnerable"
				}
			},
			show_timer = true,
			show_value = false,
			text_id = "menu_kitr_buff_copycat_grace_period_cooldown_title",
			desc_id = "menu_kitr_buff_copycat_grace_period_cooldown_desc",
			icon_data = {
				source = "perk",
				tree = 23,
				card = 7
			},
			is_aced = false,
			is_basic = false,
			is_cooldown = true,
			should_show_progress = true,
			use_cooldown_color = true,
			use_timer_progress = true,
			menu_options = {
				enabled = true,
				timer_flashing_threshold = {
					default_value = 1,
					min = 0,
					max = 15,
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



-- misc/general buffs

local BuffHandlerWintersResistance = new_handler("winters_resistance")
function BuffHandlerWintersResistance:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil(value * 100))
	end
end

local BuffHandlerDamageAbsorption = new_handler("damage_absorption")
function BuffHandlerDamageAbsorption:get_value_display_string(value)
	if value then
		return string.format("x%i",math.ceil(value * 10))
	end
end
function BuffHandlerDamageAbsorption:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	
	local value = pm:damage_absorption()
	
	self:set_value(value)
end

local BuffHandlerDodgeChance = new_handler("dodge_chance")
function BuffHandlerDodgeChance:init(...)
	BuffHandlerDodgeChance.super.init(self,...)
	self._user_data = { cached_conceal = managers.blackmarket:_get_concealment_from_local_player() }
end
function BuffHandlerDodgeChance:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	local dmg_ext = player:character_damage()
	if not dmg_ext then 
		return
	end
	local mov_ext = player:movement()
	if not mov_ext then
		return
	end
	
	
	local detection_risk = self._user_data.cached_conceal
	
	-- duplicated dodge calculation from PlayerDamage
	local dodge_value = tweak_data.player.damage.DODGE_INIT or 0
	local armor_dodge_chance = pm:body_armor_value("dodge")
	local skill_dodge_chance = pm:skill_dodge_chance(mov_ext:running(),mov_ext:crouching(),mov_ext:zipline_unit(),false,detection_risk)
	-- base game doesn't seem to have the concealment check anymore?

	dodge_value = dodge_value + armor_dodge_chance + skill_dodge_chance

	if dmg_ext._temporary_dodge_t and dmg_ext._temporary_dodge_t > TimerManager:game():time() then
		dodge_value = dodge_value + dmg_ext._temporary_dodge
	end

	local smoke_dodge = 0
	local m_pos = mov_ext:m_pos()

	for _, smoke_screen in pairs(pm:smoke_screens()) do
		local in_smoke, variant, tweak_entry = smoke_screen:is_in_smoke(m_pos)

		if in_smoke then
			smoke_dodge = tweak_entry.dodge_chance

			break
		end
	end

	dodge_value = 1 - (1 - dodge_value) * (1 - smoke_dodge)
	
	self:set_value(dodge_value)
end
function BuffHandlerDodgeChance:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil(value * 100))
	end
end

local BuffHandlerCritChance = new_handler("crit_chance")
function BuffHandlerCritChance:init(...)
	BuffHandlerCritChance.super.init(self,...)
	self._user_data = { cached_conceal = managers.blackmarket:_get_concealment_from_local_player() }
end
function BuffHandlerCritChance:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	local value = pm:critical_hit_chance(self._user_data.cached_conceal)
	
	self:set_value(value)
end
function BuffHandlerCritChance:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil(value * 100))
	end
end

local BuffHandlerDamageResistance = new_handler("damage_resistance")
function BuffHandlerDamageResistance:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	local dmg_ext = player:character_damage()
	if not dmg_ext then 
		return
	end
	local value = 1 - pm:damage_reduction_skill_multiplier()
	
	self:set_value(value)
end
function BuffHandlerDamageResistance:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil(value * 100))
	end
end

local BuffHandlerFixedHealthRegen = new_handler("fixed_health_regen")
function BuffHandlerFixedHealthRegen:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	local dmg_ext = player:character_damage()
	if not dmg_ext or not dmg_ext._health_regen_update_timer then
		return 
	end
	
	local value = pm:fixed_health_regen()
	self:set_value(value)
	self:set_end_t(t + dmg_ext._health_regen_update_timer)
	
--	local time_rem = math.max(dmg_ext._health_regen_update_timer,0)
--	self:set_secondary_text(time_format_func(time_rem))
end
function BuffHandlerFixedHealthRegen:get_value_display_string(value)
	if value then
		return string.format("+%i",math.ceil(value * 100))
	end
end

local BuffHandlerPercentageHealthRegen = new_handler("health_regen")
function BuffHandlerPercentageHealthRegen:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	local dmg_ext = player:character_damage()
	if not dmg_ext or not dmg_ext._health_regen_update_timer then
		return 
	end
	
	local value = pm:health_regen()
	self:set_value(value)
	self:set_end_t(t + dmg_ext._health_regen_update_timer)
end
function BuffHandlerPercentageHealthRegen:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil(value * 100))
	end
end


-- mastermind buffs

local BuffHandlerCombatMedic = new_handler("combat_medic")
function BuffHandlerCombatMedic:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil((1 - value) * 100))
	end
end

local BuffHandlerQuickFix = new_handler("quick_fix")
function BuffHandlerQuickFix:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil((1 - value) * 100))
	end
end

local BuffHandlerPainkillers = new_handler("painkillers")
function BuffHandlerPainkillers:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil((1 - value) * 100))
	end
end

local BuffHandlerInspireBasic = new_handler("inspire_basic")
function BuffHandlerInspireBasic:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil((1 - value) * 100))
	end
end

local BuffHandlerHostageSituation = new_handler("hostage_situation")
function BuffHandlerHostageSituation:upd_poll_value(t,dt) -- todo need to change this to on num hostages changed hook
	local hostages = managers.groupai and managers.groupai:state():hostage_count() or 0
	local minions = managers.player:num_local_minions() or 0
	
	hostages = hostages + minions
	
	local hostage_max_num = tweak_data:get_raw_value("upgrades", "hostage_max_num", "health")
	
	if hostage_max_num then
		hostages = math.min(hostages, hostage_max_num)
	end
	self:set_value(hostages)
end
function BuffHandlerHostageSituation:get_value_display_string(value)
	if value then
		return string.format("xi",value)
	end
end

local BuffHandlerAggresiveReload = new_handler("aggressive_reload")
function BuffHandlerAggresiveReload:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil(value * 100))
	end
end

local BuffHandlerAmmoEfficiency = new_handler("ammo_efficiency")
function BuffHandlerAmmoEfficiency:get_value_display_string(value)
	if value then
		return string.format("x%i",value)
	end
end


-- enforcer buffs
local BuffHandlerUnderdog = new_handler("underdog")
function BuffHandlerUnderdog:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil((1 - value) * 100))
	end
end

local BuffHandlerDieHard = new_handler("die_hard")
--[[ -- not needed since i'm checking+setting the value manually in on_player_spawn()
function BuffHandlerDieHard:init(...)
	BuffHandlerDieHard.super.init(self,...)
	if managers.player and managers.player:has_category_upgrade("player","interacting_damage_multiplier") then
		self:set_value(managers.player:upgrade_value("player","interacting_damage_multiplier"))
	else
		-- the player doesn't have the upgrade, so remove the buff
		-- actually, no. i'm just gonna make this buff not persistent
		-- and manually check for the skill + add the buff in check_skills or whatever
		
		-- both of these are very hacky ways to remove this buff from the buff "efficiently"
		--self.upd_poll_value = function() return self._manager.BUFF_STATES.REMOVE end
		--self._manager:RemoveBuff(self._id)
	end
end
--]]
function BuffHandlerDieHard:upd_poll_value(t,dt)
	local pm = managers.player
	local state = pm:get_current_state()
	if not state then return self._manager.BUFF_STATES.REMOVE end
	
	local is_interacting = state:_interacting()
	if is_interacting ~= self:visible() then
		self:set_visible(is_interacting)
		return self._manager.BUFF_STATES.CHANGE
	else
		return self._manager.BUFF_STATES.RESUME
	end
end
function BuffHandlerDieHard:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil((1-value) * 100))
	end
end

local BuffHandlerScavenger = new_handler("scavenger")
function BuffHandlerScavenger:init(...) -- update the buff value on init, since it's actually set by a playermanager hook and is therefore technically inaccurate until the first kill
	BuffHandlerScavenger.super.init(self,...)
	local pm = managers.player
	if pm and pm._target_kills_double_drop then
		self:set_value(pm._target_kills_double_drop - (pm._num_kills % pm._target_kills_double_drop))
	end
end

local BuffHandlerFullyLoaded = new_handler("fully_loaded")
function BuffHandlerFullyLoaded:init(...)
	BuffHandlerFullyLoaded.super.init(self,...)
	
	local pm = managers.player
	self._user_data.upgrade_data = pm and pm:upgrade_value("player", "regain_throwable_from_ammo", nil)
	
	pm:register_message(Message.OnAmmoPickup, "kt_fullyloaded_listener", function(unit)
		if pm._coroutine_mgr:is_running("regain_throwable_from_ammo") then
			-- a 1-frame delay to this would probably work, to guarantee it runs after the original message registered by the vannilla coroutine
			-- then i wouldn't need the upd poll function
			self:set_value(self:value() + self._user_data.upgrade_data.chance_inc)
		else
			self:set_value(self._user_data.upgrade_data.chance)
		end
	end)
end
function BuffHandlerFullyLoaded:upd_poll_value(...) -- doesn't use chk visible
	-- check coroutine running; if not, then it probably just proc'd
	local visible = true
	if managers.player then
		if managers.player:got_max_grenades() then
			visible = self._buff_settings.always_show_persistent
		elseif not managers.player._coroutine_mgr:is_running("regain_throwable_from_ammo") then
			local value = self._user_data.upgrade_data.chance
			if value and self:value() ~= value then
				self:set_value(value)
			end
		end
	end
	
	if visible ~= self:visible() then
		self:set_visible(visible)
		return self._manager.BUFF_STATES.CHANGE
	end
	
	return self._manager.BUFF_STATES.RESUME
end
function BuffHandlerFullyLoaded:pre_destroy(...)
	BuffHandlerFullyLoaded.super.pre_destroy(self,...)
	local pm = managers.player
	if pm then
		pm:unregister_message(Message.OnAmmoPickup, "kt_fullyloaded_listener")
	end
end
function BuffHandlerFullyLoaded:get_value_display_string(value)
	if value then
		return string.format("%i%%",math.ceil(value * 100))
	end
end

-- technician buffs
local BuffHandlerLocknLoad = new_handler("lock_n_load")
function BuffHandlerLocknLoad:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil((value-1) * 100))
	end
end

-- ghost buffs
local BuffHandlerSixthSense = new_handler("sixth_sense")
function BuffHandlerSixthSense:init(...)
	BuffHandlerSixthSense.super.init(self,...)
	
	self._user_data.interval_start = tweak_data.player.omniscience.start_t
	self._user_data.interval_repeat = tweak_data.player.omniscience.interval_t
	
	-- tracks current interval
	self:set_total_t(self._user_data.interval_start)
	self._user_data._last_t = 0
end
function BuffHandlerSixthSense:upd_poll_value(t,dt) -- doesn't use chk visible
	local pm = managers.player
	local player = pm:local_player()
	local mov_ext = alive(player) and player:movement()
	local state = mov_ext and mov_ext:current_state()
	if not state then
		return
	end
	
	-- don't need this check, as a separate hook removes the buff if/when the heist goes loud
--	if not managers.groupai:state():whisper_mode() then
--		return self._manager.BUFF_STATES.REMOVE
--	end
	
	local next_t = state._state_data.omniscience_t
	if next_t then
		local time_rem = math.max(next_t - t,0)
		
		-- kind of a janky way of guessing the current interval size
		if next_t > self._user_data._last_t then
			-- assume timer was refreshed
			if time_rem > self._user_data.interval_repeat then
				self._user_data._interval = self._user_data.interval_start
			else
				self._user_data._interval = self._user_data.interval_repeat
			end
		end
		self._user_data._last_t = next_t
		
		if self._buff_settings.timer_enabled then
			local time_format_func = self._clbk_format_time
			self:set_secondary_text(time_format_func(time_rem))
		end
		
		self:set_progress(time_rem/self._user_data._interval)
		
		if not self:visible() then
			self:set_visible(true)
			return self._manager.BUFF_STATES.CHANGE
		end
	else
		local visible = self._buff_settings.always_show_persistent

		self:set_progress(1)
		if self._buff_settings.timer_enabled then
			self:set_secondary_text("...")
		end
		
		if self:visible() ~= visible then
			self:set_visible(visible)
			return self._manager.BUFF_STATES.CHANGE
		end
		
	end
	
	-- no stacks,
	-- and don't check timer since we're handling all that here
	return self._manager.BUFF_STATES.RESUME
end

local BuffHandlerSecondWind = new_handler("second_wind")
function BuffHandlerSecondWind:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil((value-1) * 100))
	end
end

local BuffHandlerUnseenStrike = new_handler("unseen_strike")
function BuffHandlerUnseenStrike:upd_timer(t,dt,...)
	if self._user_data.proc_end_t and self._user_data.proc_total_t then
		local time_rem = math.max(0,self._user_data.proc_end_t-t)
		self:set_progress(time_rem/self._user_data.proc_total_t)
		if time_rem == 0 then
			self._user_data.proc_end_t = nil
			self._user_data.proc_total_t = nil
		end
	end
	
	return BuffHandlerUnseenStrike.super.upd_timer(self,t,dt,...)
end
function BuffHandlerUnseenStrike:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil((value-1) * 100))
	end
	return ""
end

-- fugitive buffs
local BuffHandlerDesperado = new_handler("desperado")
function BuffHandlerDesperado:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil((1 - value) * 100))
	end
end

local BuffHandlerTriggerHappy = new_handler("trigger_happy")
function BuffHandlerTriggerHappy:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil((value-1) * 100))
	end
end

--[[ messiah; doesn't need the value display format since i have the value display disabled
local BuffHandlerMessiah = new_handler("messiah")
function BuffHandlerMessiah:get_value_display_string(value)
	if value then
		return string.format("x%i",value)
	end
end
--]]

local BuffHandlerDireNeed = new_handler("dire_need")
function BuffHandlerDireNeed:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	
	local dmg_ext = player:character_damage()
	if not dmg_ext then 
		return
	end
	
	if dmg_ext:is_regenerating_armor() then
		-- effectively pause timer
		self._end_t = t + self._time_rem
		return self._manager.BUFF_STATES.RESUME
	end
	return self:upd_timer(t,dt)
end


local BuffHandlerBloodthirstBasic = new_handler("bloodthirst_basic")
function BuffHandlerBloodthirstBasic:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil((value - 1) * 100))
	end
end

local BuffHandlerBloodthirstAced = new_handler("bloodthirst_aced")
function BuffHandlerBloodthirstAced:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil((value - 1) * 100))
	end
end

local BuffHandlerBerserkerBasic = new_handler("berserker_basic")
--[[ old polling-based buff checking
function BuffHandlerBerserkerBasic:init(...) -- update the buff value on init, since it's actually set by a playermanager hook and is therefore technically inaccurate until the first kill
	BuffHandlerBerserkerBasic.super.init(self,...)
	local pm = managers.player
	self._user_data = {
		ranged_upgrade_level = pm:has_category_upgrade("player","damage_health_ratio_multiplier"),
		melee_upgrade_level = pm:has_category_upgrade("player","melee_damage_health_ratio_multiplier")
	}
end
function BuffHandlerBerserkerBasic:upd_poll_value(t,dt)
	
	
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	local dmg_ext = player:character_damage()
	if not dmg_ext then 
		return
	end
	
	local health_ratio = dmg_ext:health_ratio()
	local value = pm:get_damage_health_ratio(health_ratio)
	self:set_value(value)
--	self._value = value
--	local display_string = self:get_value_display_string(value)
	
	
--	if self._user_data.ranged_upgrade_level then end
	
	
	
	if self._buff_settings.always_show_persistent then
		return self._manager.BUFF_STATES.RESUME
	else
		local visible = value > 0
		if visible ~= self:visible() then
			self:set_visible(visible)
			return self._manager.BUFF_STATES.CHANGE
		else
			-- no timer
			return self._manager.BUFF_STATES.RESUME
		end
	end
end
--]]
function BuffHandlerBerserkerBasic:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil(value * 100))
	end
end

local BuffHandlerBerserkerAced = new_handler("berserker_aced")
function BuffHandlerBerserkerAced:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil(value * 100))
	end
end


---------------------------- perk decks

-- infiltrator
local BuffHandlerOverdogResist = new_handler("overdog_resist")
function BuffHandlerOverdogResist:get_value_display_string(value)
	if value then
		return string.format("%i%%",(1-value) * 100)
	end
end

local BuffHandlerOverdogMelee = new_handler("overdog_melee")
--[[ custom poll method for compatibility, if i decide the playerstandard hook isn't worth it
function BuffHandlerOverdogMelee:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm:local_player()
	local mov_ext = alive(player) and player:movement()
	local state = mov_ext and mov_ext:current_state()
	if not state then
		return
	end
	
	local visible
	local data = state._state_data.stacking_dmg_mul and state._state_data.stacking_dmg_mul.melee
	if data then
		local end_t = data[1]
		local mul = data[2]
		if end_t and mul then
			self:set_value(mul)
			self:set_end_t(end_t)
			return
		end
	end
	return self._manager.BUFF_STATES.REMOVE
end--]]
function BuffHandlerOverdogMelee:get_value_display_string(value)
	if value then
		return string.format("%ix",value * 100)
	end
end

local BuffHandlerBasicCloseCombat = new_handler("basic_close_combat")
function BuffHandlerBasicCloseCombat:recreate_gui(gui_index,...)
	-- update icon to highest applicable card
	local gui_item = BuffHandlerBasicCloseCombat.super.recreate_gui(self,gui_index,...)
	if gui_item then
		local stm = managers.skilltree
		local spec_index = Application:digest_value(stm._global.specializations.current_specialization, false)
		if spec_index == 8 then -- infiltrator
			local current_tier = stm:current_specialization_tier()
			local tier
			if current_tier >= 7 then
				tier = 7
			elseif current_tier >= 5 then
				tier = 5
			else
				tier = 3
			end
			
			local texture,rect,name_id = self.get_specialization_icon_data_by_tier(spec_index,tier,false)
			if texture then
				gui_item:set_icon_texture(texture,rect)
			end
			if name_id then
				gui_item:set_name_text(managers.localization:text(name_id))
			end
		end
	end
	return gui_item
end
function BuffHandlerBasicCloseCombat:get_value_display_string(value)
	if value then
		return string.format("%i%%",(1-value) * 100)
	end
end


-- grinder
local BuffHandlerHistamine = new_handler("histamine")
function BuffHandlerHistamine:init(...)
--	self._stacks_max = 3
--	self._stacks_current = 3
	BuffHandlerHistamine.super.init(self,...)
--	self._user_data.doh_stacks = {}
	self._user_data.stacking_cooldown = tweak_data.upgrades.damage_to_hot_data.stacking_cooldown
end
function BuffHandlerHistamine:recreate_gui(gui_index,...)
	-- update icon to highest applicable card
	local gui_item = BuffHandlerHistamine.super.recreate_gui(self,gui_index,...)
	if gui_item then
		local stm = managers.skilltree
		local spec_index = Application:digest_value(stm._global.specializations.current_specialization, false)
		if spec_index == 11 then -- grinder
			local current_tier = stm:current_specialization_tier()
			local tier
			
			if current_tier >= 9 then
				tier = 9
			elseif current_tier >= 7 then
				tier = 7
			elseif current_tier >= 5 then
				tier = 5
			elseif current_tier >= 3 then
				tier = 3
			else
				tier = 1
			end
			
			local texture,rect,name_id = self.get_specialization_icon_data_by_tier(spec_index,tier,false)
			if texture then
				gui_item:set_icon_texture(texture,rect)
			end
			if name_id then
				gui_item:set_name_text(managers.localization:text(name_id))
			end
		end
	end
	return gui_item
end
function BuffHandlerHistamine:upd_poll_value(t,dt) -- doesn't use chk visible
	
-- stacks are updated from TimerManager:game():time(), hopefully that's the same thing
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	local dmg_ext = player:character_damage()
	if not dmg_ext then 
		return
	end
	
	--local max_stacks = managers.player:upgrade_value("player", "damage_to_hot_extra_ticks", 0)
	
	local hot_stacks = dmg_ext._damage_to_hot_stack
	local num_stacks = #hot_stacks
	local has_stacks = num_stacks > 0 
	local visible = has_stacks or self._buff_settings.always_show_persistent
	if has_stacks then
		if self._buff_settings.timer_enabled then
			local tick_time = dmg_ext._doh_data.tick_time or 1
			local max_stack_time = tick_time * (dmg_ext._doh_data.total_ticks + 2)
			local time_rem = 0
			for i,doh in ipairs(hot_stacks) do 
				if doh.ticks_left then 
					local stack_end_t = ((doh.ticks_left - 1) * tick_time) + doh.next_tick
					local this_time_rem = stack_end_t - t
					time_rem = math.max(time_rem,this_time_rem)
					local id = string.match(tostring(doh),"%x+$") -- tostring(doh)
					if this_time_rem > 0 then
						self:add_stack(id,{end_t = stack_end_t,total_t = max_stack_time})
					end
				end
			end
			
			local time_format_func = self._clbk_format_time
			if time_rem > 0 then
				self:set_secondary_text(time_format_func(time_rem))
			else
				self:set_secondary_text("")
			end
		end
	end
	
	
	local next_allowed_doh_t = pm._next_allowed_doh_t
	if next_allowed_doh_t and next_allowed_doh_t > t then
		self:set_progress((next_allowed_doh_t - t) / self._user_data.stacking_cooldown)
	else
		self:set_progress(0)
	end
	
	-- upd stack expiry
	
	if num_stacks ~= self:value() then
		self:set_value(num_stacks)
	end
	-- don't update timer since we have our own timer thing going on here
	self:upd_stacks(t,dt)
	return self:upd_chk_visible(t,dt)
end
function BuffHandlerHistamine:get_value_display_string(value)
	if value then
		return string.format("x%i",value)
	end
end


-- yakuza
local BuffHandlerKoiIrezumi = new_handler("koi_irezumi")
function BuffHandlerKoiIrezumi:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil(value * 100))
	end
end

local BuffHandlerHebiIrezumi = new_handler("hebi_irezumi")
function BuffHandlerHebiIrezumi:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.ceil(value * 100))
	end
end


-- ex-president
local BuffHandlerPointBreak = new_handler("point_break")
-- max is set elsewhere, from a playermanager hook
function BuffHandlerPointBreak:is_value_at_threshold_maximum()
	local value = self._value
	if value and self._user_data.max and value >= self._user_data.max then
		return true
	end
	return false
end
function BuffHandlerPointBreak:get_value_display_string(value)
	if value then
		return string.format("x%i",math.ceil(value * 10))
	end
end

--[[ perfect line (unused)
local BuffHandlerPerfectLine = new_handler("perfect_line")
function BuffHandlerPerfectLine:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	local dmg_ext = player:character_damage()
	if not dmg_ext then 
		return
	end
	
	local value = dmg_ext._regenerate_speed
	if value ~= self:value() then
		local visible
		if value and value ~= 1 then
			self:set_value(value)
			visible = true
		else
			self:set_value(1)
			visible = self._buff_settings.always_show_persistent
		end
		
		if visible ~= self:visible() then
			self:set_visible(visible)
			return self._manager.BUFF_STATES.CHANGE
		end
	end

	
	return self._manager.BUFF_STATES.RESUME
end
function BuffHandlerPerfectLine:get_value_display_string(value)
	if value then
		return string.format("x%0.2f",value)
	end
end
--]]


-- maniac
local BuffHandlerHysteria = new_handler("hysteria")
function BuffHandlerHysteria:init(...)
	BuffHandlerHysteria.super.init(self,...)
	self._user_data.max = tweak_data.upgrades.max_total_cocaine_stacks or 600
end
function BuffHandlerHysteria:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	
	local local_peer_id = managers.network:session() and managers.network:session():local_peer():id()
	if not local_peer_id then
		return
	end
	
	local hysteria_decay_t = pm._damage_dealt_to_cops_decay_t
	if hysteria_decay_t then
		local time_rem = math.max(0,hysteria_decay_t - t)
		self:set_progress(time_rem / tweak_data.upgrades.cocaine_stacks_decay_t)
	end
	
	local hysteria_convert_t = pm._damage_dealt_to_cops_t
	if hysteria_convert_t then
		if self._buff_settings.timer_enabled then
			local time_rem = math.max(0,hysteria_convert_t - t)
			local time_format_func = self._clbk_format_time
			self:set_secondary_text(time_format_func(time_rem))
		end
	end
	
	local data = pm:get_synced_cocaine_stacks(local_peer_id)
	if data and data.amount then
		self:set_value(data.amount)
	end
	
	-- don't check timer or stacks
	
	return self:upd_chk_visible(t,dt)
end
function BuffHandlerHysteria:get_value_display_string(value)
	if value then
		return string.format("x%i",value)
	end
end
function BuffHandlerHysteria:is_value_at_threshold_maximum()
	local value = self._value
	if value and self._user_data.max and value >= self._user_data.max then
		return true
	end
	return false
end


-- anarchist
local BuffHandlerBlitzkriegBop = new_handler("blitzkrieg_bop")
function BuffHandlerBlitzkriegBop:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	
	local dmg_ext = player:character_damage()
	if not dmg_ext then 
		return
	end
	
	local data = dmg_ext._armor_grinding
	if data and data ~= 0 then
		local time_rem = math.max(0,data.target_tick - data.elapsed)
		self:set_end_t(time_rem + t)
		self:set_total_t(data.target_tick)
		--[[
		self:set_progress(time_rem / data.target_tick)
		if self._buff_settings.timer_enabled then
			local time_format_func = self._clbk_format_time
			self:set_secondary_text(time_format_func(time_rem))
		end
		--]]
	end
end
function BuffHandlerBlitzkriegBop:get_value_display_string(value)
	if value then
		return string.format("x%i",value * 10)
	end
end

local BuffHandlerLustForLife = new_handler("lust_for_life")
-- i'd prefer to use an on-damage event but there's no guarantee it will consistently run before or after the original hook
-- so i guess uh. i'll just poll it.
function BuffHandlerLustForLife:upd_poll_value(t,dt)
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	
	local dmg_ext = player:character_damage()
	if not dmg_ext then 
		return
	end
	
	
	local visible = self._buff_settings.always_show_persistent
	local data = dmg_ext._damage_to_armor
	if data then
		local total_t = data.target_tick
		local elapsed = math.max(0,t - data.elapsed)
		if elapsed <= total_t then
			local time_rem = total_t - elapsed
			self:set_progress(time_rem / total_t)
			self:set_end_t(t + time_rem)
			self:set_total_t(total_t)
		end
	end
end
function BuffHandlerLustForLife:get_value_display_string(value)
	if value then
		return string.format("x%i",value * 10)
	end
end


-- biker
local BuffHandlerProspect = new_handler("prospect")
function BuffHandlerProspect:init(...)
	BuffHandlerProspect.super.init(self,...)
	self._user_data.max = tweak_data.upgrades.wild_trigger_time or 30
end
function BuffHandlerProspect:upd_chk_visible(t,dt,...)
	if self._num_stacks <= 0 then
		return self._manager.BUFF_STATES.REMOVE
	end
	return BuffHandlerProspect.super.upd_chk_visible(self,t,dt,...)
end
function BuffHandlerProspect:get_value_display_string(value)
	if value then
		return string.format("x%i",value)
	end
end
function BuffHandlerProspect:is_value_at_threshold_maximum()
	local value = self._value
	if value and self._user_data.max and value >= self._user_data.max then
		return true
	end
	return false
end


-- kingpin
local BuffHandlerKingpinInjector = new_handler("kingpin_injector")
function BuffHandlerKingpinInjector:get_value_display_string(value)
	if value then
		return string.format("x%i",math.floor(value * 100))
	end
end


-- sicario
local BuffHandlerSicarioSmokeBomb = new_handler("sicario_smoke_bomb")
function BuffHandlerSicarioSmokeBomb:upd_poll_value(t,dt)
	local visible,time_rem
	
	local pm = managers.player
	if not pm then
		visible = false
	else
		local player = pm:local_player()
		local mov_ext = alive(player) and player:movement()
		if not mov_ext then
			visible = false
		else
			local m_pos = mov_ext:m_pos()

			for _, smoke_screen in pairs(pm:smoke_screens()) do
				local in_smoke, variant, tweak_entry = smoke_screen:is_in_smoke(m_pos)

				if in_smoke then
					self:set_value(tweak_entry.dodge_chance)
					
					if smoke_screen._timer then
						time_rem = smoke_screen._timer
					end
					
					visible = true
					break
				end
			end
		end
	end
	
	if self._buff_settings.timer_enabled then
		if time_rem then
			local time_format_func = self._clbk_format_time
			if time_format_func then
				self:set_secondary_text(time_format_func(time_rem))
			end
		end
	else
		self:set_secondary_text("")
	end
	
	if visible ~= self:visible() then
		self:set_visible(visible)
		return self._manager.BUFF_STATES.CHANGE
	else
		return self._manager.BUFF_STATES.RESUME
	end
end
function BuffHandlerSicarioSmokeBomb:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.floor(value * 100))
	end
end

local BuffHandlerTwitch = new_handler("twitch")
function BuffHandlerTwitch:upd_chk_visible(t,dt)
	local visible = self._end_t or self._value ~= 0
	if visible ~= self:visible() then
		self:set_visible(visible)
		return self._manager.BUFF_STATES.CHANGE
	end
	
	return self._manager.BUFF_STATES.RESUME
end

function BuffHandlerTwitch:get_value_display_string(value)
	if value then
		if value >= 0 then
			return string.format("%+i%%",math.floor(value * 100))
		else
			return string.format("%i%%",math.ceil(value * 100))
		end
	end
end

-- stoic
local BuffHandlerDelayedDamage = new_handler("delayed_damage")
function BuffHandlerDelayedDamage:upd_poll_value(t,dt)
	if self._user_data and self._user_data.auto_shrug_t then
		self:set_progress((self._user_data.auto_shrug_t - t) / self._user_data.auto_shrug_delay)
	end
	
	local pm = managers.player
	local player = pm and pm:local_player()
	if not alive(player) then
		return
	end
	
	local dmg_ext = player:character_damage()
	if not dmg_ext then 
		return
	end
	
	local delayed_damage = dmg_ext._delayed_damage
	local chunks = delayed_damage and delayed_damage.chunks
	if chunks then
		local num_stacks = #chunks
		if num_stacks > 0 then
			local total_damage = 0			
			for _,chunk in pairs(chunks) do 
				total_damage = total_damage + chunk.remaining
			end
			self:set_value(total_damage)
		end
	end
end
function BuffHandlerDelayedDamage:get_value_display_string(value)
	if value then
		return string.format("x%i",math.floor(value * 10))
	end
end

-- tag team
local BuffHandlerTagTeamOwner = new_handler("tag_team_owner")
	-- the helper version has a lovely "end_tag_team" message synced from the tagteam owner so i don't need the poll value for that one
function BuffHandlerTagTeamOwner:upd_poll_value(t,dt)
	local pm = managers.player
	if not pm._coroutine_mgr:is_running("tag_team") then
		return self._manager.BUFF_STATES.REMOVE
	end
end

-- hacker
local BuffHandlerKluge = new_handler("kluge")
function BuffHandlerKluge:get_value_display_string(value)
	if value then
		return string.format("+%i%%",math.floor(value * 100))
	end
end



return data