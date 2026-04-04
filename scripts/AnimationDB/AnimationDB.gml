function Animation(_animationId) constructor {
	animationId = _animationId;
	steps = [
		{ frame: 0, type: "EFFECT", payload: { spriteId: Sprite7, anchor: "SELF", offsetX: 0, offsetY: 0 } },
		{ frame: 5, type: "EFFECT", payload: { spriteId: baku01_blue, anchor: "TARGET", offsetX: 0, offsetY: 0 } },
	];
}

function AnimationMasterDB(_source): DataDBBase("AnimationMasterDB", _source) constructor {
    load_mock = function() {
        clear();

        add_records([
            new Animation("TEST_ANIMATION_1"),
        ], "animationId");

        is_loaded = true;
    }	
	
	if (!is_undefined(_source)) {
		load({ mode: _source });
	}
}

function AnimePlayer(_animation, _originX, _originY, _targetX, _targetY) constructor {
	animation = _animation;
	frame = 0;
	originX = _originX;
	originY = _originY;
	targetX = _targetX;
	targetY = _targetY;
	is_done = false;

	execute_step = function(step) {
		switch(step.type) {
			case "EFFECT":
				var spriteId = step.payload.spriteId;
				var anchor = step.payload.anchor;
				var offsetX = step.payload.offsetX;
				var offsetY = step.payload.offsetY;
				
				var x1 = (anchor == "SELF") ? originX : targetX;
				var y1 = (anchor == "SELF") ? originY : targetY;
				x1 += offsetX;
				y1 += offsetY;
				
				// For simplicity, just draw the sprite once at the specified frame
				var h = global.BattleRuntime.board.cells[x1][y1].gridH;
				var p = iso_to_screen_elev(x1, y1, h);
				instance_create_depth(p.x, p.y, -100000, _objEffect, { sprite_index: spriteId, grid_x: x1, grid_y: y1, image_speed: 0.5 });
				break;
		}
	};

	update = function() {
		if (is_done) return;
		
		// check if any step to execute
		for (var i=0; i<array_length(animation.steps); i++) {
			var step = animation.steps[i];
			if (step.frame == frame) {
				execute_step(step);
			}
		}
		
		frame += 1;
		
		// for simplicity, let's say animation ends at frame 60
		if (frame > 60) {
			is_done = true;
		}
	};
}