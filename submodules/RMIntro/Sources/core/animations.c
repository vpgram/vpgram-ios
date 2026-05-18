//
//  animations.c
//  IntroOpenGL
//
//  Simplified for vpGram-only intro
//

#include "animations.h"
#include "objects.h"
#include "linmath.h"
#include "math_helper.h"
#include "matrix.h"
#include "platform_gl.h"
#include "timing.h"


// Minimal state
static mat4x4 main_matrix;

// Background color controlled from Objective-C side
static float backgroundColor[3] = {1.0f, 1.0f, 1.0f};

// Time and paging
static double date = 0.0, date0 = 0.0;
static double time = 0.0;
static float time_local = 0.0f;
static double duration_const = 0.3;
static int current_page = 0, prev_page = 0;
static int direct = 1; // 1 -> forward, 0 -> backward
static float scroll_offset = 0.0f;

// vpGram textures and shapes
static int vpGram_key_texture, vpGram_cube_texture, vpGram_shield_texture, vpGram_cube_in_chair_texture;

static TexturedShape vp_key_shape;
static TexturedShape vp_cube_shape;
static TexturedShape vp_shield_shape;
static TexturedShape vp_cube_in_chair_shape;

// --- Helpers ---
static float t(float start_value, float end_value, float start_time, float duration, timing_type type)
{
    if (time > start_time + duration) {
        return end_value;
    }
    float x = MINf(duration + start_time, MAXf(0.f, (float)(time - start_time))) / duration;
    if (type == Linear) {
        return start_value + (end_value - start_value) * x;
    }
    return start_value + (end_value - start_value) * timing(x, type);
}

// --- Public API ---
void set_intro_background_color(float r, float g, float b) {
    backgroundColor[0] = r;
    backgroundColor[1] = g;
    backgroundColor[2] = b;
}

void set_page(int page)
{
    if (current_page == page) {
        return;
    }
    prev_page = current_page;
    current_page = page;
    direct = current_page > prev_page ? 1 : 0;
    date0 = date;
    time = 0.0;
}

void set_date(double a)
{
    date = a;
}

void set_scroll_offset(float a_offset)
{
    scroll_offset = a_offset;
}

// vpGram textures setters
void set_vpGram_key_textures(int a_vpGram_key)
{
    vpGram_key_texture = a_vpGram_key;
}

void set_vpGram_cube_textures(int a_vpGram_cube)
{
    vpGram_cube_texture = a_vpGram_cube;
}

void set_vpGram_shield_textures(int a_vpGram_shield)
{
    vpGram_shield_texture = a_vpGram_shield;
}

void set_vpGram_cube_in_chair_textures(int a_vpGram_cube_in_chair)
{
    vpGram_cube_in_chair_texture = a_vpGram_cube_in_chair;
}

// Surface setup
void on_surface_created() {
    setup_shaders();

    // Create four textured quads for pages
    vp_key_shape = create_textured_rectangle(CSizeMake(200, 200), vpGram_key_texture);
    vp_cube_shape = create_textured_rectangle(CSizeMake(200, 200), vpGram_cube_texture);
    vp_shield_shape = create_textured_rectangle(CSizeMake(200, 200), vpGram_shield_texture);
    vp_cube_in_chair_shape = create_textured_rectangle(CSizeMake(200, 200), vpGram_cube_in_chair_texture);
}

void on_surface_changed(int a_width_px, int a_height_px, float a_scale_factor, int a1, int a2, int a3, int a4, int a5)
{
    (void)a1; (void)a2; (void)a3; (void)a4; (void)a5;
    glViewport(0, 0, a_width_px, a_height_px);

    // Build plain matrix in logical points
    int w = (int)((float)a_width_px / a_scale_factor);
    int h = (int)((float)a_height_px / a_scale_factor);

    int i, j;
    for (i = 0; i < 4; ++i)
        for (j = 0; j < 4; ++j)
            main_matrix[i][j] = 0.f;

    main_matrix[0][0] = 1.f;
    main_matrix[1][1] = (float)w / (float)h;
    main_matrix[2][2] = 1.f;
    main_matrix[3][3] = (float)w / 2.f;
}

void on_draw_frame() {
    // advance local time
    time_local += 0.016f;
    time = date - date0;

    // GL state
    glEnable(GL_BLEND);
    glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
    glClearColor(backgroundColor[0], backgroundColor[1], backgroundColor[2], 1.0f);
    glClear(GL_COLOR_BUFFER_BIT);

    // Page 0: key
    {
        float alpha = 0.0f, scale_v = 1.0f, x = 0.0f;
        if (prev_page == current_page && current_page == 0) {
            alpha = 1.0f; scale_v = 1.0f; x = 0.0f;
        } else if (current_page == 0) {
            alpha = t(0, 1, 0, duration_const, Linear);
            scale_v = t(0.95f, 1.0f, 0, duration_const, EaseOut);
        } else if (prev_page == 0) {
            alpha = t(1, 0, 0, duration_const, Linear);
            scale_v = t(1.0f, 0.95f, 0, duration_const, EaseIn);
        }
        vp_key_shape.params.alpha = alpha;
        vp_key_shape.params.scale = xyzMake(scale_v, scale_v, 1);
        vp_key_shape.params.position = xyzMake(x, 0, 0);
        draw_textured_shape(&vp_key_shape, main_matrix, NORMAL);
    }

    // Page 1: cube
    {
        float alpha = 0.0f, scale_v = 1.0f, x = 0.0f;
        if (prev_page == current_page && current_page == 1) {
            alpha = 1.0f; scale_v = 1.0f; x = 0.0f;
        } else if (current_page == 1) {
            alpha = t(0, 1, 0, duration_const, Linear);
            scale_v = t(0.95f, 1.0f, 0, duration_const, EaseOut);
        } else if (prev_page == 1) {
            alpha = t(1, 0, 0, duration_const, Linear);
            scale_v = t(1.0f, 0.95f, 0, duration_const, EaseIn);
        }
        vp_cube_shape.params.alpha = alpha;
        vp_cube_shape.params.scale = xyzMake(scale_v, scale_v, 1);
        vp_cube_shape.params.position = xyzMake(x, 0, 0);
        draw_textured_shape(&vp_cube_shape, main_matrix, NORMAL);
    }

    // Page 2: shield
    {
        float alpha = 0.0f, scale_v = 1.0f, x = 0.0f;
        if (prev_page == current_page && current_page == 2) {
            alpha = 1.0f; scale_v = 1.0f; x = 0.0f;
        } else if (current_page == 2) {
            alpha = t(0, 1, 0, duration_const, Linear);
            scale_v = t(0.95f, 1.0f, 0, duration_const, EaseOut);
        } else if (prev_page == 2) {
            alpha = t(1, 0, 0, duration_const, Linear);
            scale_v = t(1.0f, 0.95f, 0, duration_const, EaseIn);
        }
        vp_shield_shape.params.alpha = alpha;
        vp_shield_shape.params.scale = xyzMake(scale_v, scale_v, 1);
        vp_shield_shape.params.position = xyzMake(x, 0, 0);
        draw_textured_shape(&vp_shield_shape, main_matrix, NORMAL);
    }

    // Page 3: cube in chair
    {
        float alpha = 0.0f, scale_v = 1.0f, x = 0.0f;
        if (prev_page == current_page && current_page == 3) {
            alpha = 1.0f; scale_v = 1.0f; x = 0.0f;
        } else if (current_page == 3) {
            alpha = t(0, 1, 0, duration_const, Linear);
            scale_v = t(0.95f, 1.0f, 0, duration_const, EaseOut);
        } else if (prev_page == 3) {
            alpha = t(1, 0, 0, duration_const, Linear);
            scale_v = t(1.0f, 0.95f, 0, duration_const, EaseIn);
        }
        vp_cube_in_chair_shape.params.alpha = alpha;
        vp_cube_in_chair_shape.params.scale = xyzMake(scale_v, scale_v, 1);
        vp_cube_in_chair_shape.params.position = xyzMake(x, 0, 0);
        draw_textured_shape(&vp_cube_in_chair_shape, main_matrix, NORMAL);
    }

    prev_page = current_page;
}

