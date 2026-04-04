/// ---------------------------
/// DataDBBase
/// ---------------------------
function DataDBBase(_name, _source="none") constructor {
    name = _name;

    /// Main storage (normalized records)
    data = {};          // key -> record
    keys = [];          // cached key list (optional)

    /// Debug / behavior flags
    is_loaded = false;
    source = _source;    // "mock" / "archive" / "file" etc.
    version = 0;

    /// -----------------------
    /// Core Query API
    /// -----------------------
    has = function(key) {
        return !is_undefined(data[$ key]);
    };

    get = function(key) {
        // fail-fast is useful during dev; if you prefer soft-fail, return undefined instead.
        if (!variable_struct_exists(data, key)) {
            show_debug_message("[DB:" + name + "] Missing key: " + string(key));
            return undefined;
        }
        return data[$ key];
    };

    /// get with fallback
    get_or = function(key, fallback) {
        if (is_undefined(data[$ key])) return fallback;
        return data[$ key];
    };

    /// list all keys (cached)
    list_keys = function() {
        if (array_length(keys) == 0) {
            keys = variable_struct_get_names(data);
        }
        return keys;
    };

    /// -----------------------
    /// Mutation API (internal use)
    /// -----------------------
    clear = function() {
        data = {};
        keys = [];
        is_loaded = false;
        source = "none";
        version += 1;
    };

    /// Add a normalized record
    /// - parse_record(raw) can be overridden by concrete DB if needed
    add_record = function(key, rawRecord) {
        var rec = rawRecord;

        if (variable_struct_exists(self, "parse_record") && !is_undefined(parse_record)) {
            rec = parse_record(rawRecord);
        }

        data[$ key] = rec;
        keys = []; // invalidate cache
    };

    /// Bulk add from array of raw records
    /// - expects each raw record has an id field (configurable)
    add_records = function(rawRecords, idField) {
        if (is_undefined(idField)) idField = "id";

        var n = array_length(rawRecords);
        for (var i = 0; i < n; i++) {
            var r = rawRecords[i];
            var k = r[$ idField];
			
            add_record(k, r);
        }
    };

    /// -----------------------
    /// Loading Hooks (to override)
    /// -----------------------
    /// load_mock(): must populate data and set flags
    load_mock = function() {
        // override in concrete DB
        show_debug_message("[DB:" + name + "] load_mock() not implemented");
        clear();
        is_loaded = true;
        source = "mock";
    };

    /// load_from_archive(buffer): future hook
    load_from_archive = function(archiveBuf) {
        // override in concrete DB if you want dataset-specific unpacking or file paths
        // default behavior: fall back to mock
        show_debug_message("[DB:" + name + "] load_from_archive() not implemented -> fallback to mock");
        load_mock();
        source = "archive(fallback)";
    };

    /// Optional: validate after load
    validate = function() {
        // override if needed; return true/false
        return true;
    };

    /// -----------------------
    /// Unified load entry point
    /// -----------------------
    /// - lets callers say "load()" without caring about source
    load = function(opts) {
        // opts = { mode: "mock"|"archive", archiveBuf: <buffer> }
        if (is_undefined(opts) || is_undefined(opts.mode)) {
            // default mock
            clear();
            load_mock();
            is_loaded = true;
            source = "mock";
        } else if (opts.mode == "archive") {
            clear();
            load_from_archive(opts.archiveBuf);
            is_loaded = true;
            if (source == "none") source = "archive";
        } else {
            clear();
            load_mock();
            is_loaded = true;
            source = "mock";
        }

        if (!validate()) {
            show_debug_message("[DB:" + name + "] validate() FAILED");
        }

        return is_loaded;
    };
	
	if (!is_undefined(_source)) {
		load({ mode: _source });
	}
}