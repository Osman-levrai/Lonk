// ============================================================
// scr_tiled — cartes Tiled (TMX / TMJ) et room GameMaker (.yy) pour le test aventure
// voir docs/18-aventure.md
//
// La carte nommée par aventure.json (carte.tmx) remplace le sol de la zone.
// C'est le TMX édité dans Tiled. Un calque solide bloque. Un objet player ou spawn place le départ.
// TMX : CSV, JSON, zlib, carte infinie (chunks recousus, origine négative possible).
// Le dessin utilise les sprites du projet, une image par tuile. Un tileset du projet (même nom) est posé tel quel.
// ============================================================

function tiled_trim(_s) {
    var _n = string_length(_s);
    var _a = 1;
    var _b = _n;
    while (_a <= _b) {
        var _c = string_char_at(_s, _a);
        if (_c != " " && _c != "\n" && _c != "\r" && _c != "\t") break;
        _a += 1;
    }
    while (_b >= _a) {
        var _d = string_char_at(_s, _b);
        if (_d != " " && _d != "\n" && _d != "\r" && _d != "\t") break;
        _b -= 1;
    }
    if (_a > _b) return "";
    return string_copy(_s, _a, _b - _a + 1);
}

function tiled_lire_texte(_chemin) {
    if (_chemin == "" || !file_exists(_chemin)) return "";
    var _b = buffer_load(_chemin);
    if (_b == -1) return "";
    var _t = buffer_read(_b, buffer_text);
    buffer_delete(_b);
    if (string_length(_t) > 0 && ord(string_char_at(_t, 1)) == 65279) {
        _t = string_delete(_t, 1, 1);
    }
    return _t;
}

function tiled_xml_decode(_s) {
    _s = string_replace_all(_s, "&quot;", "\"");
    _s = string_replace_all(_s, "&apos;", "'");
    _s = string_replace_all(_s, "&lt;", "<");
    _s = string_replace_all(_s, "&gt;", ">");
    _s = string_replace_all(_s, "&amp;", "&");
    return _s;
}

function tiled_attr(_tag, _nom) {
    var _cles = [_nom + "=\"", _nom + "='"];
    for (var k = 0; k < 2; k++) {
        var _p = string_pos(_cles[k], _tag);
        if (_p <= 0) continue;
        var _q = _p + string_length(_cles[k]);
        var _fin = string_char_at(_cles[k], string_length(_cles[k]));
        var _r = string_pos_ext(_fin, _tag, _q);
        if (_r <= 0) return "";
        return tiled_xml_decode(string_copy(_tag, _q, _r - _q));
    }
    return "";
}

function tiled_attr_reel(_tag, _nom, _def) {
    var _s = tiled_attr(_tag, _nom);
    if (_s == "") return _def;
    return real(_s);
}

function tiled_balise(_xml, _nom, _depuis) {
    var _n = string_length(_xml);
    var _cherche = "<" + _nom;
    var _p = _depuis;
    while (_p > 0 && _p <= _n) {
        var _i = string_pos_ext(_cherche, _xml, _p);
        if (_i <= 0) return undefined;
        var _apres = _i + string_length(_cherche);
        var _c = (_apres <= _n) ? string_char_at(_xml, _apres) : "";
        if (_c != " " && _c != ">" && _c != "/" && _c != "\n" && _c != "\r" && _c != "\t") {
            _p = _apres;
            continue;
        }
        var _fin = string_pos_ext(">", _xml, _i);
        if (_fin <= 0) return undefined;
        var _tag = string_copy(_xml, _i, _fin - _i + 1);
        var _vide = (string_char_at(_xml, _fin - 1) == "/");
        var _inner_fin = _fin;
        if (!_vide) {
            var _ferme = string_pos_ext("</" + _nom + ">", _xml, _fin + 1);
            if (_ferme <= 0) return undefined;
            _inner_fin = _ferme - 1;
            return {
                i: _i,
                fin: _fin,
                tag: _tag,
                vide: false,
                inner: string_copy(_xml, _fin + 1, _ferme - _fin - 1),
                suite: _ferme + string_length("</" + _nom + ">")
            };
        }
        return { i: _i, fin: _fin, tag: _tag, vide: true, inner: "", suite: _fin + 1 };
    }
    return undefined;
}

function tiled_dossier(_fichier) {
    var _p = string_replace_all(_fichier, "\\", "/");
    var _i = string_last_pos("/", _p);
    if (_i <= 0) return "";
    return string_copy(_p, 1, _i);
}

function tiled_normaliser(_p) {
    _p = string_replace_all(_p, "\\", "/");
    var _parts = string_split(_p, "/");
    var _out = [];
    var _abs = (string_length(_p) > 0 && string_char_at(_p, 1) == "/");
    for (var i = 0; i < array_length(_parts); i++) {
        var _part = _parts[i];
        if (_part == "" || _part == ".") continue;
        if (_part == "..") {
            if (array_length(_out) > 0) array_delete(_out, array_length(_out) - 1, 1);
            continue;
        }
        array_push(_out, _part);
    }
    var _s = "";
    for (var j = 0; j < array_length(_out); j++) {
        if (j > 0) _s += "/";
        _s += _out[j];
    }
    if (_abs) _s = "/" + _s;
    return _s;
}

function tiled_joindre(_dossier, _rel) {
    if (_rel == "") return "";
    _rel = string_replace_all(_rel, "\\", "/");
    if (string_length(_rel) >= 2 && string_char_at(_rel, 2) == ":") return tiled_normaliser(_rel);
    if (string_char_at(_rel, 1) == "/") return tiled_normaliser(_rel);
    return tiled_normaliser(_dossier + _rel);
}

function tiled_projet_dir() {
    if (GM_build_type != "run") return "";
    var _d = string_replace_all(filename_dir(GM_project_filename), "\\", "/");
    if (_d == "") return "";
    if (string_char_at(_d, string_length(_d)) != "/") _d += "/";
    return _d;
}

function tiled_chemin_data(_rel) {
    if (_rel == "") return "";
    var _root = tiled_projet_dir();
    if (_root != "" && file_exists(_root + _rel)) return _root + _rel;
    var _src = data_source_dir();
    if (_src != "" && file_exists(_src + _rel)) return _src + _rel;
    if (_src != "" && file_exists(_src + "maps/" + _rel)) return _src + "maps/" + _rel;
    if (file_exists(_rel)) return _rel;
    if (file_exists(working_directory + _rel)) return working_directory + _rel;
    if (file_exists("maps/" + _rel)) return "maps/" + _rel;
    if (file_exists(working_directory + "maps/" + _rel)) return working_directory + "maps/" + _rel;
    return "";
}

function tiled_lister(_dossier, _ext) {
    var _out = [];
    if (_dossier == "") return _out;
    var _dos = string_replace_all(_dossier, "/", "\\");
    if (string_char_at(_dos, string_length(_dos)) != "\\") _dos += "\\";
    if (!directory_exists(_dos) && !directory_exists(_dossier)) return _out;
    var _masque = _dos + "*." + _ext;
    var _f = file_find_first(_masque, fa_archive);
    if (_f == "") {
        file_find_close();
        _f = file_find_first(_masque, 0);
    }
    while (_f != "") {
        var _bas = string_lower(_f);
        var _barre = string_last_pos("\\", _bas);
        if (_barre > 0) _bas = string_copy(_bas, _barre + 1, string_length(_bas));
        var _barre2 = string_last_pos("/", _bas);
        if (_barre2 > 0) _bas = string_copy(_bas, _barre2 + 1, string_length(_bas));
        if (string_pos("." + _ext, _bas) == string_length(_bas) - string_length(_ext)) {
            array_push(_out, _dos + _bas);
        }
        _f = file_find_next();
    }
    file_find_close();
    if (array_length(_out) > 1) array_sort(_out, true);
    if (array_length(_out) == 0) {
        show_debug_message("[TILED] Aucun *." + _ext + " dans " + _dos);
    }
    return _out;
}

function tiled_dossier_tiled() {
    var _d = "";
    if (variable_global_exists("data_aventure") && is_struct(global.data_aventure)
    && variable_struct_exists(global.data_aventure, "carte") && is_struct(global.data_aventure.carte)
    && variable_struct_exists(global.data_aventure.carte, "tiled")) {
        _d = string_replace_all(string(global.data_aventure.carte.tiled), "\\", "/");
    }
    if (_d != "" && string_char_at(_d, string_length(_d)) != "/") _d += "/";
    if (_d != "" && directory_exists(_d)) return _d;
    return "";
}

function tiled_dossier_maps() {
    var _src = data_source_dir();
    if (_src != "" && directory_exists(_src + "maps")) return _src + "maps/";
    if (directory_exists("maps")) return "maps/";
    if (_src != "") return _src + "maps/";
    return "maps/";
}

function tiled_nom_bas(_s) {
    return string_lower(string(_s));
}

function tiled_est_collision(_nom) {
    var _n = tiled_nom_bas(_nom);
    if (_n == "collision" || _n == "collisions" || _n == "murs" || _n == "mur" || _n == "solid" || _n == "solide") return true;
    // Un groupe « solide » exporte ses sous-calques en solide_Assets, solide_tm_...
    return string_pos("collision_", _n) == 1 || string_pos("collisions_", _n) == 1
        || string_pos("murs_", _n) == 1 || string_pos("mur_", _n) == 1
        || string_pos("solid_", _n) == 1 || string_pos("solide_", _n) == 1;
}

function tiled_est_joueur(_nom) {
    var _n = tiled_nom_bas(_nom);
    return _n == "joueur" || _n == "player" || _n == "spawn" || _n == "depart" || _n == "départ";
}

function tiled_est_pnj(_nom) {
    var _n = tiled_nom_bas(_nom);
    return _n == "pnj" || _n == "guide" || _n == "npc";
}

// ---------- inflate (zlib / deflate, bits poids faible d'abord) ----------

function tiled_bit(_st, _n) {
    var _v = 0;
    var _dn = array_length(_st.d);
    for (var k = 0; k < _n; k++) {
        if (_st.bit >= 8) {
            _st.i += _st.bit div 8;
            _st.bit = _st.bit mod 8;
        }
        if (_st.i >= _dn) {
            _st.err = true;
            return _v;
        }
        _v = _v | (((_st.d[_st.i] >> _st.bit) & 1) << k);
        _st.bit += 1;
    }
    return _v;
}

function tiled_align(_st) {
    if (_st.bit >= 8) {
        _st.i += _st.bit div 8;
        _st.bit = _st.bit mod 8;
    }
    if (_st.bit > 0) {
        _st.bit = 0;
        _st.i += 1;
    }
}

function tiled_huff(_lengths) {
    var _n = array_length(_lengths);
    var _mx = 0;
    for (var i = 0; i < _n; i++) if (_lengths[i] > _mx) _mx = _lengths[i];
    var _counts = array_create(_mx + 1, 0);
    for (var j = 0; j < _n; j++) if (_lengths[j] > 0) _counts[_lengths[j]] += 1;
    var _nxt = array_create(_mx + 1, 0);
    var _code = 0;
    for (var bits = 1; bits <= _mx; bits++) {
        _code = (_code + _counts[bits - 1]) << 1;
        _nxt[bits] = _code;
    }
    var _table = array_create(_mx + 1);
    for (var L = 0; L <= _mx; L++) _table[L] = {};
    for (var sym = 0; sym < _n; sym++) {
        var _L = _lengths[sym];
        if (_L <= 0) continue;
        _table[_L][$ string(_nxt[_L])] = sym;
        _nxt[_L] += 1;
    }
    return _table;
}

function tiled_huff_lire(_st, _table) {
    var _code = 0;
    var _mx = array_length(_table) - 1;
    for (var length = 1; length <= _mx; length++) {
        _code = (_code << 1) | tiled_bit(_st, 1);
        if (_st.err) return -1;
        var _k = string(_code);
        if (variable_struct_exists(_table[length], _k)) return _table[length][$ _k];
    }
    _st.err = true;
    return -1;
}

function tiled_inflate(_octets) {
    var _st = { d: _octets, i: 0, bit: 0, err: false };
    var _out = [];
    static _len_base = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258];
    static _len_extra = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];
    static _dist_base = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577];
    static _dist_extra = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13];
    static _ordre = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15];

    var _garde = 0;
    while (_garde < 64) {
        _garde++;
        var _final = tiled_bit(_st, 1);
        var _type = tiled_bit(_st, 2);
        if (_st.err) return undefined;
        if (_type == 0) {
            tiled_align(_st);
            if (_st.i + 4 > array_length(_st.d)) return undefined;
            var _n = _st.d[_st.i] | (_st.d[_st.i + 1] << 8);
            var _nlen = _st.d[_st.i + 2] | (_st.d[_st.i + 3] << 8);
            _st.i += 4;
            if ((_n ^ 65535) != _nlen) return undefined;
            for (var b = 0; b < _n; b++) {
                if (_st.i >= array_length(_st.d)) return undefined;
                array_push(_out, _st.d[_st.i]);
                _st.i += 1;
            }
        } else if (_type == 1 || _type == 2) {
            var _lit, _dist;
            if (_type == 1) {
                var _ll = array_create(288, 8);
                for (var a = 144; a < 256; a++) _ll[a] = 9;
                for (var c = 256; c < 280; c++) _ll[c] = 7;
                _lit = tiled_huff(_ll);
                _dist = tiled_huff(array_create(32, 5));
            } else {
                var _hlit = tiled_bit(_st, 5) + 257;
                var _hdist = tiled_bit(_st, 5) + 1;
                var _hclen = tiled_bit(_st, 4) + 4;
                var _clen = array_create(19, 0);
                for (var u = 0; u < _hclen; u++) _clen[_ordre[u]] = tiled_bit(_st, 3);
                if (_st.err) return undefined;
                var _cl = tiled_huff(_clen);
                var _lens = [];
                var _total = _hlit + _hdist;
                while (array_length(_lens) < _total) {
                    var _s = tiled_huff_lire(_st, _cl);
                    if (_s < 0) return undefined;
                    if (_s < 16) array_push(_lens, _s);
                    else if (_s == 16) {
                        if (array_length(_lens) == 0) return undefined;
                        var _rep = tiled_bit(_st, 2) + 3;
                        var _prev = _lens[array_length(_lens) - 1];
                        for (var r = 0; r < _rep; r++) array_push(_lens, _prev);
                    } else if (_s == 17) {
                        var _z = tiled_bit(_st, 3) + 3;
                        for (var z = 0; z < _z; z++) array_push(_lens, 0);
                    } else {
                        var _z2 = tiled_bit(_st, 7) + 11;
                        for (var z2 = 0; z2 < _z2; z2++) array_push(_lens, 0);
                    }
                    if (array_length(_lens) > _total + 32) return undefined;
                }
                if (_st.err) return undefined;
                var _lit_l = [];
                var _dist_l = [];
                for (var li = 0; li < _hlit; li++) array_push(_lit_l, _lens[li]);
                for (var di = _hlit; di < _total; di++) array_push(_dist_l, _lens[di]);
                _lit = tiled_huff(_lit_l);
                _dist = tiled_huff(_dist_l);
            }
            var _syms = 0;
            while (_syms < 4000000) {
                _syms++;
                var _sym = tiled_huff_lire(_st, _lit);
                if (_sym < 0) return undefined;
                if (_sym < 256) {
                    array_push(_out, _sym);
                } else if (_sym == 256) {
                    break;
                } else {
                    var _idx = _sym - 257;
                    if (_idx < 0 || _idx >= array_length(_len_base)) return undefined;
                    var _L = _len_base[_idx] + tiled_bit(_st, _len_extra[_idx]);
                    var _ds = tiled_huff_lire(_st, _dist);
                    if (_ds < 0 || _ds >= array_length(_dist_base)) return undefined;
                    var _D = _dist_base[_ds] + tiled_bit(_st, _dist_extra[_ds]);
                    if (_D <= 0 || _D > array_length(_out)) return undefined;
                    for (var cp = 0; cp < _L; cp++) {
                        array_push(_out, _out[array_length(_out) - _D]);
                    }
                }
            }
        } else {
            return undefined;
        }
        if (_final) break;
    }
    if (_st.err) return undefined;
    return _out;
}

function tiled_base64(_texte) {
    var _table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    var _acc = [];
    var _val = 0;
    var _nb = 0;
    var _n = string_length(_texte);
    for (var i = 1; i <= _n; i++) {
        var _ch = string_char_at(_texte, i);
        if (_ch == " " || _ch == "\n" || _ch == "\r" || _ch == "\t") continue;
        if (_ch == "=") break;
        var _p = string_pos(_ch, _table);
        if (_p <= 0) continue;
        _val = (_val << 6) | (_p - 1);
        _nb += 6;
        if (_nb >= 8) {
            _nb -= 8;
            array_push(_acc, (_val >> _nb) & 255);
        }
    }
    return _acc;
}

function tiled_zlib(_octets) {
    if (array_length(_octets) < 6) return undefined;
    var _cmf = _octets[0];
    var _flg = _octets[1];
    if ((_cmf & 15) != 8) return undefined;
    if ((_flg & 32) != 0) return undefined;
    var _raw = [];
    var _fin = array_length(_octets) - 4;
    for (var i = 2; i < _fin; i++) array_push(_raw, _octets[i]);
    return tiled_inflate(_raw);
}

function tiled_gids_octets(_octets, _nombre) {
    var _out = array_create(_nombre, 0);
    var _n = min(_nombre, array_length(_octets) div 4);
    for (var i = 0; i < _n; i++) {
        var _o = i * 4;
        var _g = _octets[_o] | (_octets[_o + 1] << 8) | (_octets[_o + 2] << 16) | (_octets[_o + 3] << 24);
        if (_g < 0) _g += 4294967296;
        _out[i] = _g;
    }
    return _out;
}

function tiled_gids_csv(_texte, _nombre) {
    var _s = string_replace_all(_texte, "\n", ",");
    _s = string_replace_all(_s, "\r", ",");
    _s = string_replace_all(_s, " ", "");
    _s = string_replace_all(_s, "\t", "");
    var _parts = string_split(_s, ",");
    var _out = array_create(_nombre, 0);
    var _n = 0;
    for (var i = 0; i < array_length(_parts); i++) {
        if (_parts[i] == "") continue;
        if (_n >= _nombre) break;
        _out[_n] = real(_parts[i]);
        _n++;
    }
    return _out;
}

function tiled_gids_data(_inner, _tag, _nombre) {
    var _enc = tiled_nom_bas(tiled_attr(_tag, "encoding"));
    var _comp = tiled_nom_bas(tiled_attr(_tag, "compression"));
    if (_enc == "" || _enc == "csv") return tiled_gids_csv(_inner, _nombre);
    if (_enc != "base64") {
        show_debug_message("[TILED] Encodage de tuiles inconnu : " + _enc);
        return undefined;
    }
    var _octets = tiled_base64(_inner);
    if (_comp == "zlib") _octets = tiled_zlib(_octets);
    else if (_comp == "gzip") {
        show_debug_message("[TILED] Compression gzip non lue. Enregistrer en zlib (défaut Tiled) ou en JSON.");
        return undefined;
    } else if (_comp == "zstd") {
        show_debug_message("[TILED] Compression zstd non lue.");
        return undefined;
    }
    if (!is_array(_octets)) return undefined;
    return tiled_gids_octets(_octets, _nombre);
}

function tiled_ext(_chemin) {
    var _p = string_lower(string_replace_all(_chemin, "\\", "/"));
    var _i = string_last_pos(".", _p);
    if (_i <= 0) return "";
    return string_copy(_p, _i + 1, string_length(_p) - _i);
}

function tiled_u16(_d, _i) {
    return _d[_i] | (_d[_i + 1] << 8);
}

function tiled_u32(_d, _i) {
    var _v = _d[_i] | (_d[_i + 1] << 8) | (_d[_i + 2] << 16) | (_d[_i + 3] << 24);
    if (_v < 0) _v += 4294967296;
    return _v;
}

function tiled_i16(_d, _i) {
    var _v = tiled_u16(_d, _i);
    if (_v >= 32768) _v -= 65536;
    return _v;
}

function tiled_octets(_chemin) {
    if (_chemin == "" || !file_exists(_chemin)) return undefined;
    var _b = buffer_load(_chemin);
    if (_b == -1) return undefined;
    var _n = buffer_get_size(_b);
    var _d = array_create(_n, 0);
    for (var i = 0; i < _n; i++) _d[i] = buffer_peek(_b, i, buffer_u8);
    buffer_delete(_b);
    return _d;
}

function tiled_crc_octet(_crc, _b) {
    _crc = (_crc ^ _b) & 4294967295;
    repeat (8) {
        if ((_crc & 1) != 0) _crc = ((_crc >> 1) ^ 3988292384) & 4294967295;
        else _crc = (_crc >> 1) & 4294967295;
    }
    return _crc;
}

function tiled_png_ecrire(_chemin, _w, _h, _rgba) {
    var _stride = _w * 4;
    var _raw_n = _h * (_stride + 1);
    var _raw = array_create(_raw_n, 0);
    var _o = 0;
    for (var row = 0; row < _h; row++) {
        _raw[_o] = 0;
        _o += 1;
        var _src = row * _stride;
        for (var col = 0; col < _stride; col++) {
            _raw[_o] = _rgba[_src + col];
            _o += 1;
        }
    }
    var _blocks = max(1, (_raw_n + 65534) div 65535);
    var _z = array_create(_raw_n + _blocks * 5 + 6, 0);
    var _zi = 0;
    _z[_zi] = 120;
    _zi += 1;
    _z[_zi] = 1;
    _zi += 1;
    var _i = 0;
    var _ad_a = 1;
    var _ad_b = 0;
    while (true) {
        var _len = min(65535, _raw_n - _i);
        var _est_fin = (_i + _len >= _raw_n);
        _z[_zi] = _est_fin ? 1 : 0;
        _zi += 1;
        _z[_zi] = _len & 255;
        _zi += 1;
        _z[_zi] = (_len >> 8) & 255;
        _zi += 1;
        var _nlen = _len ^ 65535;
        _z[_zi] = _nlen & 255;
        _zi += 1;
        _z[_zi] = (_nlen >> 8) & 255;
        _zi += 1;
        for (var k = 0; k < _len; k++) {
            var _byte = _raw[_i + k];
            _z[_zi] = _byte;
            _zi += 1;
            _ad_a = (_ad_a + _byte) mod 65521;
            _ad_b = (_ad_b + _ad_a) mod 65521;
        }
        _i += _len;
        if (_est_fin) break;
    }
    _z[_zi] = (_ad_b >> 8) & 255;
    _zi += 1;
    _z[_zi] = _ad_b & 255;
    _zi += 1;
    _z[_zi] = (_ad_a >> 8) & 255;
    _zi += 1;
    _z[_zi] = _ad_a & 255;
    _zi += 1;

    var _buf = buffer_create(64, buffer_grow, 1);
    var _sig = [137, 80, 78, 71, 13, 10, 26, 10];
    for (var s = 0; s < 8; s++) buffer_write(_buf, buffer_u8, _sig[s]);

    var _ihdr = [
        (_w >> 24) & 255, (_w >> 16) & 255, (_w >> 8) & 255, _w & 255,
        (_h >> 24) & 255, (_h >> 16) & 255, (_h >> 8) & 255, _h & 255,
        8, 6, 0, 0, 0
    ];
    buffer_write(_buf, buffer_u8, 0);
    buffer_write(_buf, buffer_u8, 0);
    buffer_write(_buf, buffer_u8, 0);
    buffer_write(_buf, buffer_u8, 13);
    var _crc = 4294967295;
    for (var t = 1; t <= 4; t++) {
        var _ch = ord(string_char_at("IHDR", t));
        buffer_write(_buf, buffer_u8, _ch);
        _crc = tiled_crc_octet(_crc, _ch);
    }
    for (var hi = 0; hi < 13; hi++) {
        buffer_write(_buf, buffer_u8, _ihdr[hi]);
        _crc = tiled_crc_octet(_crc, _ihdr[hi]);
    }
    _crc = (_crc ^ 4294967295) & 4294967295;
    buffer_write(_buf, buffer_u8, (_crc >> 24) & 255);
    buffer_write(_buf, buffer_u8, (_crc >> 16) & 255);
    buffer_write(_buf, buffer_u8, (_crc >> 8) & 255);
    buffer_write(_buf, buffer_u8, _crc & 255);

    buffer_write(_buf, buffer_u8, (_zi >> 24) & 255);
    buffer_write(_buf, buffer_u8, (_zi >> 16) & 255);
    buffer_write(_buf, buffer_u8, (_zi >> 8) & 255);
    buffer_write(_buf, buffer_u8, _zi & 255);
    _crc = 4294967295;
    for (var t2 = 1; t2 <= 4; t2++) {
        var _ch2 = ord(string_char_at("IDAT", t2));
        buffer_write(_buf, buffer_u8, _ch2);
        _crc = tiled_crc_octet(_crc, _ch2);
    }
    for (var zj = 0; zj < _zi; zj++) {
        buffer_write(_buf, buffer_u8, _z[zj]);
        _crc = tiled_crc_octet(_crc, _z[zj]);
    }
    _crc = (_crc ^ 4294967295) & 4294967295;
    buffer_write(_buf, buffer_u8, (_crc >> 24) & 255);
    buffer_write(_buf, buffer_u8, (_crc >> 16) & 255);
    buffer_write(_buf, buffer_u8, (_crc >> 8) & 255);
    buffer_write(_buf, buffer_u8, _crc & 255);

    var _iend = [0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130];
    for (var e = 0; e < 12; e++) buffer_write(_buf, buffer_u8, _iend[e]);
    buffer_resize(_buf, buffer_tell(_buf));
    buffer_save(_buf, _chemin);
    buffer_delete(_buf);
}

function tiled_aseprite_rgba(_chemin) {
    var _d = tiled_octets(_chemin);
    if (!is_array(_d) || array_length(_d) < 128) return undefined;
    if (tiled_u16(_d, 4) != 42464) return undefined;
    var _frames = tiled_u16(_d, 6);
    var _w = tiled_u16(_d, 8);
    var _h = tiled_u16(_d, 10);
    var _depth = tiled_u16(_d, 12);
    if (_depth != 32 || _w <= 0 || _h <= 0 || _w * _h > 2000000) {
        show_debug_message("[TILED] Aseprite non lu (profondeur ou taille) : " + _chemin);
        return undefined;
    }
    var _layers = [];
    var _cels = [];
    var _pos = 128;
    var _n = array_length(_d);
    for (var f = 0; f < _frames; f++) {
        if (_pos + 16 > _n) break;
        var _fsize = tiled_u32(_d, _pos);
        var _old = tiled_u16(_d, _pos + 6);
        var _nc = tiled_u32(_d, _pos + 12);
        if (_nc == 0) _nc = _old;
        var _cpos = _pos + 16;
        var _fend = min(_n, _pos + _fsize);
        for (var ci = 0; ci < _nc; ci++) {
            if (_cpos + 6 > _fend) break;
            var _csize = tiled_u32(_d, _cpos);
            if (_csize < 6) break;
            var _ctype = tiled_u16(_d, _cpos + 4);
            var _data = _cpos + 6;
            var _dend = min(_fend, _cpos + _csize);
            if (_ctype == 8196 && _dend >= _data + 13) {
                array_push(_layers, {
                    visible: (tiled_u16(_d, _data) & 1) != 0,
                    opacity: _d[_data + 12]
                });
            } else if (_ctype == 8198 && _dend >= _data + 16) {
                var _layer = tiled_u16(_d, _data);
                var _cx = tiled_i16(_d, _data + 2);
                var _cy = tiled_i16(_d, _data + 4);
                var _cop = _d[_data + 6];
                var _kind = tiled_u16(_d, _data + 7);
                var _pix = undefined;
                var _cw = 0;
                var _ch = 0;
                var _lien = -1;
                if (_kind == 1 && _dend >= _data + 18) {
                    _lien = tiled_u16(_d, _data + 16);
                } else if ((_kind == 0 || _kind == 2) && _dend >= _data + 20) {
                    _cw = tiled_u16(_d, _data + 16);
                    _ch = tiled_u16(_d, _data + 18);
                    if (_kind == 2) {
                        var _comp = [];
                        for (var bi = _data + 20; bi < _dend; bi++) array_push(_comp, _d[bi]);
                        _pix = tiled_zlib(_comp);
                    } else {
                        var _need = _cw * _ch * 4;
                        _pix = array_create(_need, 0);
                        var _lim = min(_need, _dend - (_data + 20));
                        for (var br = 0; br < _lim; br++) _pix[br] = _d[_data + 20 + br];
                    }
                }
                array_push(_cels, {
                    frame: f, layer: _layer, x: _cx, y: _cy, op: _cop,
                    w: _cw, h: _ch, pix: _pix, lien: _lien
                });
            }
            _cpos += _csize;
        }
        _pos = _fend;
    }
    var _canvas = array_create(_w * _h * 4, 0);
    var _nl = array_length(_layers);
    for (var li = 0; li < max(1, _nl); li++) {
        var _vis = true;
        var _lop = 255;
        if (li < _nl) {
            _vis = _layers[li].visible;
            _lop = _layers[li].opacity;
        }
        if (!_vis || _lop <= 0) continue;
        for (var ce = 0; ce < array_length(_cels); ce++) {
            var _cel = _cels[ce];
            if (_cel.frame != 0 || _cel.layer != li) continue;
            var _src = _cel;
            if (_cel.lien >= 0) {
                _src = undefined;
                for (var lk = 0; lk < array_length(_cels); lk++) {
                    if (_cels[lk].frame == _cel.lien && _cels[lk].layer == li && is_array(_cels[lk].pix)) {
                        _src = _cels[lk];
                        break;
                    }
                }
                if (_src == undefined) continue;
            }
            if (!is_array(_src.pix)) continue;
            var _cop2 = _cel.op;
            for (var py = 0; py < _src.h; py++) {
                var _dy = _src.y + py;
                if (_dy < 0 || _dy >= _h) continue;
                for (var px = 0; px < _src.w; px++) {
                    var _dx = _src.x + px;
                    if (_dx < 0 || _dx >= _w) continue;
                    var _pi = (py * _src.w + px) * 4;
                    if (_pi + 3 >= array_length(_src.pix)) continue;
                    var _sr = _src.pix[_pi];
                    var _sg = _src.pix[_pi + 1];
                    var _sb = _src.pix[_pi + 2];
                    var _sa = _src.pix[_pi + 3];
                    var _di = (_dy * _w + _dx) * 4;
                    if (_sa == 255 && _cop2 == 255 && _lop == 255) {
                        _canvas[_di] = _sr;
                        _canvas[_di + 1] = _sg;
                        _canvas[_di + 2] = _sb;
                        _canvas[_di + 3] = 255;
                    } else if (_sa > 0) {
                        var _alpha = (_sa / 255) * (_cop2 / 255) * (_lop / 255);
                        var _da = _canvas[_di + 3] / 255;
                        var _oa = _alpha + _da * (1 - _alpha);
                        if (_oa <= 0) continue;
                        _canvas[_di] = floor(((_sr / 255) * _alpha + (_canvas[_di] / 255) * _da * (1 - _alpha)) / _oa * 255);
                        _canvas[_di + 1] = floor(((_sg / 255) * _alpha + (_canvas[_di + 1] / 255) * _da * (1 - _alpha)) / _oa * 255);
                        _canvas[_di + 2] = floor(((_sb / 255) * _alpha + (_canvas[_di + 2] / 255) * _da * (1 - _alpha)) / _oa * 255);
                        _canvas[_di + 3] = floor(_oa * 255);
                    }
                }
            }
        }
    }
    return { w: _w, h: _h, rgba: _canvas };
}

function tiled_sprite_aseprite(_chemin) {
    var _img = tiled_aseprite_rgba(_chemin);
    if (!is_struct(_img)) return -1;
    var _dir = tiled_dossier_sauve();
    var _tmp = _dir + "lonk_tiled_" + string(current_time) + "_" + string(irandom(9999)) + ".png";
    tiled_png_ecrire(_tmp, _img.w, _img.h, _img.rgba);
    var _spr = -1;
    if (file_exists(_tmp)) _spr = sprite_add(_tmp, 1, false, false, 0, 0);
    if (_spr == -1 && file_exists(_tmp)) _spr = sprite_add(_tmp, 0, false, false, 0, 0);
    if (_spr != -1) array_push(tiled_copies(), _tmp);
    else if (file_exists(_tmp)) file_delete(_tmp);
    if (_spr == -1) show_debug_message("[TILED] Feuille Aseprite non chargée : " + _chemin);
    else show_debug_message("[TILED] Feuille " + string(_img.w) + "×" + string(_img.h) + "  " + _chemin);
    return _spr;
}

function tiled_copies() {
    static _liste = [];
    return _liste;
}

function tiled_dossier_sauve() {
    var _dir = game_save_id;
    if (string_length(_dir) < 1) _dir = temp_directory;
    if (string_length(_dir) < 1) return "";
    var _fin = string_char_at(_dir, string_length(_dir));
    if (_fin != "/" && _fin != "\\") _dir += "/";
    return _dir;
}

function tiled_nom_fichier(_chemin) {
    var _n = string_replace_all(_chemin, "\\", "/");
    var _p = string_last_pos("/", _n);
    if (_p > 0) _n = string_copy(_n, _p + 1, string_length(_n));
    var _dot = string_last_pos(".", _n);
    if (_dot > 0) _n = string_copy(_n, 1, _dot - 1);
    return _n;
}

function tiled_candidats_image(_chemin) {
    var _nom = tiled_nom_fichier(_chemin);
    var _fins = [".png", ".jpg", ".jpeg"];
    var _dirs = [];
    var _proj = filename_dir(GM_project_filename);
    if (_proj != "") {
        array_push(_dirs, _proj + "/datafiles/maps/");
        array_push(_dirs, _proj + "/tilesets/map/");
    }
    var _src = data_source_dir();
    if (_src != "") array_push(_dirs, _src + "maps/");
    var _norm = string_replace_all(_chemin, "\\", "/");
    var _barre = string_last_pos("/", _norm);
    if (_barre > 0) array_push(_dirs, string_copy(_norm, 1, _barre));
    var _td = tiled_dossier_tiled();
    if (_td != "") array_push(_dirs, _td);
    var _out = [];
    for (var d = 0; d < array_length(_dirs); d++) {
        for (var e = 0; e < array_length(_fins); e++) {
            var _p = _dirs[d] + _nom + _fins[e];
            if (file_exists(_p)) array_push(_out, _p);
        }
    }
    if (file_exists(_chemin)) array_push(_out, _chemin);
    if (array_length(_out) == 0) {
        for (var g = 0; g < array_length(_dirs); g++) {
            var _gif = _dirs[g] + _nom + ".gif";
            if (file_exists(_gif)) array_push(_out, _gif);
        }
    }
    return _out;
}

function tiled_sprite_depuis_buffer(_buf, _images, _oy) {
    var _n = buffer_get_size(_buf);
    if (_n < 8) return -1;
    if (_images < 1) _images = 1;
    var _b64 = buffer_base64_encode(_buf, 0, _n);
    var _spr = sprite_add("data:;base64," + _b64, _images, false, false, 0, _oy);
    if (_spr == -1) _spr = sprite_add("data:image/png;base64," + _b64, _images, false, false, 0, _oy);
    if (_spr != -1) sprite_prefetch(_spr);
    return _spr;
}

function tiled_sprite_copie(_chemin) {
    var _buf = buffer_load(_chemin);
    if (_buf == -1) {
        var _alt = string_replace_all(_chemin, "/", "\\");
        if (_alt != _chemin) _buf = buffer_load(_alt);
    }
    if (_buf == -1) return -1;
    var _spr = tiled_sprite_depuis_buffer(_buf, 1, 0);
    if (_spr == -1) {
        var _dir = tiled_dossier_sauve();
        var _ext = tiled_ext(_chemin);
        if (_ext == "" || _ext == "aseprite" || _ext == "ase") _ext = "png";
        var _tmp = _dir + "lonk_tile_" + string(current_time) + "_" + string(irandom(99999)) + "." + _ext;
        buffer_save(_buf, _tmp);
        if (file_exists(_tmp)) _spr = sprite_add(_tmp, 1, false, false, 0, 0);
        if (_spr == -1 && file_exists(_tmp)) _spr = sprite_add(_tmp, 0, false, false, 0, 0);
        if (_spr != -1) {
            sprite_prefetch(_spr);
            array_push(tiled_copies(), _tmp);
        } else if (file_exists(_tmp)) file_delete(_tmp);
    }
    buffer_delete(_buf);
    if (_spr != -1) show_debug_message("[TILED] Texture " + string(sprite_get_width(_spr)) + "×" + string(sprite_get_height(_spr)) + "  " + _chemin);
    else show_debug_message("[TILED] sprite_add a échoué : " + _chemin);
    return _spr;
}

function tiled_sprite_ajouter(_chemin) {
    if (_chemin == "") return -1;
    var _liste = tiled_candidats_image(_chemin);
    for (var i = 0; i < array_length(_liste); i++) {
        var _ext = tiled_ext(_liste[i]);
        if (_ext == "aseprite" || _ext == "ase") continue;
        var _spr = tiled_sprite_copie(_liste[i]);
        if (_spr != -1) return _spr;
    }
    var _ase_liste = [_chemin];
    var _td = tiled_dossier_tiled();
    if (_td != "") array_push(_ase_liste, _td + tiled_nom_fichier(_chemin) + ".aseprite");
    for (var a = 0; a < array_length(_ase_liste); a++) {
        if (!file_exists(_ase_liste[a])) continue;
        if (tiled_ext(_ase_liste[a]) != "aseprite" && tiled_ext(_ase_liste[a]) != "ase") continue;
        var _ase = -1;
        try {
            _ase = tiled_sprite_aseprite(_ase_liste[a]);
        } catch (_err) {
            _ase = -1;
        }
        if (_ase != -1) return _ase;
    }
    show_debug_message("[TILED] Image introuvable : " + _chemin);
    return -1;
}

function tiled_chemin_tuile(_fichier) {
    var _rel = "maps/tuiles/" + _fichier;
    var _src = data_source_dir();
    if (_src != "" && file_exists(_src + _rel)) return _src + _rel;
    var _proj = filename_dir(GM_project_filename);
    if (_proj != "" && file_exists(_proj + "/datafiles/" + _rel)) return _proj + "/datafiles/" + _rel;
    if (file_exists(_rel)) return _rel;
    return "";
}

function tiled_sprite_bande(_chemin, _images, _oy) {
    if (_chemin == "") return -1;
    var _spr = sprite_add(_chemin, _images, false, false, 0, _oy);
    if (_spr == -1) {
        var _alt = string_replace_all(_chemin, "/", "\\");
        if (_alt != _chemin) _spr = sprite_add(_alt, _images, false, false, 0, _oy);
    }
    if (_spr == -1) {
        var _buf = buffer_load(_chemin);
        if (_buf == -1) {
            var _alt2 = string_replace_all(_chemin, "/", "\\");
            if (_alt2 != _chemin) _buf = buffer_load(_alt2);
        }
        if (_buf != -1) {
            _spr = tiled_sprite_depuis_buffer(_buf, _images, _oy);
            buffer_delete(_buf);
        }
    }
    if (_spr != -1 && _images > 1 && sprite_get_number(_spr) < _images) {
        if (sprite_exists(_spr)) sprite_delete(_spr);
        return -1;
    }
    if (_spr != -1) sprite_prefetch(_spr);
    return _spr;
}

function tiled_charger_morceaux(_prefixe, _nombre, _oy) {
    var _liste = [];
    var _ok = 0;
    for (var i = 0; i < _nombre; i++) {
        var _num = string(i);
        if (i < 10) _num = "0" + _num;
        var _s = tiled_sprite_bande(tiled_chemin_tuile(_prefixe + "_" + _num + ".png"), 1, _oy);
        array_push(_liste, _s);
        if (_s != -1) _ok++;
    }
    if (_ok <= 0) return undefined;
    return _liste;
}

/// @description Feuille du projet (herbes_zone_a, tm_futaie arterielle…). Les tirets du .tsx deviennent des soulignés.
function tiled_sprite_projet_nom(_nom) {
    if (!is_string(_nom) || _nom == "") return -1;
    var _base = _nom;
    var _pt = string_last_pos(".", _base);
    if (_pt > 1) _base = string_copy(_base, 1, _pt - 1);
    var _sous = string_replace_all(_base, "-", "_");
    var _essais = [ _base, _sous, string_replace_all(_sous, "_", " "), string_replace_all(_base, "_", " ") ];
    for (var i = 0; i < array_length(_essais); i++) {
        var _id = asset_get_index(_essais[i]);
        if (_id != -1 && sprite_exists(_id)) return _id;
    }
    return -1;
}

function tiled_sprite_feuille(_ts) {
    _ts.bande = false;
    _ts.externe = true;
    var _feuille = tiled_sprite_projet_nom(tiled_nom_fichier(_ts.image));
    if (_feuille == -1 && variable_struct_exists(_ts, "nom")) _feuille = tiled_sprite_projet_nom(_ts.nom);
    if (_feuille != -1 && sprite_get_width(_feuille) >= _ts.tuile_l && sprite_get_height(_feuille) >= _ts.tuile_h) {
        _ts.externe = false;
        show_debug_message("[TILED] Feuille " + sprite_get_name(_feuille));
        return _feuille;
    }
    var _nom = string_lower(tiled_nom_fichier(_ts.image));
    var _fichier = "";
    var _prefixe = "";
    var _cle = "";
    var _nombre = 0;
    if (string_pos("futaie", _nom) > 0) {
        _fichier = "futaie.png";
        _prefixe = "futaie";
        _cle = "spr_tuile_futaie";
        _nombre = 25;
    } else if (string_pos("tree", _nom) > 0 || string_pos("arbre", _nom) > 0) {
        _fichier = "arbre.png";
        _prefixe = "arbre";
        _cle = "spr_tuile_arbre";
        _nombre = 3;
    } else if (string_pos("racine", _nom) > 0) {
        _fichier = "racine.png";
        _prefixe = "racine";
        _cle = "spr_tuile_racine";
        _nombre = 3;
    }
    if (_cle != "") {
        var _proj = asset_get_index(_cle);
        if (_proj != -1 && sprite_exists(_proj) && sprite_get_number(_proj) >= 1) {
            _ts.externe = false;
            _ts.bande = true;
            show_debug_message("[TILED] Sprite " + _cle + "  " + string(sprite_get_number(_proj)) + " images");
            return _proj;
        }
        var _bande = tiled_sprite_bande(tiled_chemin_tuile(_fichier), _nombre, _ts.tuile_h);
        if (_bande != -1) {
            _ts.bande = true;
            show_debug_message("[TILED] Bande " + _fichier + "  " + string(sprite_get_number(_bande)));
            return _bande;
        }
        var _morceaux = tiled_charger_morceaux(_prefixe, _nombre, _ts.tuile_h);
        if (is_array(_morceaux)) {
            _ts.morceaux = _morceaux;
            show_debug_message("[TILED] Tuiles séparées " + _prefixe);
            return -1;
        }
        show_debug_message("[TILED] Sprite projet introuvable : " + _cle);
    }
    return tiled_sprite_ajouter(_ts.image);
}

function tiled_tileset_xml(_tag, _inner, _dossier, _chemin_tsx) {
    var _premier = floor(tiled_attr_reel(_tag, "firstgid", 1));
    var _source = tiled_attr(_tag, "source");
    var _tuile_l = floor(tiled_attr_reel(_tag, "tilewidth", 0));
    var _tuile_h = floor(tiled_attr_reel(_tag, "tileheight", 0));
    var _colonnes = floor(tiled_attr_reel(_tag, "columns", 0));
    var _marge = floor(tiled_attr_reel(_tag, "margin", 0));
    var _espace = floor(tiled_attr_reel(_tag, "spacing", 0));
    var _img = "";
    var _img_l = 0;
    var _img_h = 0;
    var _base = _dossier;
    if (_source != "") {
        var _tsx = tiled_joindre(_dossier, _source);
        var _xml = tiled_lire_texte(_tsx);
        if (_xml == "") {
            var _nom_tsx = string_replace_all(_source, "\\", "/");
            var _coupure = string_last_pos("/", _nom_tsx);
            if (_coupure > 0) _nom_tsx = string_copy(_nom_tsx, _coupure + 1, string_length(_nom_tsx));
            var _essais = [];
            var _td = tiled_dossier_tiled();
            if (_td != "") array_push(_essais, _td + _nom_tsx);
            array_push(_essais, _dossier + _nom_tsx);
            array_push(_essais, "maps/" + _nom_tsx);
            if (data_source_dir() != "") array_push(_essais, data_source_dir() + "maps/" + _nom_tsx);
            for (var _ei = 0; _ei < array_length(_essais); _ei++) {
                if (!file_exists(_essais[_ei])) continue;
                _tsx = _essais[_ei];
                _xml = tiled_lire_texte(_tsx);
                if (_xml != "") break;
            }
        }
        if (_xml == "") {
            show_debug_message("[TILED] Jeu de tuiles introuvable : " + _tsx);
            return undefined;
        }
        var _bal = tiled_balise(_xml, "tileset", 1);
        if (_bal == undefined) return undefined;
        if (_tuile_l <= 0) _tuile_l = floor(tiled_attr_reel(_bal.tag, "tilewidth", 16));
        if (_tuile_h <= 0) _tuile_h = floor(tiled_attr_reel(_bal.tag, "tileheight", 16));
        if (_colonnes <= 0) _colonnes = floor(tiled_attr_reel(_bal.tag, "columns", 0));
        _marge = floor(tiled_attr_reel(_bal.tag, "margin", _marge));
        _espace = floor(tiled_attr_reel(_bal.tag, "spacing", _espace));
        _inner = _bal.inner;
        _base = tiled_dossier(_tsx);
    }
    var _image = tiled_balise(_inner, "image", 1);
    if (_image != undefined) {
        _img = tiled_attr(_image.tag, "source");
        _img_l = floor(tiled_attr_reel(_image.tag, "width", 0));
        _img_h = floor(tiled_attr_reel(_image.tag, "height", 0));
    }
    if (_tuile_l <= 0) _tuile_l = 16;
    if (_tuile_h <= 0) _tuile_h = 16;
    if (_colonnes <= 0 && _img_l > 0) {
        _colonnes = max(1, (_img_l - _marge) div max(1, _tuile_l + _espace));
    }
    if (_colonnes <= 0) _colonnes = 1;
    var _chemin_img = tiled_joindre(_base, _img);
    return {
        premier: _premier,
        tuile_l: _tuile_l,
        tuile_h: _tuile_h,
        colonnes: _colonnes,
        marge: _marge,
        espace: _espace,
        image: _chemin_img,
        nom: tiled_nom_fichier(_source != "" ? _source : _img),
        sprite: -1,
        externe: true,
        gm: -1
    };
}

function tiled_tileset_json(_ts, _dossier) {
    var _premier = variable_struct_exists(_ts, "firstgid") ? floor(_ts.firstgid) : 1;
    var _source = variable_struct_exists(_ts, "source") ? string(_ts.source) : "";
    var _base = _dossier;
    var _def = _ts;
    if (_source != "") {
        var _chemin = tiled_joindre(_dossier, _source);
        var _txt = tiled_lire_texte(_chemin);
        if (_txt == "") return undefined;
        if (string_char_at(tiled_trim(_txt), 1) == "{") {
            try {
                _def = json_parse(_txt);
            } catch (_e) {
                return undefined;
            }
        } else {
            return tiled_tileset_xml("<tileset firstgid=\"" + string(_premier) + "\" source=\"" + _source + "\"/>", "", _dossier, _chemin);
        }
        _base = tiled_dossier(_chemin);
    }
    var _tuile_l = variable_struct_exists(_def, "tilewidth") ? floor(_def.tilewidth) : 16;
    var _tuile_h = variable_struct_exists(_def, "tileheight") ? floor(_def.tileheight) : 16;
    var _colonnes = variable_struct_exists(_def, "columns") ? floor(_def.columns) : 0;
    var _marge = variable_struct_exists(_def, "margin") ? floor(_def.margin) : 0;
    var _espace = variable_struct_exists(_def, "spacing") ? floor(_def.spacing) : 0;
    var _img = variable_struct_exists(_def, "image") ? string(_def.image) : "";
    var _img_l = variable_struct_exists(_def, "imagewidth") ? floor(_def.imagewidth) : 0;
    if (_colonnes <= 0 && _img_l > 0) _colonnes = max(1, (_img_l - _marge) div max(1, _tuile_l + _espace));
    if (_colonnes <= 0) _colonnes = 1;
    return {
        premier: _premier,
        tuile_l: _tuile_l,
        tuile_h: _tuile_h,
        colonnes: _colonnes,
        marge: _marge,
        espace: _espace,
        image: tiled_joindre(_base, _img),
        nom: tiled_nom_fichier(_source != "" ? _source : _img),
        sprite: -1,
        externe: true,
        gm: -1
    };
}

function tiled_carte_vide() {
    return {
        ok: false,
        fichier: "",
        largeur: 0,
        hauteur: 0,
        tuile_l: 16,
        tuile_h: 16,
        colonnes: 0,
        lignes: 0,
        tilesets: [],
        calques: [],
        murs: [],
        collision: false,
        joueur: undefined,
        pnj: undefined,
        origine_x: 0,
        origine_y: 0
    };
}

function tiled_propriete_xml(_inner, _nom) {
    var _p = 1;
    while (true) {
        var _b = tiled_balise(_inner, "property", _p);
        if (_b == undefined) return "";
        if (tiled_nom_bas(tiled_attr(_b.tag, "name")) == tiled_nom_bas(_nom)) {
            var _v = tiled_attr(_b.tag, "value");
            if (_v == "" && !_b.vide) _v = tiled_trim(_b.inner);
            return _v;
        }
        _p = _b.suite;
    }
}

/// Les pieds sont le point, ou le bas du rectangle (une tuile Tiled a son origine en bas).
function tiled_pieds(_x, _y, _w, _h) {
    var _px = _x;
    var _py = _y;
    if (_w > 0) _px += _w * 0.5;
    if (_h > 0) _py += _h;
    return { x: _px, y: _py };
}

function tiled_lire_objets_xml(_inner, _calque_collision, _carte, _groupe) {
    if (_calque_collision) _carte.collision = true;
    var _p = 1;
    while (true) {
        var _b = tiled_balise(_inner, "object", _p);
        if (_b == undefined) break;
        _p = _b.suite;
        var _nom = tiled_attr(_b.tag, "name");
        var _type = tiled_attr(_b.tag, "type");
        var _classe = tiled_attr(_b.tag, "class");
        var _x = tiled_attr_reel(_b.tag, "x", 0);
        var _y = tiled_attr_reel(_b.tag, "y", 0);
        var _w = tiled_attr_reel(_b.tag, "width", 0);
        var _h = tiled_attr_reel(_b.tag, "height", 0);
        var _gid = tiled_attr(_b.tag, "gid");
        if (_gid != "" && _h > 0) _y -= _h;
        var _etiq = _classe;
        if (_etiq == "") _etiq = _type;
        if (_etiq == "") _etiq = _nom;
        if (_etiq == "") _etiq = _groupe;
        var _pieds = tiled_pieds(_x, _y, _w, _h);
        if (tiled_est_joueur(_etiq) || tiled_est_joueur(_nom)) {
            _carte.joueur = _pieds;
        }
        if (tiled_est_pnj(_etiq) || tiled_est_pnj(_nom)) {
            var _creature = tiled_propriete_xml(_b.inner, "creature");
            if (_creature == "") _creature = tiled_propriete_xml(_b.inner, "id");
            _carte.pnj = { x: _pieds.x, y: _pieds.y, creature: _creature };
        }
        var _mur = _calque_collision || tiled_est_collision(_etiq) || tiled_est_collision(_nom);
        if (_mur && _w > 0 && _h > 0) {
            _carte.collision = true;
            array_push(_carte.murs, { l: _x, t: _y, r: _x + _w, b: _y + _h });
        }
    }
}

function tiled_fusion(_solid, _w, _h, _tw, _th) {
    var _par = array_create(_h);
    for (var _lig = 0; _lig < _h; _lig++) {
        _par[_lig] = [];
        var _col = 0;
        while (_col < _w) {
            if (_solid[_lig * _w + _col] == 0) {
                _col++;
                continue;
            }
            var _x0 = _col;
            _col++;
            while (_col < _w && _solid[_lig * _w + _col] != 0) _col++;
            array_push(_par[_lig], { x0: _x0, x1: _col, pris: false });
        }
    }
    var _murs = [];
    for (var y0 = 0; y0 < _h; y0++) {
        var _ligne = _par[y0];
        for (var i = 0; i < array_length(_ligne); i++) {
            if (_ligne[i].pris) continue;
            var _x0b = _ligne[i].x0;
            var _x1b = _ligne[i].x1;
            var _y1 = y0;
            _ligne[i].pris = true;
            var _suite = true;
            while (_suite && _y1 + 1 < _h) {
                _suite = false;
                var _suiv = _par[_y1 + 1];
                for (var j = 0; j < array_length(_suiv); j++) {
                    if (_suiv[j].pris) continue;
                    if (_suiv[j].x0 == _x0b && _suiv[j].x1 == _x1b) {
                        _suiv[j].pris = true;
                        _y1 += 1;
                        _suite = true;
                        break;
                    }
                }
            }
            array_push(_murs, {
                l: _x0b * _tw,
                t: y0 * _th,
                r: _x1b * _tw,
                b: (_y1 + 1) * _th
            });
        }
    }
    return _murs;
}

function tiled_poser_collision(_carte, _gids) {
    var _n = _carte.colonnes * _carte.lignes;
    if (!variable_struct_exists(_carte, "solid") || !is_array(_carte.solid)) {
        _carte.solid = array_create(_n, 0);
    }
    _carte.collision = true;
    var _lim = min(_n, array_length(_gids));
    for (var i = 0; i < _lim; i++) {
        var _g = _gids[i];
        if (_g < 0) _g += 4294967296;
        if ((_g & 536870911) != 0) _carte.solid[i] = 1;
    }
}

/// @description Tileset du projet dont le nom reprend le fichier Tiled (espaces et tirets deviennent des soulignés).
function tiled_tileset_projet(_nom) {
    if (!is_string(_nom) || _nom == "") return -1;
    var _base = _nom;
    var _pt = string_last_pos(".", _base);
    if (_pt > 1) _base = string_copy(_base, 1, _pt - 1);
    var _u = string_replace_all(string_replace_all(_base, " ", "_"), "-", "_");
    var _id = asset_get_index(_u);
    if (_id == -1) return -1;
    var _nom_ts = "";
    try {
        _nom_ts = tileset_get_name(_id);
    } catch (_e) {
        return -1;
    }
    if (!is_string(_nom_ts) || string_lower(_nom_ts) != string_lower(_u)) return -1;
    return _id;
}

function tiled_finir(_carte) {
    if (_carte.colonnes <= 0 || _carte.lignes <= 0) return undefined;
    if (_carte.colonnes * _carte.lignes > 1000000) {
        show_debug_message("[TILED] Carte trop grande.");
        return undefined;
    }
    _carte.largeur = _carte.colonnes * _carte.tuile_l;
    _carte.hauteur = _carte.lignes * _carte.tuile_h;
    if (variable_struct_exists(_carte, "solid") && is_array(_carte.solid)) {
        var _tuiles = tiled_fusion(_carte.solid, _carte.colonnes, _carte.lignes, _carte.tuile_l, _carte.tuile_h);
        for (var i = 0; i < array_length(_tuiles); i++) array_push(_carte.murs, _tuiles[i]);
    }
    for (var t = 0; t < array_length(_carte.tilesets); t++) {
        var _ts = _carte.tilesets[t];
        _ts.sprite = tiled_sprite_feuille(_ts);
        var _nom_ts = variable_struct_exists(_ts, "nom") ? _ts.nom : tiled_nom_fichier(_ts.image);
        _ts.gm = tiled_tileset_projet(_nom_ts);
        if (_ts.gm == -1) _ts.gm = tiled_tileset_projet(tiled_nom_fichier(_ts.image));
    }
    _carte.ok = true;
    show_debug_message("[TILED] " + _carte.fichier
        + "  " + string(_carte.colonnes) + "×" + string(_carte.lignes)
        + "  murs " + string(array_length(_carte.murs)));
    return _carte;
}

function tiled_bornes_pixel(_b, _x, _y, _w, _h) {
    var _x2 = _x + _w;
    var _y2 = _y + _h;
    if (!variable_struct_exists(_b, "ok") || !_b.ok) {
        _b.ok = true;
        _b.minx = _x;
        _b.miny = _y;
        _b.maxx = _x2;
        _b.maxy = _y2;
        return;
    }
    if (_x < _b.minx) _b.minx = _x;
    if (_y < _b.miny) _b.miny = _y;
    if (_x2 > _b.maxx) _b.maxx = _x2;
    if (_y2 > _b.maxy) _b.maxy = _y2;
}

function tiled_gids_ecrire(_gids, _cols, _ox, _oy, _cx, _cy, _cw, _ch, _data) {
    if (!is_array(_data)) return;
    var _n = min(array_length(_data), _cw * _ch);
    for (var i = 0; i < _n; i++) {
        var _g = _data[i];
        if (_g < 0) _g += 4294967296;
        if ((_g & 536870911) == 0) continue;
        var _tx = _cx + (i mod _cw);
        var _ty = _cy + (i div _cw);
        var _gi = (_tx - _ox) + (_ty - _oy) * _cols;
        if (_gi < 0 || _gi >= array_length(_gids)) continue;
        _gids[_gi] = _g;
    }
}

function tiled_origine_murs(_carte) {
    var _ox = _carte.origine_x;
    var _oy = _carte.origine_y;
    if (_ox == 0 && _oy == 0) return;
    for (var i = 0; i < array_length(_carte.murs); i++) {
        var _m = _carte.murs[i];
        _m.l += _ox;
        _m.t += _oy;
        _m.r += _ox;
        _m.b += _oy;
    }
}

function tiled_infini_bornes(_layers, _b, _prof) {
    if (!is_array(_layers) || _prof > 8) return;
    for (var i = 0; i < array_length(_layers); i++) {
        var _layer = _layers[i];
        if (!is_struct(_layer)) continue;
        var _type = variable_struct_exists(_layer, "type") ? string(_layer.type) : "";
        if (_type == "group" && variable_struct_exists(_layer, "layers")) {
            tiled_infini_bornes(_layer.layers, _b, _prof + 1);
            continue;
        }
        if (!variable_struct_exists(_layer, "chunks") || !is_array(_layer.chunks)) continue;
        var _chunks = _layer.chunks;
        for (var c = 0; c < array_length(_chunks); c++) {
            var _ch = _chunks[c];
            if (!is_struct(_ch)) continue;
            var _cx = variable_struct_exists(_ch, "x") ? floor(_ch.x) : 0;
            var _cy = variable_struct_exists(_ch, "y") ? floor(_ch.y) : 0;
            var _cw = variable_struct_exists(_ch, "width") ? floor(_ch.width) : 0;
            var _chh = variable_struct_exists(_ch, "height") ? floor(_ch.height) : 0;
            if (_cw < 1 || _chh < 1) continue;
            tiled_bornes_pixel(_b, _cx, _cy, _cw, _chh);
        }
    }
}

function tiled_infini_calques(_layers, _carte, _ox, _oy, _prof) {
    if (!is_array(_layers) || _prof > 8) return;
    var _n = _carte.colonnes * _carte.lignes;
    for (var i = 0; i < array_length(_layers); i++) {
        var _layer = _layers[i];
        if (!is_struct(_layer)) continue;
        var _nom = variable_struct_exists(_layer, "name") ? string(_layer.name) : "";
        var _type = variable_struct_exists(_layer, "type") ? string(_layer.type) : "";
        var _cache = variable_struct_exists(_layer, "visible") && !_layer.visible;
        if (_type == "group" && variable_struct_exists(_layer, "layers")) {
            tiled_infini_calques(_layer.layers, _carte, _ox, _oy, _prof + 1);
            continue;
        }
        if (!variable_struct_exists(_layer, "chunks") || !is_array(_layer.chunks)) continue;
        var _bn = tiled_nom_bas(_nom);
        var _jeu = (string_pos("volant", _bn) > 0) || _bn == "herbu" || _bn == "herbe" || string_pos("herbu_", _bn) == 1 || string_pos("herbe_", _bn) == 1;
        if (_cache && !tiled_est_collision(_nom) && !_jeu) continue;
        var _gids = array_create(_n, 0);
        var _chunks = _layer.chunks;
        for (var c = 0; c < array_length(_chunks); c++) {
            var _ch = _chunks[c];
            if (!is_struct(_ch) || !variable_struct_exists(_ch, "data")) continue;
            var _cx = variable_struct_exists(_ch, "x") ? floor(_ch.x) : 0;
            var _cy = variable_struct_exists(_ch, "y") ? floor(_ch.y) : 0;
            var _cw = variable_struct_exists(_ch, "width") ? floor(_ch.width) : 0;
            var _chh = variable_struct_exists(_ch, "height") ? floor(_ch.height) : 0;
            if (_cw < 1 || _chh < 1) continue;
            tiled_gids_ecrire(_gids, _carte.colonnes, _ox, _oy, _cx, _cy, _cw, _chh, _ch.data);
        }
        if (tiled_est_collision(_nom)) tiled_poser_collision(_carte, _gids);
        var _special = _jeu || tiled_est_collision(_nom);
        if (!_cache) array_push(_carte.calques, { nom: _nom, gids: _gids, hors_salle: false, jeu: _special });
        else if (_jeu) array_push(_carte.calques, { nom: _nom, gids: _gids, hors_salle: true, jeu: true });
    }
}

function tiled_infini_preparer(_carte, _b) {
    if (!variable_struct_exists(_b, "ok") || !_b.ok) return false;
    _carte.colonnes = _b.maxx - _b.minx;
    _carte.lignes = _b.maxy - _b.miny;
    if (_carte.colonnes < 1 || _carte.lignes < 1) return false;
    if (_carte.colonnes * _carte.lignes > 1000000) {
        show_debug_message("[TILED] Carte trop grande.");
        return false;
    }
    _carte.origine_x = _b.minx * _carte.tuile_l;
    _carte.origine_y = _b.miny * _carte.tuile_h;
    return true;
}

function tiled_infini_json(_racine, _chemin) {
    var _carte = tiled_carte_vide();
    _carte.fichier = _chemin;
    _carte.tuile_l = variable_struct_exists(_racine, "tilewidth") ? floor(_racine.tilewidth) : 16;
    _carte.tuile_h = variable_struct_exists(_racine, "tileheight") ? floor(_racine.tileheight) : 16;
    var _dossier = tiled_dossier(_chemin);
    if (variable_struct_exists(_racine, "tilesets") && is_array(_racine.tilesets)) {
        for (var t = 0; t < array_length(_racine.tilesets); t++) {
            var _def = tiled_tileset_json(_racine.tilesets[t], _dossier);
            if (_def != undefined) array_push(_carte.tilesets, _def);
        }
    }
    var _b = { ok: false };
    if (variable_struct_exists(_racine, "layers")) tiled_infini_bornes(_racine.layers, _b, 0);
    if (!tiled_infini_preparer(_carte, _b)) return undefined;
    if (variable_struct_exists(_racine, "layers")) tiled_infini_calques(_racine.layers, _carte, _b.minx, _b.miny, 0);
    var _fait = tiled_finir(_carte);
    if (!is_struct(_fait)) return undefined;
    tiled_origine_murs(_fait);
    if (variable_struct_exists(_racine, "layers")) tiled_json_couches(_racine.layers, _fait, _fait.colonnes * _fait.lignes, 0);
    show_debug_message("[TILED] origine " + string(_fait.origine_x) + "," + string(_fait.origine_y));
    return _fait;
}

function tiled_infini_xml_chunks(_data_inner, _b, _carte, _gids, _ox, _oy) {
    var _p = 1;
    var _garde = 0;
    while (_garde < 4096) {
        _garde++;
        var _ch = tiled_balise(_data_inner, "chunk", _p);
        if (_ch == undefined) break;
        _p = _ch.suite;
        var _cx = floor(tiled_attr_reel(_ch.tag, "x", 0));
        var _cy = floor(tiled_attr_reel(_ch.tag, "y", 0));
        var _cw = floor(tiled_attr_reel(_ch.tag, "width", 0));
        var _chh = floor(tiled_attr_reel(_ch.tag, "height", 0));
        if (_cw < 1 || _chh < 1) continue;
        if (is_struct(_b)) tiled_bornes_pixel(_b, _cx, _cy, _cw, _chh);
        if (is_array(_gids)) {
            var _data = tiled_gids_csv(_ch.inner, _cw * _chh);
            tiled_gids_ecrire(_gids, _carte.colonnes, _ox, _oy, _cx, _cy, _cw, _chh, _data);
        }
    }
}

function tiled_infini_xml(_map, _chemin) {
    var _carte = tiled_carte_vide();
    _carte.fichier = _chemin;
    _carte.tuile_l = floor(tiled_attr_reel(_map.tag, "tilewidth", 16));
    _carte.tuile_h = floor(tiled_attr_reel(_map.tag, "tileheight", 16));
    var _dossier = tiled_dossier(_chemin);
    var _p = 1;
    var _garde = 0;
    while (_garde < 64) {
        _garde++;
        var _ts = tiled_balise(_map.inner, "tileset", _p);
        if (_ts == undefined) break;
        _p = _ts.suite;
        var _def = tiled_tileset_xml(_ts.tag, _ts.inner, _dossier, "");
        if (_def != undefined) array_push(_carte.tilesets, _def);
    }
    var _b = { ok: false };
    var _lp = 1;
    var _lg = 0;
    while (_lg < 64) {
        _lg++;
        var _layer = tiled_balise(_map.inner, "layer", _lp);
        if (_layer == undefined) break;
        _lp = _layer.suite;
        var _data = tiled_balise(_layer.inner, "data", 1);
        if (_data == undefined) continue;
        tiled_infini_xml_chunks(_data.inner, _b, _carte, undefined, 0, 0);
    }
    if (!tiled_infini_preparer(_carte, _b)) return undefined;
    _lp = 1;
    _lg = 0;
    while (_lg < 64) {
        _lg++;
        var _layer2 = tiled_balise(_map.inner, "layer", _lp);
        if (_layer2 == undefined) break;
        _lp = _layer2.suite;
        var _nom = tiled_attr(_layer2.tag, "name");
        var _cache = (tiled_attr(_layer2.tag, "visible") == "0");
        var _bn = tiled_nom_bas(_nom);
        var _jeu = (string_pos("volant", _bn) > 0) || _bn == "herbu" || _bn == "herbe" || string_pos("herbu_", _bn) == 1 || string_pos("herbe_", _bn) == 1;
        if (_cache && !tiled_est_collision(_nom) && !_jeu) continue;
        var _data2 = tiled_balise(_layer2.inner, "data", 1);
        if (_data2 == undefined) continue;
        var _gids = array_create(_carte.colonnes * _carte.lignes, 0);
        tiled_infini_xml_chunks(_data2.inner, undefined, _carte, _gids, _b.minx, _b.miny);
        if (tiled_est_collision(_nom)) tiled_poser_collision(_carte, _gids);
        var _special = _jeu || tiled_est_collision(_nom);
        if (!_cache) array_push(_carte.calques, { nom: _nom, gids: _gids, hors_salle: false, jeu: _special });
        else if (_jeu) array_push(_carte.calques, { nom: _nom, gids: _gids, hors_salle: true, jeu: true });
    }
    var _fait = tiled_finir(_carte);
    if (!is_struct(_fait)) return undefined;
    tiled_origine_murs(_fait);
    var _op = 1;
    var _og = 0;
    while (_og < 32) {
        _og++;
        var _ogrp = tiled_balise(_map.inner, "objectgroup", _op);
        if (_ogrp == undefined) break;
        _op = _ogrp.suite;
        var _on = tiled_attr(_ogrp.tag, "name");
        var _col = tiled_est_collision(_on);
        if (tiled_attr(_ogrp.tag, "visible") == "0" && !_col) continue;
        tiled_lire_objets_xml(_ogrp.inner, _col, _fait, _on);
    }
    show_debug_message("[TILED] origine " + string(_fait.origine_x) + "," + string(_fait.origine_y));
    return _fait;
}

function tiled_depuis_xml(_xml, _chemin) {
    var _map = tiled_balise(_xml, "map", 1);
    if (_map == undefined) return undefined;
    if (tiled_attr(_map.tag, "infinite") == "1") return tiled_infini_xml(_map, _chemin);
    var _carte = tiled_carte_vide();
    _carte.fichier = _chemin;
    _carte.colonnes = floor(tiled_attr_reel(_map.tag, "width", 0));
    _carte.lignes = floor(tiled_attr_reel(_map.tag, "height", 0));
    _carte.tuile_l = floor(tiled_attr_reel(_map.tag, "tilewidth", 16));
    _carte.tuile_h = floor(tiled_attr_reel(_map.tag, "tileheight", 16));
    var _dossier = tiled_dossier(_chemin);
    var _p = 1;
    var _garde = 0;
    while (_garde < 64) {
        _garde++;
        var _ts = tiled_balise(_map.inner, "tileset", _p);
        if (_ts == undefined) break;
        _p = _ts.suite;
        var _def = tiled_tileset_xml(_ts.tag, _ts.inner, _dossier, "");
        if (_def != undefined) array_push(_carte.tilesets, _def);
    }
    var _lp = 1;
    var _lg = 0;
    while (_lg < 64) {
        _lg++;
        var _layer = tiled_balise(_map.inner, "layer", _lp);
        if (_layer == undefined) break;
        _lp = _layer.suite;
        var _nom = tiled_attr(_layer.tag, "name");
        var _cache = (tiled_attr(_layer.tag, "visible") == "0");
        if (_cache && !tiled_est_collision(_nom)) continue;
        var _data = tiled_balise(_layer.inner, "data", 1);
        if (_data == undefined) continue;
        var _gids = tiled_gids_data(_data.inner, _data.tag, _carte.colonnes * _carte.lignes);
        if (!is_array(_gids)) continue;
        if (tiled_est_collision(_nom)) tiled_poser_collision(_carte, _gids);
        if (!_cache) array_push(_carte.calques, { nom: _nom, gids: _gids });
    }
    var _op = 1;
    var _og = 0;
    while (_og < 32) {
        _og++;
        var _ogrp = tiled_balise(_map.inner, "objectgroup", _op);
        if (_ogrp == undefined) break;
        _op = _ogrp.suite;
        var _on = tiled_attr(_ogrp.tag, "name");
        var _col = tiled_est_collision(_on);
        if (tiled_attr(_ogrp.tag, "visible") == "0" && !_col) continue;
        tiled_lire_objets_xml(_ogrp.inner, _col, _carte, _on);
    }
    return tiled_finir(_carte);
}

function tiled_gids_json(_data, _nombre) {
    if (!is_array(_data)) return undefined;
    var _out = array_create(_nombre, 0);
    var _n = min(_nombre, array_length(_data));
    for (var i = 0; i < _n; i++) {
        var _g = _data[i];
        if (_g < 0) _g += 4294967296;
        _out[i] = _g;
    }
    return _out;
}

function tiled_depuis_json(_racine, _chemin) {
    if (!is_struct(_racine)) return undefined;
    if (variable_struct_exists(_racine, "infinite") && _racine.infinite) return tiled_infini_json(_racine, _chemin);
    var _carte = tiled_carte_vide();
    _carte.fichier = _chemin;
    _carte.colonnes = variable_struct_exists(_racine, "width") ? floor(_racine.width) : 0;
    _carte.lignes = variable_struct_exists(_racine, "height") ? floor(_racine.height) : 0;
    _carte.tuile_l = variable_struct_exists(_racine, "tilewidth") ? floor(_racine.tilewidth) : 16;
    _carte.tuile_h = variable_struct_exists(_racine, "tileheight") ? floor(_racine.tileheight) : 16;
    var _dossier = tiled_dossier(_chemin);
    if (variable_struct_exists(_racine, "tilesets") && is_array(_racine.tilesets)) {
        for (var t = 0; t < array_length(_racine.tilesets); t++) {
            var _def = tiled_tileset_json(_racine.tilesets[t], _dossier);
            if (_def != undefined) array_push(_carte.tilesets, _def);
        }
    }
    var _nombre = _carte.colonnes * _carte.lignes;
    if (variable_struct_exists(_racine, "layers")) tiled_json_couches(_racine.layers, _carte, _nombre, 0);
    return tiled_finir(_carte);
}

function tiled_json_couches(_layers, _carte, _nombre, _prof) {
    if (!is_array(_layers) || _prof > 8) return;
    for (var i = 0; i < array_length(_layers); i++) {
        var _layer = _layers[i];
        if (!is_struct(_layer)) continue;
        var _nom = variable_struct_exists(_layer, "name") ? string(_layer.name) : "";
        var _type = variable_struct_exists(_layer, "type") ? string(_layer.type) : "";
        var _cache = variable_struct_exists(_layer, "visible") && !_layer.visible;
        if (_cache && !tiled_est_collision(_nom)) continue;
        if (_type == "group" && variable_struct_exists(_layer, "layers")) {
            tiled_json_couches(_layer.layers, _carte, _nombre, _prof + 1);
            continue;
        }
        if (_type == "objectgroup" || (variable_struct_exists(_layer, "objects") && is_array(_layer.objects))) {
            if (tiled_est_collision(_nom)) _carte.collision = true;
            var _objs = _layer.objects;
            for (var o = 0; o < array_length(_objs); o++) {
                var _ob = _objs[o];
                if (!is_struct(_ob)) continue;
                var _on = variable_struct_exists(_ob, "name") ? string(_ob.name) : "";
                var _cl = "";
                if (variable_struct_exists(_ob, "class")) _cl = string(_ob.class);
                else if (variable_struct_exists(_ob, "type")) _cl = string(_ob.type);
                var _ox = variable_struct_exists(_ob, "x") ? _ob.x : 0;
                var _oy = variable_struct_exists(_ob, "y") ? _ob.y : 0;
                var _ow = variable_struct_exists(_ob, "width") ? _ob.width : 0;
                var _oh = variable_struct_exists(_ob, "height") ? _ob.height : 0;
                if (variable_struct_exists(_ob, "gid") && _oh > 0) _oy -= _oh;
                var _pieds = tiled_pieds(_ox, _oy, _ow, _oh);
                var _etiq = (_cl != "") ? _cl : _on;
                if (tiled_est_joueur(_etiq) || tiled_est_joueur(_on)) _carte.joueur = _pieds;
                if (tiled_est_pnj(_etiq) || tiled_est_pnj(_on)) {
                    var _cr = "";
                    if (variable_struct_exists(_ob, "properties") && is_array(_ob.properties)) {
                        for (var pr = 0; pr < array_length(_ob.properties); pr++) {
                            var _pp = _ob.properties[pr];
                            if (!is_struct(_pp) || !variable_struct_exists(_pp, "name")) continue;
                            if (tiled_nom_bas(_pp.name) == "creature" || tiled_nom_bas(_pp.name) == "id") {
                                _cr = string(_pp.value);
                            }
                        }
                    }
                    _carte.pnj = { x: _pieds.x, y: _pieds.y, creature: _cr };
                }
                if ((tiled_est_collision(_nom) || tiled_est_collision(_etiq)) && _ow > 0 && _oh > 0) {
                    _carte.collision = true;
                    array_push(_carte.murs, { l: _ox, t: _oy, r: _ox + _ow, b: _oy + _oh });
                }
            }
            continue;
        }
        if (!variable_struct_exists(_layer, "data") || !is_array(_layer.data)) continue;
        var _gids = tiled_gids_json(_layer.data, _nombre);
        if (!is_array(_gids)) continue;
        if (tiled_est_collision(_nom)) tiled_poser_collision(_carte, _gids);
        if (!_cache) array_push(_carte.calques, { nom: _nom, gids: _gids });
    }
}

function tiled_charger(_chemin) {
    var _txt = tiled_lire_texte(_chemin);
    if (_txt == "") return undefined;
    var _trim = tiled_trim(_txt);
    if (string_char_at(_trim, 1) == "{") {
        var _json = undefined;
        try {
            _json = json_parse(_trim);
        } catch (_e) {
            show_debug_message("[TILED] JSON illisible : " + _chemin);
            return undefined;
        }
        return tiled_depuis_json(_json, _chemin);
    }
    return tiled_depuis_xml(_txt, _chemin);
}

function tiled_fichier_signature(_chemin) {
    if (_chemin == "" || !file_exists(_chemin)) return "";
    var _buf = buffer_load(_chemin);
    if (_buf == -1) return "";
    var _txt = buffer_read(_buf, buffer_text);
    buffer_delete(_buf);
    if (_txt == "") return "";
    return md5_string_utf8(_txt);
}

/// @description Le TMX nommé par aventure.json, sinon le premier de datafiles/maps/.
function tiled_chemin_aventure() {
    data_init();
    var _rel = "";
    if (variable_global_exists("data_aventure") && is_struct(global.data_aventure)
    && variable_struct_exists(global.data_aventure, "carte") && is_struct(global.data_aventure.carte)
    && variable_struct_exists(global.data_aventure.carte, "tmx")) {
        _rel = string(global.data_aventure.carte.tmx);
    }
    if (_rel != "") return tiled_chemin_data(_rel);
    return "";
}

/// @description Première carte Tiled de datafiles/maps/, ou carte.tmx si le JSON la nomme.
function tiled_carte_aventure() {
    var _chemin = tiled_chemin_aventure();
    if (_chemin == "") {
        var _dir = tiled_dossier_maps();
        var _tmx = tiled_lister(_dir, "tmx");
        if (array_length(_tmx) > 0) return tiled_charger(_tmx[0]);
        var _tmj = tiled_lister(_dir, "tmj");
        if (array_length(_tmj) > 0) return tiled_charger(_tmj[0]);
        show_debug_message("[TILED] Aucune carte.");
        return undefined;
    }
    return tiled_charger(_chemin);
}

function tiled_liberer(_carte) {
    if (is_struct(_carte) && variable_struct_exists(_carte, "tilesets")) {
        for (var i = 0; i < array_length(_carte.tilesets); i++) {
            var _ts = _carte.tilesets[i];
            if (variable_struct_exists(_ts, "morceaux") && is_array(_ts.morceaux)) {
                for (var m = 0; m < array_length(_ts.morceaux); m++) {
                    if (_ts.morceaux[m] != -1 && sprite_exists(_ts.morceaux[m])) sprite_delete(_ts.morceaux[m]);
                }
                _ts.morceaux = [];
            }
            var _s = _ts.sprite;
            if (_ts.externe && _s != -1 && sprite_exists(_s)) sprite_delete(_s);
            _ts.sprite = -1;
        }
    }
    var _cs = tiled_copies();
    for (var c = array_length(_cs) - 1; c >= 0; c--) {
        if (file_exists(_cs[c])) file_delete(_cs[c]);
        array_delete(_cs, c, 1);
    }
}

function tiled_jeu(_carte, _gid) {
    if (_gid < 0) _gid += 4294967296;
    var _nu = _gid & 536870911;
    if (_nu <= 0) return undefined;
    var _best = undefined;
    for (var i = 0; i < array_length(_carte.tilesets); i++) {
        var _ts = _carte.tilesets[i];
        if (_ts.premier <= _nu && (_best == undefined || _ts.premier > _best.premier)) _best = _ts;
    }
    if (_best == undefined) return undefined;
    var _morceaux = variable_struct_exists(_best, "morceaux") && is_array(_best.morceaux);
    var _gm = (variable_struct_exists(_best, "gm") && _best.gm != -1) ? _best.gm : -1;
    if (_gm == -1 && !_morceaux && (_best.sprite == -1 || !sprite_exists(_best.sprite))) return undefined;
    var _id = _nu - _best.premier;
    var _col = _id mod _best.colonnes;
    var _row = _id div _best.colonnes;
    return {
        sprite: _best.sprite,
        sx: _best.marge + _col * (_best.tuile_l + _best.espace),
        sy: _best.marge + _row * (_best.tuile_h + _best.espace),
        sw: _best.tuile_l,
        sh: _best.tuile_h,
        indice: _id,
        gm: _gm,
        bande: variable_struct_exists(_best, "bande") && _best.bande,
        morceaux: _morceaux ? _best.morceaux : undefined
    };
}

function tiled_capturer(_surf, _feuille, _sx, _sy, _tw, _th) {
    var _vue = view_camera[0];
    var _ox = 0;
    var _oy = 0;
    var _ow = _tw;
    var _oh = _th;
    var _oa = 0;
    var _a_vue = (_vue != -1);
    if (_a_vue) {
        _ox = camera_get_view_x(_vue);
        _oy = camera_get_view_y(_vue);
        _ow = camera_get_view_width(_vue);
        _oh = camera_get_view_height(_vue);
        _oa = camera_get_view_angle(_vue);
        camera_set_view_pos(_vue, 0, 0);
        camera_set_view_size(_vue, _tw, _th);
        camera_set_view_angle(_vue, 0);
        camera_apply(_vue);
    }
    surface_set_target(_surf);
    if (_a_vue) camera_apply(_vue);
    draw_clear_alpha(c_black, 0);
    draw_set_alpha(1);
    draw_set_color(c_white);
    gpu_set_blendenable(true);
    draw_sprite(_feuille, 0, -_sx, -_sy);
    surface_reset_target();
    if (_a_vue) {
        camera_set_view_pos(_vue, _ox, _oy);
        camera_set_view_size(_vue, _ow, _oh);
        camera_set_view_angle(_vue, _oa);
        camera_apply(_vue);
    }
}

function tiled_decouper(_ts) {
    if (variable_struct_exists(_ts, "morceaux") && is_array(_ts.morceaux)) return;
    if (_ts.sprite == -1 || !sprite_exists(_ts.sprite)) return;
    if (!variable_struct_exists(_ts, "delai")) _ts.delai = 1;
    if (_ts.delai > 0) {
        _ts.delai -= 1;
        sprite_prefetch(_ts.sprite);
        return;
    }
    var _sw = sprite_get_width(_ts.sprite);
    var _sh = sprite_get_height(_ts.sprite);
    var _tuile_l = max(1, _ts.tuile_l);
    var _tuile_h = max(1, _ts.tuile_h);
    if (_sw < _tuile_l || _sh < _tuile_h) return;
    var _surf = surface_create(_tuile_l, _tuile_h);
    if (!surface_exists(_surf)) return;
    var _cols = max(1, _ts.colonnes);
    var _pas_l = max(1, _ts.tuile_l + _ts.espace);
    var _pas_h = max(1, _ts.tuile_h + _ts.espace);
    var _rows = max(1, (_sh - _ts.marge) div _pas_h);
    var _liste = [];
    var _ok = 0;
    for (var row = 0; row < _rows; row++) {
        for (var col = 0; col < _cols; col++) {
            var _sx = _ts.marge + col * _pas_l;
            var _sy = _ts.marge + row * _pas_h;
            if (_sx + _tuile_l > _sw || _sy + _tuile_h > _sh) {
                array_push(_liste, -1);
                continue;
            }
            tiled_capturer(_surf, _ts.sprite, _sx, _sy, _tuile_l, _tuile_h);
            var _sp = sprite_create_from_surface(_surf, 0, 0, _tuile_l, _tuile_h, false, false, 0, _tuile_h);
            array_push(_liste, _sp);
            if (_sp != -1) _ok++;
        }
    }
    surface_free(_surf);
    if (_ok <= 0) return;
    _ts.morceaux = _liste;
    show_debug_message("[TILED] Découpe " + string(_ok) + " tuiles  " + string(_sw) + "×" + string(_sh));
}

function tiled_dessiner(_carte, _vx, _vy, _vw, _vh) {
    if (!is_struct(_carte) || !_carte.ok) return;
    var _tw = _carte.tuile_l;
    var _th = _carte.tuile_h;
    if (_tw < 1) _tw = 16;
    if (_th < 1) _th = 16;
    var _ox = variable_struct_exists(_carte, "origine_x") ? _carte.origine_x : 0;
    var _oy = variable_struct_exists(_carte, "origine_y") ? _carte.origine_y : 0;
    var _salle = variable_struct_exists(_carte, "salle_r");
    var _maxl = _tw;
    var _maxh = _th;
    for (var ms = 0; ms < array_length(_carte.tilesets); ms++) {
        if (_carte.tilesets[ms].tuile_l > _maxl) _maxl = _carte.tilesets[ms].tuile_l;
        if (_carte.tilesets[ms].tuile_h > _maxh) _maxh = _carte.tilesets[ms].tuile_h;
    }
    var _x0 = max(0, floor((_vx - _ox - _maxl) / _tw) - 1);
    var _y0 = max(0, floor((_vy - _oy - _maxh) / _th) - 1);
    var _x1 = min(_carte.colonnes - 1, floor((_vx + _vw - _ox) / _tw));
    var _y1 = min(_carte.lignes - 1, floor((_vy + _vh - _oy + _maxh) / _th));
    if (_x1 < _x0 || _y1 < _y0) return;
    draw_set_alpha(1);
    draw_set_color(c_white);
    gpu_set_blendenable(true);
    for (var c = 0; c < array_length(_carte.calques); c++) {
        var _calque = _carte.calques[c];
        var _hors = variable_struct_exists(_calque, "hors_salle") && _calque.hors_salle;
        var _plein = variable_struct_exists(_carte, "plein") && _carte.plein;
        if (_hors && !_salle && !_plein) continue;
        if (_plein && variable_struct_exists(_calque, "jeu") && _calque.jeu) continue;
        var _gids = _calque.gids;
        for (var ty = _y0; ty <= _y1; ty++) {
            var _ligne = ty * _carte.colonnes;
            for (var tx = _x0; tx <= _x1; tx++) {
                var _i = _ligne + tx;
                if (_i < 0 || _i >= array_length(_gids)) continue;
                var _gid = _gids[_i];
                if (_gid == 0) continue;
                var _wx = _ox + tx * _tw;
                var _wy = _oy + ty * _th;
                if (_salle && _wx >= _carte.salle_l && _wy >= _carte.salle_t && _wx + _tw <= _carte.salle_r && _wy + _th <= _carte.salle_b) continue;
                if (variable_struct_exists(_carte, "prises") && variable_struct_exists(_carte.prises, _calque.nom + "|" + string(floor(_wx / _tw)) + ":" + string(floor(_wy / _th)))) continue;
                var _tuile = tiled_jeu(_carte, _gid);
                if (_tuile == undefined) continue;
                var _g = _gid;
                if (_g < 0) _g += 4294967296;
                var _fh = (_g & 2147483648) != 0;
                var _fv = (_g & 1073741824) != 0;
                if (variable_struct_exists(_tuile, "gm") && _tuile.gm != -1) {
                    var _data = tile_set_index(0, _tuile.indice);
                    if (_fh) _data = tile_set_mirror(_data, true);
                    if (_fv) _data = tile_set_flip(_data, true);
                    draw_tile(_tuile.gm, _data, 0, _wx, _wy);
                    continue;
                }
                var _sp = _tuile.sprite;
                var _img = 0;
                if (is_array(_tuile.morceaux)) {
                    if (_tuile.indice < 0 || _tuile.indice >= array_length(_tuile.morceaux)) continue;
                    _sp = _tuile.morceaux[_tuile.indice];
                } else if (_tuile.bande) {
                    _img = _tuile.indice;
                } else {
                    var _py = _oy + (ty + 1) * _th - _tuile.sh;
                    var _px = _ox + tx * _tw;
                    var _scx2 = 1;
                    if (_fh) {
                        _scx2 = -1;
                        _px += _tuile.sw;
                    }
                    draw_sprite_part_ext(_sp, 0, _tuile.sx, _tuile.sy, _tuile.sw, _tuile.sh, _px, _py, _scx2, 1, c_white, 1);
                    continue;
                }
                if (_sp == -1 || !sprite_exists(_sp)) continue;
                if (_img < 0 || _img >= sprite_get_number(_sp)) continue;
                var _dx = _ox + tx * _tw;
                var _dy = _oy + (ty + 1) * _th;
                var _scx = 1;
                var _scy = 1;
                if (_fh) {
                    _scx = -1;
                    _dx += _tuile.sw;
                }
                if (_fv) {
                    _scy = -1;
                    _dy -= _tuile.sh;
                }
                draw_sprite_ext(_sp, _img, _dx, _dy, _scx, _scy, 0, c_white, 1);
            }
        }
    }
}
