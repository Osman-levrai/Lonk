draw_set_alpha(1);
draw_set_color(make_color_rgb(28, 42, 34));
draw_rectangle(av_l, av_t, av_r, av_b, false);
draw_set_color(make_color_rgb(78, 110, 86));
draw_rectangle(av_l, av_t, av_r, av_b, true);
if (variable_global_exists("aventure_debug_col") && global.aventure_debug_col) {
    draw_set_color(c_red);
    draw_rectangle(av_l, av_t, av_r, av_b, true);
}
draw_set_color(c_white);
