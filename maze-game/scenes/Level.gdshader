shader_type canvas_item;

uniform vec4 bg_tint : source_color = vec4(0.05, 0.8, 0.13, 1.0);
uniform vec4 line_color : source_color = vec4(0.18, 0.78, 0.96, 0.16);
uniform vec4 pulse_color : source_color = vec4(0.38, 0.88, 1.0, 0.25);
uniform float cell_size = 48.0;
uniform float line_thickness = 1.5;
uniform float scroll_speed = 14.0;

void fragment() {
	// Convert UV into pixel-consistent grid coordinates that drift diagonally
	vec2 frag_pos = FRAGCOORD.xy + vec2(TIME * scroll_speed, TIME * (scroll_speed * 0.6));
	vec2 grid = abs(fract(frag_pos / cell_size - 0.5) - 0.5) * cell_size;
	float dist_to_line = min(grid.x, grid.y);
	
	// Anti-aliased grid lines
	float line_mask = 1.0 - smoothstep(0.0, line_thickness, dist_to_line);
	
	// Subtle glowing nodes at grid intersections
	float corner_dist = length(grid);
	float node_mask = 1.0 - smoothstep(1.5, 4.0, corner_dist);
	
	// Sweeping diagonal scanner wave
	float scan = sin((FRAGCOORD.x + FRAGCOORD.y) * 0.008 - TIME * 1.6) * 0.5 + 0.5;
	scan = pow(scan, 6.0);
	
	vec4 color = bg_tint;
	color = mix(color, line_color, line_mask * line_color.a);
	color = mix(color, pulse_color, (node_mask * 0.5 + line_mask * scan) * pulse_color.a);
	
	COLOR = color;
}
	