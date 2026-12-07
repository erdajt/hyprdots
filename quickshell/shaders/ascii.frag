#version 440
// draws an 8x16 cell picture: each cell of the data texture holds a glyph code and two palette roles
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float frame;
    vec2 grid;
    vec4 c0; vec4 c1; vec4 c2; vec4 c3; vec4 c4; vec4 c5; vec4 c6; vec4 c7;
    vec4 c8; vec4 c9; vec4 c10; vec4 c11; vec4 c12; vec4 c13; vec4 c14; vec4 c15;
};
layout(binding = 1) uniform sampler2D cells;
layout(binding = 2) uniform sampler2D glyphs;

void main() {
    vec4 palette[16] = vec4[16](c0, c1, c2, c3, c4, c5, c6, c7, c8, c9, c10, c11, c12, c13, c14, c15);
    vec2 position = qt_TexCoord0 * grid;
    ivec2 cell = ivec2(position);
    ivec2 pixel = ivec2(fract(position) * vec2(8.0, 16.0));
    ivec3 data = ivec3(texelFetch(cells, ivec2(cell.x, cell.y + int(frame) * int(grid.y)), 0).rgb * 255.0 + 0.5);
    float ink = texelFetch(glyphs, ivec2((data.r - 32) * 8 + pixel.x, pixel.y), 0).r;
    fragColor = mix(palette[data.b], palette[data.g], ink) * qt_Opacity;
}
