-- ui element for each item
--local
BuffItemGui = blt_class()

BuffItemGui.STYLE = {
	panel_width = 256,
	panel_height = 32,
	timer_max_width = 40,
	icon_max_width = 24,
	icon_max_height = 24,
	icon_hor_spacer = 2,
	icon_halign = "left",
	icon_valign = "center",
	icon_blend_mode = "normal",
	cooldown_texture = "guis/textures/pd2/hud_cooldown_timer", -- guis/textures/pd2/icon_conflict or guis/textures/pd2/none_icon or guis/textures/pd2/hud_cooldown_timer
	cooldown_rect = nil,
	name_hor_spacer = 4,
	name_label_halign = "left",
	name_label_valign = "center",
	name_label_font = tweak_data.hud.medium_font,
	name_label_font_size = 16,
	name_label_blend_mode = "normal",
	name_label_alpha = 1,
	name_label_visible = true,
	name_label_align_to_icon = true,
	stacks_h = 10,
	stacks_margin_hor = 4,
	stack_ghost_alpha = 0.15,
	primary_label_halign = "left",
	primary_label_valign = "center",
	primary_label_font = tweak_data.hud.medium_font,
	primary_label_font_size = 16,
	primary_label_blend_mode = "normal",
	primary_label_alpha = 1,
	secondary_label_halign = "right",
	secondary_label_valign = "center",
	secondary_label_font = tweak_data.hud.medium_font_noshadow,
	secondary_label_font_size = 16,
	secondary_label_blend_mode = "normal",
	secondary_label_alpha = 1,
	reversed_color_scheme = false,
	primary_bg_blend_mode = "normal",
	primary_bg_alpha = 0.66,
	primary_bg_visible = false,
	
	margin_small = 2,
	margin_medium = 4
}

BuffItemGui.COLOR_PAYDAY_BLUE = Color("3fa2f8") -- 4170488 --Color(63/255,162/255,248/255) -- aka 3fa2f8 -- aka 4170488

function BuffItemGui:init(id,params,parent_panel)
	self._animthread_sort = nil
	self._anim_threads = {}
	
	-- these are actually (re)set in recreate_panel, since they represent visual elements and not data
	self._stack_order = {} -- [position] = [id]; NOT A LIST, can have gaps
	self._num_stacks = 0 -- functionally size of _stack_order
	
	self._visible = params.visible ~= false -- this is really just for caching the animation state of the gui
	self._stacks_max = 0 -- only used to track the number of stack guis so they can be deleted
	
	self:recreate_panel(id,params,parent_panel)
end

-- todo delete prev panel; nts id should be concatenation of id and secondary identifier (peer_id) if any
function BuffItemGui:recreate_panel(id,params,parent_panel)
	self._stack_order = {}
	self._num_stacks = 0
	
	local texture_data = params.texture_data
	local style = self.STYLE
	local icon_color = params.icon_color or Color.white -- param.icon_color isn't used but just in case
	local name_color = params.name_color or Color.white -- only changed for cooldowns atm
	local primary_color = params.primary_color or self.COLOR_PAYDAY_BLUE
	local secondary_color = params.secondary_color or self.COLOR_PAYDAY_BLUE
	local texture,texture_rect
	
	local name_text = params.name_text
	local primary_text = params.primary_text
	local secondary_text = params.secondary_text
	
	local aced = params.aced
	
	local panel = parent_panel:panel({
		name = id,
		w = style.panel_width,
		h = style.panel_height,
		visible = self._visible
	})
	self._panel = panel
	
	local icon_frame = panel:panel({
		name = "icon_frame",
		w = style.icon_max_width,
		h = style.icon_max_height,
		layer = nil
	})
	
	local aced_icon = icon_frame:bitmap({
		name = "aced_icon",
		texture = "guis/textures/pd2/skilltree_2/ace_symbol",
		blend_mode = "add",
		w = style.icon_max_width,
		h = style.icon_max_height,
		valign = "grow",
		halign = "grow",
		color = tweak_data.screen_colors.button_stage_2,
		visible = aced,
		layer = 0
	})
	self._aced_icon = aced_icon
	aced_icon:set_center_y(icon_frame:h()/2)
	
	icon_frame:set_center_y(panel:h()/2)
	self._icon_frame = icon_frame
	local icon = icon_frame:bitmap({
		name = "icon",
		x = 0,
		y = 0,
		w = style.icon_max_width,
		h = style.icon_max_height,
		valign = "grow",
		halign = "grow",
		texture = texture_data.texture,
		texture_rect = texture_data.texture_rect,
		color = icon_color,
		blend_mode = style.icon_blend_mode,
		alpha = 1,
		visible = true,
		layer = 1
	})
	self._icon = icon
	
	self._cooldown_texture = icon_frame:bitmap({ -- indicator for cooldown display
		name = "cooldown_texture",
		x = 0,
		y = 0,
		w = style.icon_max_width,
		h = style.icon_max_height,
		valign = "grow",
		halign = "grow",
		texture = style.cooldown_texture,
		texture_rect = style.cooldown_rect,
		render_template = "VertexColorTexturedRadial",
		color = Color(0,1,1),
		alpha = 1,
		visible = params.cooldown,
		layer = 2
	})
	
	-- should be used for buff name
	local name_label = panel:text({
		name = "name_label",
		text = name_text,
		font = style.name_label_font,
		font_size = style.name_label_font_size,
		x = icon_frame:right() + style.margin_small,
		align = style.name_label_halign,
		vertical = style.name_label_valign,
		valign = "grow",
		halign = "grow",
		color = name_color,
		blend_mode = style.name_label_blend_mode,
		alpha = style.name_label_alpha,
		layer = 2
	})
	self._name_label = name_label
	
	local stacks_panel = panel:panel({
		name = "stacks_panel",
		w = 1, -- reset on set stack max
		h = style.stacks_h,
		y = panel:h() - style.stacks_h,
		layer = 3,
		visible = true
	})
	self._stacks_panel = stacks_panel
	
	-- should be used for buff stacks/value (if any)
	local primary_label = panel:text({
		name = "primary_label",
		text = primary_text,
		font = style.primary_label_font,
		font_size = style.primary_label_font_size,
		x = 0,
		align = style.primary_label_halign,
		vertical = style.primary_label_valign,
		valign = "grow",
		halign = "grow",
		color = primary_color,
		blend_mode = style.primary_label_blend_mode,
		alpha = style.primary_label_alpha,
		layer = 2
	})
	self._primary_label = primary_label
	
	-- should be used for buff timer (if any)
	local secondary_label = panel:text({
		name = "secondary_label",
		text = secondary_text,
		font = style.secondary_label_font,
		font_size = style.secondary_label_font_size,
		x = icon_frame:right() + style.margin_small,
		align = style.secondary_label_halign,
		vertical = style.secondary_label_valign,
		valign = "grow",
		halign = "grow",
		color = secondary_color,
		blend_mode = style.secondary_label_blend_mode,
		alpha = style.secondary_label_alpha,
		layer = 2
	})
	self._secondary_label = secondary_label
	
	if params.progress then
		self:set_progress(params.progress)
	end
	
	--local _x,_y,_w,_h = text_1:text_rect()
	
	--[[
	local text_bg_rect = panel:rect({
		name = "text_bg_rect",
		x = _x - margin,
		y = _y - margin,
		w = _w + margin + margin,
		h = _h + margin + margin,
		color = Color.black,
		blend_mode = "normal",
		alpha = 0.75,
		visible = true,
		layer = 1
	})
	--]]
	
	self:align_labels()
	
end

function BuffItemGui:set_aced(state)
	self._aced_icon:set_visible(state)
end
function BuffItemGui:set_icon_color(color)
	self._icon:set_color(color)
end
function BuffItemGui:set_icon_texture(texture,texture_rect)
	if alive(self._icon) then
		if texture_rect then
			self._icon:set_image(texture,unpack(texture_rect))
		else
			self._icon:set_image(texture)
		end
	end
end
function BuffItemGui:set_name_text(s,do_realign)
	self._name_label:set_text(s)
	if do_realign then
		self:align_labels()
	end
end
function BuffItemGui:set_primary_text(s,do_realign)
	self._primary_label:set_text(s)
	if do_realign then
		self:align_labels()
	end
end
function BuffItemGui:set_secondary_text(s,do_realign)
	self._secondary_label:set_text(s)
	if do_realign then
		self:align_labels()
	end
end
function BuffItemGui:set_primary_text_color(color)
	self._primary_label:set_color(color)
end
function BuffItemGui:set_secondary_text_color(color)
	self._secondary_label:set_color(color)
end
function BuffItemGui:align_labels()
	local style = self.STYLE
	local timer_max_width = style.timer_max_width
	self._secondary_label:set_x(timer_max_width-self._panel:w()) -- timer on the left, right-aligned
	self._icon_frame:set_x(timer_max_width + style.icon_hor_spacer) -- to the right of the timer (even if it is invisible)
	
	local name_left = self._icon_frame:right() + style.name_hor_spacer
	self._name_label:set_x(name_left) -- to the right of the icon
	
	local x1,y1,w1,h1 = self._name_label:text_rect()
	self._primary_label:set_x(self._name_label:x() + w1 + style.margin_medium) -- value to the right of the text
	
	self._stacks_panel:set_x(name_left)
	
end

function BuffItemGui:add_stack(id,data)
	local stacks_panel = self._stacks_panel
	local stack_size = self.STYLE.stacks_h
	local stacks_margin_hor = self.STYLE.stacks_margin_hor
	local stack_w_bound = stack_size + stacks_margin_hor
	if alive(stacks_panel) then
		local index = 0
		local num_stacks = self._num_stacks + 1
		for i=1,num_stacks,1 do 
			if not self._stack_order[i] then
				-- found gap, insert into this visual position
				self._stack_order[i] = id
				index = i - 1
				self._num_stacks = num_stacks
				break
			end
		end
		
		local new_stack = stacks_panel:panel({
			name = tostring(id),
			x = index * stack_w_bound,
			y = stacks_panel:h() - stack_size,
			w = stack_size,
			h = stack_size,
			layer = 2
		})
		stacks_panel:set_w(stack_w_bound * num_stacks)
		new_stack:bitmap({
			name = "icon",
			texture = "guis/textures/circlefill",
			texture_rect = {
				48,48,16,16
			},
			valign = "grow",
			halign = "grow",
			w = stack_size,
			h = stack_size,
--			render_template = "VertexColorTexturedRadial",
--			color = Color(1,1,1),
			color = data.color,
			layer = 2
		})
		new_stack:bitmap({
			name = "ghost",
			texture = "guis/textures/circlefill",
			texture_rect = {
				48,48,16,16
			},
			valign = "grow",
			halign = "grow",
			w = stack_size,
			h = stack_size,
			alpha = self.STYLE.stack_ghost_alpha,
			layer = 2
		})
		
		self:_set_stack_progress(new_stack,data.progress)
	end
end
function BuffItemGui:remove_stack(id)
	for i,_id in pairs(self._stack_order) do 
		if id == _id then
			self._stack_order[i] = nil
			self._num_stacks = self._num_stacks - 1
			break
		end
	end
	
	local stacks_panel = self._stacks_panel
	if alive(stacks_panel) then
		local child = stacks_panel:child(tostring(id))
		if alive(child) then
			stacks_panel:remove(child)
		end
	end
end
function BuffItemGui:clear_stacks()
	self._num_stacks = 0
	for i,id in pairs(self._stack_order) do 
		self._stack_order[i] = nil
	end
	if alive(self._stacks_panel) then
		self._stacks_panel:clear()
	end
end
function BuffItemGui:set_stack_color(id,color)
	if alive(self._stacks_panel) then
		local stack = self._stacks_panel:child(tostring(id))
		if alive(stack) then
			stack:child("icon"):set_color(color)
		end
	end
end
function BuffItemGui:set_stack_progress(id,progress)
	if alive(self._stacks_panel) then
		local stack = self._stacks_panel:child(tostring(id))
		if alive(stack) then
			return self:_set_stack_progress(stack,progress)
		end
	end
end
function BuffItemGui:_set_stack_progress(stack,progress)
	if progress and progress > 0 then
		local i = math.floor(math.clamp(progress,0,1) * 16)
		local texture,rect = tweak_data.hud_icons:get_icon_data("icon_circlefill" .. i)
		if texture then
			stack:child("icon"):set_image(texture,unpack(rect))
		end
	end
end
function BuffItemGui:set_stacks_visible(state)
	if alive(self._stacks_panel) then
		self._stacks_panel:set_visible(state)
	end
end



function BuffItemGui:set_preview_area_visible(state)
	-- actually create/delete the debug objects instead of hiding/showing them
	-- since they won't be visible 99% of the time,
	-- so no need to take up memory saving them
	local debug_area = alive(self._panel) and self._panel:child("debug_area")
	if state then
		if not alive(debug_area) then
			local debug_area = self._panel:rect({
				name = "debug_area",
				layer = -100,
				alpha = 0.2,
				color = Color(math.random(),math.random(),1)
			})
		end
	else
		if alive(debug_area) then
			self._panel:remove(debug_area)
		end
	end
	
end

function BuffItemGui:animate_move(x,y)
	--self:animate(self._panel,"panel_fadein",self._animate_fade,0,1,0.15)
	log("not implemented!")
end


function BuffItemGui:animate_wait(o,name,duration,cb,...)
	if not self._anim_threads[name] then 
		local wrap_clbk_done = function()
			self:stop_animate(o,name)
			if cb then cb() end
		end
		self._anim_threads[name] = o:animate(self._animate_wait,wrap_clbk_done,duration,...)
	else
--		log("Thread already exists",self._panel:name(),name)
	end
end

function BuffItemGui:animate(o,name,anim_func,...)
	--self.stop_animate(o,name)
	if not self._anim_threads[name] then -- or not coroutine.running(self._anim_threads[name])then
--		log("Animating",self._panel:name(),"name",name,"anim_func",anim_func)
		local clbk_done = function()
			self:stop_animate(o,name) -- callback(self,self,"stop_animate")
			-- log("Thread stopped",self._panel:name(),name)
		end
		self._anim_threads[name] = o:animate(anim_func,clbk_done,...)
	else
--		log("Thread already exists",self._panel:name(),name)
	end
end

function BuffItemGui:remove_anim_thread(id)
	if self._anim_threads[id] then
		self._anim_threads[id] = nil
	end
end

function BuffItemGui:stop_animate(o,id)
	if id and self._anim_threads[id] then
		o:stop(self._anim_threads[id])
		self._anim_threads[id] = nil
		return true
	end
	return false
end

function BuffItemGui:set_primary_text_flash(frequency)
	if frequency ~= false then
		self:animate(self._primary_label,"primary_flash",self._animate_flash,0.5,1,(frequency or 1) * 90,math.huge)
	else
		self._primary_label:set_alpha(1)
	end
end

function BuffItemGui:set_secondary_text_flash(frequency)
	if frequency ~= false then
		self:animate(self._secondary_label,"secondary_flash",self._animate_flash,0.5,1,(frequency or 1) * 90,math.huge)
	else
		self._secondary_label:set_alpha(1)
	end
end

function BuffItemGui._animate_fade(o,done_cb,a1,a2,duration)
	local da = a2 - a1
	over(duration,function(lerp)
		local n = math.sin(lerp * 90)
		o:set_alpha(a1 + da * n * n)
	end)
	o:set_alpha(a2)
	if done_cb then
		done_cb(o)
	end
end

function BuffItemGui._animate_move(o,done_cb,x1,y1,x2,y2,duration)
	x1 = x1 or o:x()
	y1 = y1 or o:y()
	
	local dx = x2 - x1
	local dy = y2 - y1
	over(duration,function(lerp)
		local n = math.min(lerp * lerp,1)
		o:set_position(x1+dx*n,y1+dy*n)
	end)
	o:set_position(x2,y2)
	if done_cb then
		done_cb(o)
	end
end

function BuffItemGui._animate_wait(o,done_cb,duration)
	wait(duration)
	if done_cb then
		done_cb(o)
	end
end

function BuffItemGui._animate_flash(o,done_cb,a1,a2,frequency,duration)
	duration = duration or 1
	local t = 0
	frequency = frequency or 180
	a1 = a1 or 0
	a2 = a2 or 1
	local da = a2-a1
	while t < duration do
		local dt = coroutine.yield()
		local a = a1 + da * (math.cos(t*frequency)^2)
		o:set_alpha(a)
		t = t + dt
	end
	o:set_alpha(a2)
	if done_cb then
		done_cb(o)
	end
end

-- used for visual indication of timer progress
function BuffItemGui:set_progress(n) -- float [0-1] progress of timer, in total
	if alive(self._cooldown_texture) then
		self._cooldown_texture:set_color(Color(n,1,1))
	end
end

function BuffItemGui:set_progress_visible(state)
	if alive(self._cooldown_texture) then
		self._cooldown_texture:set_visible(state)
	end
end

function BuffItemGui:visible()
	return self._visible
end

function BuffItemGui:set_visible(state,instant)
	self._visible = state
	
	instant = instant ~= false
	
	if alive(self._panel) then
		if instant then
			self._panel:set_alpha(state and 1 or 0)
			self._panel:set_visible(state)
		else
			self:stop_animate(self._panel,"panel_fadein")
			local to_a,duration
			if state then
				to_a = 1
				duration = 0.25
			else
				to_a = 0
				duration = 0.5
			end
			self:animate(self._panel,"panel_fadein",self._animate_fade,self._panel:alpha(),to_a,duration)
		end
	end
end

function BuffItemGui:destroy()
	for k,v in pairs(self._anim_threads) do 
		self._anim_threads[k] = nil
	end
	if alive(self._panel) then
		self._panel:parent():remove(self._panel)
	end
end

return BuffItemGui