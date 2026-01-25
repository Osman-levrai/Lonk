function wrap_text_once(_text, _max_width) {

    var words = string_split(_text, " ");
    var result = "";
    var line = "";

    for (var i = 0; i < array_length(words); i++) {

        var test = (line == "") ? words[i] : line + " " + words[i];

        if (string_width(test) > _max_width) {
            result += line + "\n";
            line = words[i];
        } else {
            line = test;
        }
    }

    result += line;
    return result;
}
function get_dialogue_actif() {
    for (var i = 0; i < array_length(dialogues); i++) {
        if (dialogues[i].condition()) {
            return dialogues[i];
        }
    }
    return noone;
}
