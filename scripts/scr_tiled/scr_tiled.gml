// ============================================================
// scr_tiled — cartes Tiled (TMX / TMJ) et room GameMaker (.yy) pour le test aventure
// voir docs/18-aventure.md
//
// La carte nommée par aventure.json (carte.tmx) remplace le sol de la zone.
// TMX : CSV, JSON, zlib. Room .yy : l'export GameMaker de Tiled.
// Le dessin utilise les sprites du projet, une image par tuile (draw_sprite_ext).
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

function tiled_chemin_data(_rel) {
    if (_rel == "") return "";
    var _src = data_source_dir();
    if (_src != "" && file_exists(_src + _rel)) return _src + _rel;
    if (_src != "" && file_exists(_src + "maps/" + _rel)) return _src + "maps/" + _rel;
    if (file_exists(_rel)) return _rel;
    if (file_exists("maps/" + _rel)) return "maps/" + _rel;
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
    return _n == "collision" || _n == "collisions" || _n == "murs" || _n == "mur" || _n == "solid" || _n == "solide";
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

function tiled_sprite_feuille(_ts) {
    _ts.bande = false;
    _ts.externe = true;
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
        sprite: -1,
        externe: true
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
        sprite: -1,
        externe: true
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
        pnj: undefined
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
    }
    _carte.ok = true;
    show_debug_message("[TILED] " + _carte.fichier
        + "  " + string(_carte.colonnes) + "×" + string(_carte.lignes)
        + "  murs " + string(array_length(_carte.murs)));
    return _carte;
}

function tiled_depuis_xml(_xml, _chemin) {
    var _map = tiled_balise(_xml, "map", 1);
    if (_map == undefined) return undefined;
    if (tiled_attr(_map.tag, "infinite") == "1") {
        show_debug_message("[TILED] Carte infinie non lue. Découper une carte finie.");
        return undefined;
    }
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
    if (variable_struct_exists(_racine, "infinite") && _racine.infinite) {
        show_debug_message("[TILED] Carte infinie non lue.");
        return undefined;
    }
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

// L'export .yy de GameMaker garde des virgules avant } et ].
function tiled_json_souple(_txt) {
    var _out = "";
    var _n = string_length(_txt);
    var _i = 1;
    while (_i <= _n) {
        var _c = string_char_at(_txt, _i);
        if (_c == ",") {
            var _j = _i + 1;
            while (_j <= _n) {
                var _d = string_char_at(_txt, _j);
                if (_d != " " && _d != "\n" && _d != "\r" && _d != "\t") break;
                _j += 1;
            }
            if (_j <= _n) {
                var _e = string_char_at(_txt, _j);
                if (_e == "}" || _e == "]") {
                    _i = _j;
                    continue;
                }
            }
        }
        _out += _c;
        _i += 1;
    }
    return _out;
}

// Feuille Tiled → images déjà dans le projet. Pas de sprite_add.
function tiled_sprite_frames(_nom) {
    var _n = string_lower(string(_nom));
    var _cle = "";
    if (string_pos("futaie", _n) > 0) _cle = "spr_tuile_futaie";
    else if (string_pos("tree", _n) > 0 || string_pos("arbre", _n) > 0) _cle = "spr_tuile_arbre";
    else if (string_pos("racine", _n) > 0) _cle = "spr_tuile_racine";
    if (_cle == "") return -1;
    var _spr = asset_get_index(_cle);
    if (_spr == -1 || !sprite_exists(_spr)) {
        show_debug_message("[TILED] Sprite du projet absent : " + _cle);
        return -1;
    }
    return _spr;
}

function tiled_room_pousser(_carte, _spr, _img, _x, _y, _w, _h) {
    if (_spr == -1 || !sprite_exists(_spr)) return;
    if (_img < 0 || _img >= sprite_get_number(_spr)) return;
    array_push(_carte.dessins, {
        sprite: _spr,
        img: _img,
        x: _x,
        y: _y,
        w: _w,
        h: _h
    });
}

function tiled_room_tuiles(_carte, _layer) {
    if (!variable_struct_exists(_layer, "tiles") || !is_struct(_layer.tiles)) return;
    var _tiles = _layer.tiles;
    if (!variable_struct_exists(_tiles, "TileSerialiseData") || !is_array(_tiles.TileSerialiseData)) return;
    var _cols = variable_struct_exists(_tiles, "SerialiseWidth") ? floor(_tiles.SerialiseWidth) : 0;
    if (_cols < 1) return;
    var _rows = variable_struct_exists(_tiles, "SerialiseHeight") ? floor(_tiles.SerialiseHeight) : 0;
    var _nom = "";
    if (variable_struct_exists(_layer, "tilesetId") && is_struct(_layer.tilesetId) && variable_struct_exists(_layer.tilesetId, "name")) {
        _nom = string(_layer.tilesetId.name);
    }
    var _spr = tiled_sprite_frames(_nom);
    var _gx = variable_struct_exists(_layer, "gridX") ? floor(_layer.gridX) : 32;
    var _gy = variable_struct_exists(_layer, "gridY") ? floor(_layer.gridY) : 32;
    if (_gx < 1) _gx = 32;
    if (_gy < 1) _gy = 32;
    var _ox = variable_struct_exists(_layer, "x") ? _layer.x : 0;
    var _oy = variable_struct_exists(_layer, "y") ? _layer.y : 0;
    var _data = _tiles.TileSerialiseData;
    var _vide = 2147483648;
    for (var ty = 0; ty < _rows; ty++) {
        for (var tx = 0; tx < _cols; tx++) {
            var _i = ty * _cols + tx;
            if (_i >= array_length(_data)) return;
            var _v = _data[_i];
            if (_v >= _vide || _v < 0) continue;
            tiled_room_pousser(_carte, _spr, floor(_v), _ox + tx * _gx, _oy + (ty + 1) * _gy, _gx, _gy);
        }
    }
}

function tiled_room_assets(_carte, _layer, _visible, _col) {
    if (!variable_struct_exists(_layer, "assets") || !is_array(_layer.assets)) return;
    var _assets = _layer.assets;
    for (var i = 0; i < array_length(_assets); i++) {
        var _g = _assets[i];
        if (!is_struct(_g)) continue;
        if (variable_struct_exists(_g, "ignore") && _g.ignore) continue;
        var _sn = "";
        if (variable_struct_exists(_g, "spriteId") && is_struct(_g.spriteId) && variable_struct_exists(_g.spriteId, "name")) {
            _sn = string(_g.spriteId.name);
        }
        var _spr = tiled_sprite_frames(_sn);
        var _gx = variable_struct_exists(_g, "x") ? _g.x : 0;
        var _gy = variable_struct_exists(_g, "y") ? _g.y : 0;
        var _w = variable_struct_exists(_g, "w") ? _g.w : 32;
        var _h = variable_struct_exists(_g, "h") ? _g.h : 32;
        var _u0 = variable_struct_exists(_g, "u0") ? _g.u0 : 0;
        var _u1 = variable_struct_exists(_g, "u1") ? _g.u1 : _w;
        var _tw = _u1 - _u0;
        if (_tw < 1) _tw = _w;
        var _img = 0;
        if (_tw > 0) _img = floor(_u0 / _tw);
        if (_col) {
            var _bw = min(_w, 36);
            var _bx = _gx + (_w - _bw) * 0.5;
            array_push(_carte.murs, { l: _bx, t: _gy + _h - 18, r: _bx + _bw, b: _gy + _h });
        }
        if (!_visible) continue;
        var _sw = _w;
        var _sh = _h;
        if (_spr != -1 && sprite_exists(_spr)) {
            _sw = sprite_get_width(_spr);
            _sh = sprite_get_height(_spr);
        }
        tiled_room_pousser(_carte, _spr, _img, _gx, _gy + _h, _sw, _sh);
    }
}

function tiled_depuis_room(_room, _chemin) {
    if (!is_struct(_room) || !variable_struct_exists(_room, "layers") || !is_array(_room.layers)) return undefined;
    var _carte = tiled_carte_vide();
    _carte.fichier = _chemin;
    _carte.dessins = [];
    var _w = 960;
    var _h = 640;
    if (variable_struct_exists(_room, "roomSettings") && is_struct(_room.roomSettings)) {
        if (variable_struct_exists(_room.roomSettings, "Width")) _w = floor(_room.roomSettings.Width);
        if (variable_struct_exists(_room.roomSettings, "Height")) _h = floor(_room.roomSettings.Height);
    }
    _carte.largeur = _w;
    _carte.hauteur = _h;
    _carte.tuile_l = 32;
    _carte.tuile_h = 32;
    _carte.colonnes = max(1, _w div 32);
    _carte.lignes = max(1, _h div 32);
    var _layers = _room.layers;
    for (var li = array_length(_layers) - 1; li >= 0; li--) {
        var _layer = _layers[li];
        if (!is_struct(_layer)) continue;
        var _nom = variable_struct_exists(_layer, "name") ? string(_layer.name) : "";
        var _visible = true;
        if (variable_struct_exists(_layer, "visible")) _visible = _layer.visible;
        var _col = tiled_est_collision(_nom);
        if (!_visible && !_col) continue;
        var _type = variable_struct_exists(_layer, "resourceType") ? string(_layer.resourceType) : "";
        if (_type == "GMRTileLayer") {
            if (_visible) tiled_room_tuiles(_carte, _layer);
        } else if (_type == "GMRAssetLayer") {
            tiled_room_assets(_carte, _layer, _visible, _col);
        }
    }
    array_push(_carte.murs, { l: -40, t: -240, r: 0, b: _h + 40 });
    array_push(_carte.murs, { l: _w, t: -240, r: _w + 40, b: _h + 40 });
    array_push(_carte.murs, { l: -40, t: -240, r: _w + 40, b: 0 });
    array_push(_carte.murs, { l: -40, t: _h, r: _w + 40, b: _h + 40 });
    _carte.collision = true;
    _carte.ok = array_length(_carte.dessins) > 0;
    show_debug_message("[TILED] Room " + _chemin + "  " + string(_w) + "×" + string(_h)
        + "  images " + string(array_length(_carte.dessins))
        + "  murs " + string(array_length(_carte.murs)));
    if (!_carte.ok) return undefined;
    return _carte;
}

function tiled_charger(_chemin) {
    var _txt = tiled_lire_texte(_chemin);
    if (_txt == "") return undefined;
    var _trim = tiled_trim(_txt);
    if (string_pos("$GMRoom", _txt) > 0) {
        var _souple = tiled_json_souple(_txt);
        var _room = undefined;
        try {
            _room = json_parse(_souple);
        } catch (_e_room) {
            show_debug_message("[TILED] Room illisible : " + _chemin);
            return undefined;
        }
        return tiled_depuis_room(_room, _chemin);
    }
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

/// @description Première carte Tiled de datafiles/maps/, ou carte.tmx si le JSON la nomme.
function tiled_carte_aventure() {
    data_init();
    var _rel = "";
    if (variable_global_exists("data_aventure") && is_struct(global.data_aventure)
    && variable_struct_exists(global.data_aventure, "carte") && is_struct(global.data_aventure.carte)
    && variable_struct_exists(global.data_aventure.carte, "tmx")) {
        _rel = string(global.data_aventure.carte.tmx);
    }
    if (_rel != "") {
        var _nomme = tiled_chemin_data(_rel);
        if (_nomme == "") {
            show_debug_message("[TILED] carte.tmx introuvable : " + _rel);
            return undefined;
        }
        return tiled_charger(_nomme);
    }
    var _dir = tiled_dossier_maps();
    var _tmx = tiled_lister(_dir, "tmx");
    if (array_length(_tmx) > 0) return tiled_charger(_tmx[0]);
    var _tmj = tiled_lister(_dir, "tmj");
    if (array_length(_tmj) > 0) return tiled_charger(_tmj[0]);
    return undefined;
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
    if (!_morceaux && (_best.sprite == -1 || !sprite_exists(_best.sprite))) return undefined;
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
    if (variable_struct_exists(_carte, "dessins") && is_array(_carte.dessins)) {
        draw_set_alpha(1);
        draw_set_color(c_white);
        gpu_set_blendenable(true);
        var _liste = _carte.dessins;
        for (var di = 0; di < array_length(_liste); di++) {
            var _d = _liste[di];
            if (_d.x + _d.w < _vx) continue;
            if (_d.x > _vx + _vw) continue;
            if (_d.y < _vy) continue;
            if (_d.y - _d.h > _vy + _vh) continue;
            if (_d.sprite == -1 || !sprite_exists(_d.sprite)) continue;
            draw_sprite_ext(_d.sprite, _d.img, _d.x, _d.y, 1, 1, 0, c_white, 1);
        }
        return;
    }
    var _tw = _carte.tuile_l;
    var _th = _carte.tuile_h;
    if (_tw < 1) _tw = 16;
    if (_th < 1) _th = 16;
    var _x0 = 0;
    var _y0 = 0;
    var _x1 = _carte.colonnes - 1;
    var _y1 = _carte.lignes - 1;
    if (_carte.colonnes * _carte.lignes > 8000) {
        var _maxl = _tw;
        var _maxh = _th;
        for (var ms = 0; ms < array_length(_carte.tilesets); ms++) {
            if (_carte.tilesets[ms].tuile_l > _maxl) _maxl = _carte.tilesets[ms].tuile_l;
            if (_carte.tilesets[ms].tuile_h > _maxh) _maxh = _carte.tilesets[ms].tuile_h;
        }
        _x0 = max(0, floor((_vx - _maxl) / _tw) - 1);
        _y0 = max(0, floor((_vy - _maxh) / _th) - 1);
        _x1 = min(_carte.colonnes - 1, floor((_vx + _vw) / _tw));
        _y1 = min(_carte.lignes - 1, floor((_vy + _vh + _maxh) / _th));
    }
    draw_set_alpha(1);
    draw_set_color(c_white);
    gpu_set_blendenable(true);
    for (var c = 0; c < array_length(_carte.calques); c++) {
        var _gids = _carte.calques[c].gids;
        for (var ty = _y0; ty <= _y1; ty++) {
            var _ligne = ty * _carte.colonnes;
            for (var tx = _x0; tx <= _x1; tx++) {
                var _i = _ligne + tx;
                if (_i < 0 || _i >= array_length(_gids)) continue;
                var _gid = _gids[_i];
                if (_gid == 0) continue;
                var _tuile = tiled_jeu(_carte, _gid);
                if (_tuile == undefined) continue;
                var _g = _gid;
                if (_g < 0) _g += 4294967296;
                var _fh = (_g & 2147483648) != 0;
                var _fv = (_g & 1073741824) != 0;
                var _sp = _tuile.sprite;
                var _img = 0;
                if (is_array(_tuile.morceaux)) {
                    if (_tuile.indice < 0 || _tuile.indice >= array_length(_tuile.morceaux)) continue;
                    _sp = _tuile.morceaux[_tuile.indice];
                } else if (_tuile.bande) {
                    _img = _tuile.indice;
                } else {
                    var _py = (ty + 1) * _th - _tuile.sh;
                    var _px = tx * _tw;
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
                var _dx = tx * _tw;
                var _dy = (ty + 1) * _th;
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
