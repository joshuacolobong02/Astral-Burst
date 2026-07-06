// enemy_rim_glow.gdshader
// Adds a pulsing cyan/white rim outline without altering the base diffuse texture.
shader_type canvas_item;

uniform float outline_width : hint_range(0.0, 10.0) = 2.5;
uniform vec4  outline_color : source_color = vec4(0.0, 1.0, 1.0, 1.0); // Bright cyan
uniform float pulse_speed   : hint_range(0.0, 5.0)  = 1.8;
uniform float pulse_min     : hint_range(0.0, 1.0)  = 0.4;
uniform float pulse_max     : hint_range(0.0, 1.0)  = 1.0;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    
    // Sample 8 neighbouring pixels to detect silhouette edge
    vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
    float neighbours =
        texture(TEXTURE, UV + vec2( px.x,  0.0 )).a +
        texture(TEXTURE, UV + vec2(-px.x,  0.0 )).a +
        texture(TEXTURE, UV + vec2( 0.0,   px.y)).a +
        texture(TEXTURE, UV + vec2( 0.0,  -px.y)).a +
        texture(TEXTURE, UV + vec2( px.x,  px.y)).a +
        texture(TEXTURE, UV + vec2(-px.x,  px.y)).a +
        texture(TEXTURE, UV + vec2( px.x, -px.y)).a +
        texture(TEXTURE, UV + vec2(-px.x, -px.y)).a;
    
    // On the silhouette edge (transparent pixel adjacent to opaque ones)
    bool on_edge = (base.a < 0.1) && (neighbours > 0.0);
    
    // Pulsing alpha
    float pulse = mix(pulse_min, pulse_max,
                      (sin(TIME * pulse_speed) * 0.5 + 0.5));
    
    vec4 glow = vec4(outline_color.rgb, on_edge ? pulse : 0.0);
    
    // Composite: preserve original on opaque pixels, show glow on edge
    COLOR = (base.a > 0.1) ? base : glow;
}
