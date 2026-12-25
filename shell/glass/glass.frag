#version 140
// KeraOS glass. The blurred background, bent at the edge of the panel the way thick glass does, with a lit rim.
uniform sampler2D texUnit;
uniform mat4 colorMatrix;
uniform float offset;
uniform vec2 halfpixel;
uniform vec2 pixel;    // one device pixel in texture coordinates
uniform vec4 box;      // centre and half size of the panel, in device pixels
uniform float radius;
uniform vec4 lens;     // width of the curved edge, how far it bends light, colour fringe, strength of the rim
uniform float opacity;
in vec2 uv;
in vec2 vertex;
out vec4 fragColor;

vec4 soft(vec2 c)
{
    vec4 sum = texture(texUnit, c + vec2(-halfpixel.x * 2.0, 0.0) * offset);
    sum += texture(texUnit, c + vec2(-halfpixel.x, halfpixel.y) * offset) * 2.0;
    sum += texture(texUnit, c + vec2(0.0, halfpixel.y * 2.0) * offset);
    sum += texture(texUnit, c + vec2(halfpixel.x, halfpixel.y) * offset) * 2.0;
    sum += texture(texUnit, c + vec2(halfpixel.x * 2.0, 0.0) * offset);
    sum += texture(texUnit, c + vec2(halfpixel.x, -halfpixel.y) * offset) * 2.0;
    sum += texture(texUnit, c + vec2(0.0, -halfpixel.y * 2.0) * offset);
    sum += texture(texUnit, c + vec2(-halfpixel.x, -halfpixel.y) * offset) * 2.0;
    return sum / 12.0;
}
void main(void)
{
    vec2 p = vertex - box.xy;
    vec2 q = abs(p) - box.zw + vec2(radius);
    float d = min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - radius; // distance to the outline, negative inside
    float cover = clamp(0.5 - d, 0.0, 1.0);
    vec2 n = max(q.x, q.y) > 0.0 ? normalize(max(q, vec2(0.0001))) : (q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
    n *= vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);

    float t = lens.x > 0.0 ? clamp(1.0 + d / lens.x, 0.0, 1.0) : 0.0; // 0 in the flat middle, 1 at the outline
    float bend = (1.0 - sqrt(max(0.0, 1.0 - t * t))) * lens.y;
    vec2 shift = -n * bend * vec2(pixel.x, -pixel.y);
    vec4 c = soft(uv + shift);
    if (lens.z > 0.0 && t > 0.0) {
        c.r = soft(uv + shift * (1.0 + lens.z)).r;
        c.b = soft(uv + shift * (1.0 - lens.z)).b;
    }
    c = c * colorMatrix;
    // light from the upper left catches the rim, and a little comes out on the other side
    float side = dot(n, normalize(vec2(-0.45, -0.9)));
    float rim = exp(-max(0.0, -d) / 1.4) * (0.30 + 0.70 * pow(abs(side), 2.0)) + 0.22 * t * t * t * max(side, 0.0);
    c.rgb += vec3(1.0, 0.985, 0.96) * (rim * lens.w * (0.25 + 0.75 * clamp(dot(c.rgb, vec3(0.3, 0.6, 0.1)) + 0.35, 0.0, 1.0)));
    // a grain finer than one colour step hides banding
    c.rgb += (fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 160.0;
    fragColor = vec4(clamp(c.rgb, 0.0, 1.0), 1.0) * (cover * opacity);
}
