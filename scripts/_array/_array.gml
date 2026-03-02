function array_remove (array, value) {
	var index = array_get_index(array, value);
	if (index != -1) {
		array_delete(array, index, 1);
	}
}