// enemy_shine.gdshader
// Moving specular sweep + constant brightness boost for visibility on dark backgrounds.
// Apply this as the Material on AnimatedEnemyShip_1 (AnimatedSprite2D).
//
// Parameters you'll likely want to tweak in the Inspector:
//   shine_speed   – how fast the sweep travels (1.0 = once per second)
//   shine_width   – width of the bright band (0.0–1.0)
//   shine_power   – brightness of the sweep highlight
//   base_boost    – additive constant brightness so the ship never looks unlit
//   shine_color   – tint of the travelling beam (white or pale cyan works well)
shader_type canvas_item;

uniform float shine_speed  : hint_range(0.1, 5.0)  = 0.8;
uniform float shine_width  : hint_range(0.01, 0.5) = 0.18;
uniform float shine_power  : hint_range(0.0, 3.0)  = 1.6;
uniform float base_boost   : hint_range(0.0, 1.0)  = 0.25;
uniform vec4  shine_color  : source_color           = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
    vec4 tex = texture(TEXTURE, UV);

    // Discard fully transparent pixels
    if (tex.a < 0.01) {
        COLOR = vec4(0.0);
        return;
    }

    // --- Moving shine band ---
    // Project UV onto a diagonal axis (top-left → bottom-right sweep)
    float axis = (UV.x + UV.y) * 0.5;

    // Oscillate 0 → 1 → 0 smoothly so the sweep goes back and forth
    float t = fract(TIME * shine_speed);          // 0..1 repeating
    float center = t;                             // sweep position

    // Smooth bell-curve centred on 'center' with half-width 'shine_width'
    float band = smoothstep(0.0, shine_width, shine_width - abs(axis - center));

    // --- Constant base brightness ---
    vec3 boosted = tex.rgb + base_boost * tex.rgb;   // proportional lift

    // --- Additive shine on top ---
    vec3 final_rgb = boosted + shine_color.rgb * band * shine_power * tex.a;

    COLOR = vec4(final_rgb, tex.a);
}
