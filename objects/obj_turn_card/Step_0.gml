x = lerp(x, tx, lerp_pos);
y = lerp(y, ty, lerp_pos);
alpha = lerp(alpha, talpha, lerp_alpha);

// When fading out, notify controller once reached target
if (pending_release) {
    if (abs(x - tx) <= release_eps_pos && abs(alpha - talpha) <= release_eps_alpha) {
        // Notify controller to reclaim this card instance (no destroy)
        with (obj_turn_ui_controller) {
            release_card(other.id, other.release_key);
        }
        // Prevent double-release until controller reuses it
        pending_release = false;
    }
}