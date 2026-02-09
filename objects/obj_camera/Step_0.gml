/// === 1. CENTRE JOUEURS (PRIORITÉ ABSOLUE) ===
var center_x = (mere.x + fils.x) * 0.5;
var center_y = (mere.y + fils.y) * 0.5;

/// === 2. OFFSET ENNEMIS (INFLUENCE DOUCE) ===
var target_off_x = 0;
var target_off_y = 0;

var count = instance_number(obj_ennemie_TestD1);
for (var i = 0; i < count; i++)
{
    var e = instance_find(obj_ennemie_TestD1, i);
    var d = point_distance(center_x, center_y, e.x, e.y);

    if (d < enemy_range)
    {
        var w = 1 - (d / enemy_range); // poids 0 → 1
        target_off_x += (e.x - center_x) * w;
        target_off_y += (e.y - center_y) * w;
    }
}

// limiter l’influence
target_off_x *= enemy_strength;
target_off_y *= enemy_strength;

// lisser l’offset
offset_x = lerp(offset_x, target_off_x, offset_speed);
offset_y = lerp(offset_y, target_off_y, offset_speed);

/// === 3. CIBLE FINALE ===
var target_x = center_x + offset_x;
var target_y = center_y + offset_y;

/// === 4. MOUVEMENT FLUIDE ===
x = lerp(x, target_x, follow_speed);
y = lerp(y, target_y, follow_speed);

/// === 5. LIMITES ROOM ===
var cam_x = clamp(x - cam_w * 0.5, 0, room_width  - cam_w);
var cam_y = clamp(y - cam_h * 0.5, 0, room_height - cam_h);

/// === 6. APPLICATION DU SHAKE (L'étape manquante) ===
// On ajoute un décalage aléatoire basé sur la force actuelle
cam_x += random_range(-shake_force, shake_force);
cam_y += random_range(-shake_force, shake_force);

// On réduit la force pour que le tremblement s'arrête progressivement
shake_force = lerp(shake_force, 0, shake_fade);

// Si la force est minuscule, on la remet à zéro pour économiser des calculs
if (shake_force <= 0.1) shake_force = 0;

/// === 7. MISE À JOUR FINALE ===
camera_set_view_pos(cam, cam_x, cam_y);