/// Unit DB (example)
/// You can replace this with JSON load, etc.
/// growth_table[stat][level] = value at that level (absolute, not delta)
/// Example: HP_MAX table: [0, 100, 110, 121, ...] (index = level)
/// NOTE: index 0 unused for convenience.
/// ---------------------------
function DB_load_unit_data () {
	/// @type { Array<UnitData> }
	var data = [
		new UnitData("Reimu"),
		new UnitData("Marisa"),
		new UnitData("Kasen"),
	];
	
	return data;
}

