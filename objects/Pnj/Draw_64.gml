if (visible_dialogue) {

    // Boîte semi-transparente
    draw_set_alpha(0.8);
    draw_set_color(c_black);
    draw_roundrect(box_x1, box_y1, box_x2, box_y2, false);
    draw_set_alpha(1);

    // Texte blanc
    draw_set_color(c_white);

    // Gestion simple du retour à la ligne
    var text = dialogue_affiche;
    var line = "";
    var yy = box_y1 + 20;
    var xx = box_x1 + 20;

    var words = string_split(text, " ");
    for (var i = 0; i < array_length(words); i++) {
        var test_line = line;
        if (line != "") test_line += " ";
        test_line += words[i];

        if (string_width(test_line) > max_width) {
            draw_text(xx, yy, line);
            yy += string_height(line) + 4;
            line = words[i];
        } else {
            line = test_line;
        }
    }
    draw_text(xx, yy, line);
}
