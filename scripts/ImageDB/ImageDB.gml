function Image(_imageId, _spriteId) constructor {
	imageId = _imageId;
	spriteId = _spriteId;
}


function ImageMasterDB(_source) : DataDBBase("ImageMaster", _source) constructor {
	load_mock = function() {
		add_records([
			new Image("icon_Reimu", icon_Reimu),
			new Image("icon_Kasen", icon_Kasen),
			new Image("icon_Kedama", icon_Kedama),
		], "imageId");
		
		show_debug_message("ImageMasterDB: {0}", data);
	}
	
	if (!is_undefined(_source)) {
		load({ mode: _source });
	}
}