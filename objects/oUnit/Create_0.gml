
// Grid coords set by spawner
// i, j already set before Create runs (from spawn_unit)
selected = false;
parentUnit = undefined;

grid_x = 0; grid_y = 0; grid_h = 0; image_speed = 0.1;

instance_type = e__InstanceType.Object;

// Draw order by elevated y
depth = -(y) - 1;
