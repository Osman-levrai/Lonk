// Ciel du livre ouvert. L'objet est derrière la carte : le sol se redessine par-dessus.
if (aventure_popup_ouverture() < 0.02) exit;
draw_clear(aventure_3d_ciel().fond);
aventure_horizon_ciel();
