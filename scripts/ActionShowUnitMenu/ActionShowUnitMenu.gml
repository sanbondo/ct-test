// Script assets have changed for v2.3.0 see
// https://help.yoyogames.com/hc/en-us/articles/360005277377 for more information
function ActionShowUnitMenu(_actor_id) : ActionBase("ActionShowUnitMenu") constructor {
	actor_id = _actor_id;
	overlay_id = noone;
	
	_enter = function(ctrl, ctx, phase) {
        _super_enter(ctrl, ctx, phase);
        
		// build unit menu
		var items = ["Move", "Attack", "Wait"];
		var base_x = 1000;
		var base_y = 100;
		
		overlay_id = new OverlayUnitMenu(base_x, base_y, items);
		phase.push_overlay(ctrl, ctx, overlay_id);
    };
	
	update = function(ctrl, ctx) {
		if (keyboard_check_pressed(vk_escape)) {
			overlay_id.request_close("ok");
			is_done = true;
			result = "done";
		}
		else if (overlay_id.is_done) {
			is_done = true;
			result = "done";
		}
	};
	
	_exit = _super_exit;
}