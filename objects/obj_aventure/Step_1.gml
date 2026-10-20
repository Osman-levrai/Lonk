// Début de step : une image = un cache (soleil, joueur, vue). voir docs/18-aventure.md
if (!variable_global_exists("aventure_image_n")) global.aventure_image_n = 0;
global.aventure_image_n += 1;
aventure_popup_horloge();
