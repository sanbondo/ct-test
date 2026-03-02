turn_id_str = "";     // key: string(TURN_ID)
label = "";           // NAME
alpha = 1;            // current alpha (0..1)

tx = x;
ty = y;
talpha = 1;

card_w = 96;
card_h = 28;

pending_release = false; // fade-out+move completed => return to pool
release_key = "";

lerp_pos = 0.95;
lerp_alpha = 0.25;

release_eps_pos = 0.75;   // pixels
release_eps_alpha = 0.03; // alpha

list_index = -1;
entry = noone;

vx = 400;          // px/sec くらい。好みで調整
fade_v = 6.0;      // alpha/sec