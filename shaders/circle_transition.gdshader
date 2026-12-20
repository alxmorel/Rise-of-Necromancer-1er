shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float smoothness : hint_range(0.0, 1.0) = 0.1;
uniform vec2 center = vec2(0.5, 0.5);

void fragment() {
    // Ajuster les coordonnées UV pour maintenir un ratio d'aspect correct
    vec2 ratio = vec2(1.0);
    if (SCREEN_PIXEL_SIZE.x > SCREEN_PIXEL_SIZE.y) {
        ratio.x = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
    } else {
        ratio.y = SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y;
    }
    
    vec2 scaled_uv = (UV - center) / ratio + center;
    float dist = distance(scaled_uv, center);
    
    // Créer un cercle noir qui se rétrécit vers le centre
    float circle = smoothstep(progress - smoothness, progress, dist);
    COLOR = vec4(vec3(0.0), circle);
}