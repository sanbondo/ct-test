draw_set_font(Font1);
draw_set_color(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);

var vx = camera_get_view_x(oIso._camera);
var vy = camera_get_view_y(oIso._camera);
draw_text(vx + 10, vy + 10, string("Cursor x: {0}", x * ISO_SCALE));
draw_text(vx + 10, vy + 30, string("Cursor y: {0}", y * ISO_SCALE));
draw_text(vx + 10, vy + 50, string("Cursor h: {0}", grid_h));
draw_text(vx + 10, vy + 70, string("View x  : {0}, {1}", vx, vx + camera_get_view_width(oIso._camera)));
draw_text(vx + 10, vy + 90, string("View y  : {0}, {1}", vy, vy + camera_get_view_height(oIso._camera)));