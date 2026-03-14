/// load_map_from_file(file_path)
function load_map_from_file(_file_path) {
    if (!file_exists(_file_path)) return undefined;

    var txt = "";
    var fh = file_text_open_read(_file_path);
    while (!file_text_eof(fh)) txt += file_text_read_string(fh);
    file_text_close(fh);

    var parsed = undefined;
    // json_parse may return ds_map / arrays depending on content
    // wrap in try-like check
    parsed = json_parse(txt);
    if (is_undefined(parsed)) return undefined;

    var out = ds_map_create();

    // Attempt to pull common fields
    if (parsed[?"width"]) ds_map_add(out, "width", parsed[?"width"]);
    if (parsed[?"height"]) ds_map_add(out, "height", parsed[?"height"]);
    var w = parsed[?"width"];
    var h = parsed[?"height"];

    // Create tile grid if tiles are present
    var grid = undefined;
    if (!is_undefined(w) && !is_undefined(h)) {
        grid = ds_grid_create(w, h);
    }

    var tiles = parsed[?"tiles"];
    if (!is_undefined(tiles) && !is_undefined(grid)) {
        // tiles may be an array of rows or a flat array
        // Detect array-of-rows form
        // Use array_length to inspect
        var is_rows = false;
        if (array_length(tiles) == h) is_rows = true;

        if (is_rows) {
            for (var yy = 0; yy < h; yy++) {
                var row = tiles[yy];
                for (var xx = 0; xx < w; xx++) {
                    var v = row[xx];
                    ds_grid_set(grid, xx, yy, v);
                }
            }
        } else {
            // flat
            for (var yy = 0; yy < h; yy++) {
                for (var xx = 0; xx < w; xx++) {
                    var idx = yy * w + xx;
                    var v = tiles[idx];
                    ds_grid_set(grid, xx, yy, v);
                }
            }
        }
    }

    if (!is_undefined(grid)) ds_map_add(out, "tiles", grid);
    // preserve raw parsed as well
    ds_map_add(out, "raw", parsed);

    return out;
}
