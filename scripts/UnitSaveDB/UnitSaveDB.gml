function UnitSaveData(_unitId, _level) constructor {
	unitId = _unitId;
	level = _level;
	equipments = [];
	skills = [];
};


function UnitSaveDB(_source) : DataDBBase("UnitSave", _source) constructor {
    /// Mock seed: called before battle
    load_mock = function() {
		clear();

		add_records([
			new UnitSaveData("Reimu", 5),
			new UnitSaveData("Kasen", 5),
			new UnitSaveData("Marisa", 5)
		], "unitId");
    };
	
	if (!is_undefined(_source)) {
		load({ mode: _source });
	}
}