shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform float lod = 3.2; uniform vec4 tint : source_color = vec4(.02,.025,.035,.72);
void fragment(){ vec3 c = vec3(0.0); for(int x=-1;x<=1;x++) for(int y=-1;y<=1;y++) c += textureLod(scr, SCREEN_UV + vec2(float(x),float(y))*SCREEN_PIXEL_SIZE*5.0, lod).rgb; COLOR = vec4(mix(c/9.0, tint.rgb, tint.a), 1.0); }
