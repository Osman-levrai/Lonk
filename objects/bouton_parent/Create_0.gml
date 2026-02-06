// ===============================
// Create Event — bouton_parent
// ===============================

// États visuels
item_state = "NORMAL";
sprite_initial = sprite_index;
sprite_hover = noone; // Assigne un sprite différent si tu veux
sprite_selected = noone;
action_locked = false;

// Animation
image_speed = 0;

// Offsets GUI (Position par rapport au menu)
x_offset = 0;
y_offset = 0;

// Action
action_script = undefined;
target_menu = noone;
action_arguments = [];

// --- CONFIGURATION TEXTE & TAILLE ---
texte = "";                 // Par défaut vide
font = fnt_base;            // Change par ta font par défaut
text_color = c_white;

// Padding (Espace intérieur autour du texte)
padding_x = 20;             
padding_y = 10;             

// Dimensions Forceés (-1 = Automatique)
largeur_fixe = -1;          
hauteur_fixe = -1;          

// Configuration du texte
largeur_max_texte = 300;    
sep_texte = 20;             

// Visibilité (gérée par le menu)
visible = false;