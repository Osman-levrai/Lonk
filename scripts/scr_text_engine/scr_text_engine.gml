/// @function draw_text_rich(x, y, text, max_width, progress)
function draw_text_rich(_x, _y, _text, _max_width, _progress) {
    
    // Config de base
    var _base_sep = 28;  // Espace ligne de base
    var _base_font = fnt_base; // Police par défaut
    
    draw_set_valign(fa_top);
    draw_set_halign(fa_left);
    
    // Variables d'état (Curseurs)
    var _cx = 0;
    var _cy = 0;
    var _current_line_height = _base_sep;

    // États du style (modifiables par tags)
    var _col = c_white;
    var _font = _base_font;
    var _scale = 1.0;
    
    // États des effets
    var _shake = false;     // Tremblement doux
    var _jitter = false;    // Tremblement violent
    var _wave = false;      // Vague
    var _pulse = false;     // Battement coeur
    var _rainbow = false;   // Arc-en-ciel
    
    // On applique la font de base
    draw_set_font(_font);

    // --- BOUCLE DE LECTURE ---
    var _limit = min(string_length(_text), _progress);

    for (var i = 1; i <= _limit; i++) {
        var _char = string_char_at(_text, i);

        // 1. DÉTECTION DES BALISES [tag] ou [tag=valeur]
        if (_char == "[") {
            var _end = string_pos_ext("]", _text, i);
            if (_end > 0) {
                var _tag_full = string_copy(_text, i + 1, _end - i - 1);
                i = _end; // Sauter la balise
                
                // Séparation tag et valeur (ex: "font=fnt_pixel")
                var _eq_pos = string_pos("=", _tag_full);
                var _tag = _tag_full;
                var _val = "";
                if (_eq_pos > 0) {
                    _tag = string_copy(_tag_full, 1, _eq_pos - 1);
                    _val = string_copy(_tag_full, _eq_pos + 1, string_length(_tag_full));
                }

                // --- SWITCH DES EFFETS ---
                // Reset
                if (_tag == "/") { 
                    _col = c_white; _font = _base_font; _scale = 1.0; 
                    _shake = false; _jitter = false; _wave = false; 
                    _pulse = false; _rainbow = false;
                    draw_set_font(_font);
                }
                // Couleurs
                else if (_tag == "c_red") _col = c_red;
                else if (_tag == "c_blue") _col = #33CCFF;
                else if (_tag == "c_green") _col = c_lime;
                else if (_tag == "c_yellow") _col = c_yellow;
                // Effets
                else if (_tag == "shake") _shake = true;
                else if (_tag == "jitter") _jitter = true;
                else if (_tag == "wave") _wave = true;
                else if (_tag == "pulse") _pulse = true;
                else if (_tag == "rainbow") _rainbow = true;
                // Font & Taille
                else if (_tag == "s") _scale = real(_val);
                else if (_tag == "font") {
                    var _new_font = asset_get_index(_val);
                    if (font_exists(_new_font)) {
                        _font = _new_font;
                        draw_set_font(_font);
                    }
                }
                
                continue;
            }
        }

        // 2. FITTING (Calcul prédictif avec Scale et Font actuels)
        if (_char == " ") {
            var _next_space = string_pos_ext(" ", _text, i + 1);
            if (_next_space == 0) _next_space = string_length(_text) + 1;
            var _next_word = string_copy(_text, i + 1, _next_space - i - 1);
            
            // Calcul de la taille du mot avec la font et le scale actuels
            var _word_w = string_width(_next_word) * _scale;
            var _space_w = string_width(" ") * _scale;
            
            if (_cx + _space_w + _word_w > _max_width) {
                _cx = 0;
                _cy += _current_line_height; // On descend
                _current_line_height = _base_sep; // Reset hauteur ligne
                continue; 
            }
        }

        // Mise à jour hauteur de ligne si le texte est gros
        var _char_h = string_height(_char) * _scale;
        if (_char_h > _current_line_height) _current_line_height = _char_h;

        // 3. CALCUL DU DESSIN
        var _draw_x = _x + _cx;
        var _draw_y = _y + _cy;
        var _draw_scale_x = _scale;
        var _draw_scale_y = _scale;
        var _draw_col = _col;

        // Application des Effets
        if (_shake) { _draw_x += random_range(-1, 1); _draw_y += random_range(-1, 1); }
        if (_jitter) { _draw_x += random_range(-3, 3); _draw_y += random_range(-3, 3); }
        if (_wave) { _draw_y += sin((current_time / 150) + (_cx / 10)) * 4; }
        
        if (_pulse) {
            var _p = 1 + sin(current_time / 200) * 0.2;
            _draw_scale_x *= _p;
            _draw_scale_y *= _p;
            // On centre le zoom
            var _offset = (string_width(_char) * _scale * (_p - 1)) / 2;
            _draw_x -= _offset; 
            _draw_y -= (string_height(_char) * _scale * (_p - 1)) / 2;
        }

        if (_rainbow) {
            _draw_col = make_color_hsv((current_time / 5 + i * 5) mod 255, 200, 255);
        }

        // 4. DESSIN FINAL
        draw_text_transformed_color(_draw_x, _draw_y, _char, _draw_scale_x, _draw_scale_y, 0, _draw_col, _draw_col, _draw_col, _draw_col, 1);
        
        // Avancer le curseur
        _cx += string_width(_char) * _scale;
    }
}