shader_type canvas_item;

uniform float speed = 1.0;
uniform float blade_density = 30.0;
uniform float blade_width = 0.08;
uniform vec4 grass_color : source_color;

void fragment() {
    vec2 uv = UV;

    // Déformation pour effet top-down
    uv.y = 1.0 - uv.y;  // Inverser Y pour que le mouvement soit en haut

    // Animation du vent plus naturelle
    float time = TIME * speed;
    float wind = sin(time + uv.x * 4.0) * 0.2;

    // Le mouvement est plus fort en haut des brins
    float top_movement = (1.0 - uv.y);  // Plus de mouvement aux pointes
    wind *= top_movement * top_movement;  // Application quadratique pour effet plus naturel

    // Appliquer le mouvement
    uv.x += wind;

    // Création des brins avec perspective
    float blade = fract(uv.x * blade_density);

    // Variation de largeur pour effet de perspective
    float perspective_width = blade_width * (1.0 + uv.y * 0.5);
    blade = smoothstep(0.5 - perspective_width, 0.5 + perspective_width, blade);

    // Dégradé pour l'effet de profondeur
    float depth = mix(0.7, 1.0, uv.y);

    // Couleur finale avec variation pour profondeur
    vec4 final_color = grass_color;
    final_color.rgb *= depth;  // Assombrir légèrement la base
    final_color.a *= blade * smoothstep(0.0, 0.2, uv.y);  // Fondu à la base

    COLOR = final_color;
}