//
//  animations.h
//  IntroOpenGL
//
//  Created by Ilya Rimchikov on 29/03/14.
//  Copyright (c) 2014 IntroOpenGL. All rights reserved.
//



void on_surface_created();
void on_surface_changed(int a_width_px, int a_height_px, float a_scale_factor, int a1, int a2, int a3, int a4, int a5);
void on_draw_frame();

void set_date(double a);

void set_page(int page);

void set_vpGram_key_textures(int a_vpGram_key);
void set_vpGram_cube_textures(int a_vpGram_cube);
void set_vpGram_shield_textures(int a_vpGram_shield);
void set_vpGram_cube_in_chair_textures(int a_vpGram_cube_in_chair);

void set_y_offset(float a);

void set_scroll_offset(float a_offset);

void set_intro_background_color(float r, float g, float b);
