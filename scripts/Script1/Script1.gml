function text_wrap(text, max_width){
	/// @func text_wrap(text, max_width)
	/// @arg text
	/// @arg max_width
	///
	/// Retourne le texte avec des "\n" si la largeur dépasse max_width

	var words = string_split(text, " ");
	var line = "";
	var result = "";

	for (var i = 0; i < array_length(words); i++) {
	    var test_line = line;
	    if (line != "") test_line += " ";
	    test_line += words[i];

	    if (string_width(test_line) > max_width) {
	        result += line + "\n";
	        line = words[i];
	    } else {
	        line = test_line;
	    }
	}
	result += line;
	return result;

}
function array_remove_value(arr, value) {
	
    for(var i =0; i < array_length(arr); i++){
		if(arr[i] == value){
			array_delete(arr, i, 1)
		}
	}
    return arr;
}