function LayerStatusWindow() : LayerBase("LayerStatusWindow") constructor {
    x = 16;
    y = display_get_gui_height() - 120;
    w = 340;
    h = 100;
	
	update = function(ctrl, ctx) {
	};

    draw = function(ctrl, ctx) {
        var phase = ctrl.peek_phase();
        if (is_undefined(phase)) return;

        var actor_id = phase.focus_actor_id;
        if (is_undefined(actor_id)) return;

        /// @type { Struct.PlayerRuntime }
        var actor = global.BattleRuntime.units.get(actor_id);
        if (is_undefined(actor)) return;
        //var u = ctx.playerByUnitId[$ actor_id];
        //if (is_undefined(u)) return;

		draw_set_color(c_white);
        draw_set_alpha(0.85);
        draw_rectangle(x, y, x + w, y + h, false);
        draw_set_alpha(1);

		draw_set_color(c_black);
        draw_text(x + 10, y + 10, string("ACTOR {0} ({1})", actor_id, actor.unitId));
        draw_text(x + 200, y + 10, "Level: " + string(actor.level));
        draw_text(x + 10, y + 30, "HP: " + string(actor.hpCurrent) + "/" + string(actor.currentStats.hpMax));
        draw_text(x + 10, y + 50, "MP: " + string(actor.mpCurrent) + "/" + string(actor.currentStats.mpMax));
        //draw_text(x + 10, y + 50, "CT: " + string(actor.ct));
    };
}