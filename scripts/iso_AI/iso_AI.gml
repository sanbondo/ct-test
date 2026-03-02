function iso_AI_update (enemy) {
	switch (enemy.AI.base.attackPriority) {
		case e__AttackPriority.closer:
			// find nearest unit
			var dist_min = 1000;
			var target = noone;
			var target_via_move = false;
			
			// find units in attack range
			var ranges = threats_get_range(enemy, target_via_move);
			var r_min = ranges[0];
			var r_max = ranges[1];
			for (var i=0; i<instance_number(oUnit); i++) {
				var inst = instance_find(oUnit, i);
				if (inst.instance_type == e__InstanceType.Player) {
					var dist = abs(inst.grid_x - enemy.grid_x) + abs(inst.grid_y - enemy.grid_y);
					if (dist < r_min && dist > r_max) continue;
					
					if (dist < dist_min) {
						target = inst;
						target_via_move = false;
					}
				}
			}
			if (target != noone) {
				enemy.AI.base.target = target;
				enemy.AI.base.target = target_via_move;
			}
			else {
				
			}
			break;
			
		case e__AttackPriority.lowerHP:
			break;
	}
}


function iso_AI_update_all () {
	with (all) {
		if (object_index == oUnit && instance_type == e__InstanceType.Enemy) {
			iso_AI_update(self);
		}
	}
}