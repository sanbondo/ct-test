/// file_text_read_all(path) -> string
function file_text_read_all(path) {
    var f = file_text_open_read(path);
    var s = "";
    while (!file_text_eof(f)) {
        s += file_text_read_string(f);
        file_text_readln(f);
        if (!file_text_eof(f)) s += "\n";
    }
    file_text_close(f);
    return s;
}


function json_load(_filename) {
    var fullpath = _filename;
    
    // If your JSON files are in Included Files or working_directory/data/
    if (!file_exists(fullpath)) {
        fullpath = working_directory + _filename;
        if (!file_exists(fullpath)) {
            show_debug_message("json_load: File not found → " + string(_filename));
            return undefined;
        }
    }

    // Read whole file into string
    var text = file_text_read_all(fullpath);

    // Parse JSON
    var parsed;
    try {
        parsed = json_parse(text);
    } catch (e) {
        show_debug_message("json_load: Failed to parse JSON in " + string(_filename));
        return undefined;
    }

    return parsed;
}
