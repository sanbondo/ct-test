function iso_to_screen(i, j) {
    var x0 = (i - j) * (TILE_W * 0.5);
    var y0 = (i + j) * (TILE_H * 0.5);
    return { "x": x0, "y": y0 };
}

function iso_to_screen_elev(i, j, h, elev_px=TILE_H/2) {
    var p = iso_to_screen(i, j);
    p.y -= h * elev_px; // lift higher tiles/units upward
    return p;
}


function screen_to_iso(x0, y0) {
    var i = (x0 / (TILE_W * 0.5) + y0 / (TILE_H * 0.5)) * 0.5;
    var j = (y0 / (TILE_H * 0.5) - x0 / (TILE_W * 0.5)) * 0.5;
    return { "i": i, "j": j };
}

