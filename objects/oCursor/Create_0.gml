// Grid position (set these from your map loader as needed)
i = 0;
j = 0;

// Elevation scale: 1 height level = half-tile by default
elev_px = TILE_H * 0.5;

// Move timing (feel)
gp_deadzone        = 0.20;
gp_diag_threshold  = 0.15;
gp_initial_delay   = 15;   // ~250ms @60fps
gp_repeat_slow     = 6 * 4;
gp_repeat_fast     = 3 * 3;
gp_fast_threshold  = 0.85;

// Internal state
gp_last_di = 0;
gp_last_dj = 0;
gp_hold    = 0;
gp_timer   = 0;

gp_di = -1;
gp_dj = -1;
gp_wait = false;
grid_x = 0; grid_y = 0; grid_h = 0;

active = true;

// Place cursor at current i,j **with height**
var p0 = iso_to_screen(grid_x, grid_y);
x = p0.x; 
y = p0.y;

delete p0;
