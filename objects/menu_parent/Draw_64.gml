// ===============================
// Draw GUI Event — obj_menu_parent
// ===============================

if (!actif && !tjrs_visible) exit;

// 1. DESSINER LE FOND DU MENU
// draw_self() dessine le sprite assigné à l'objet menu (le panneau/background)
draw_self(); 

// 2. DESSINER LES BOUTONS PAR-DESSUS
// On définit la base par rapport à l'objet menu
var base_x = x; 
var base_y = y;

for (var i = 0; i < array_length(boutons); i++) {
    var b = boutons[i];
    

    // On dessine le sprite du bouton
    // On ajoute les offsets pour les placer correctement sur le fond
    draw_sprite(
        b.sprite_index,
        b.image_index,
        base_x + b.x_offset,
        base_y + b.y_offset
    );
    
    // OPTIONNEL : Si tes boutons ont du texte
    // draw_text(base_x + b.x_offset, base_y + b.y_offset, b.texte);
}