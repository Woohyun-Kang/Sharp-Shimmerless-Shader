/*
 * sharp-shimmerless
 * Author: zadpos
 * License: Public domain
 * 
 * A retro gaming shader for sharpest pixels with no aliasing/shimmering.
 * Instead of pixels as point samples, this shader considers pixels as
 * ideal rectangles forming a grid, and interpolates pixel by calculating
 * the surface area an input pixel would occupy on an output pixel.
 */

#if defined(VERTEX)

#if __VERSION__ >= 130
#define COMPAT_VARYING out
#define COMPAT_ATTRIBUTE in
#define COMPAT_TEXTURE texture
#else
#define COMPAT_VARYING varying 
#define COMPAT_ATTRIBUTE attribute 
#define COMPAT_TEXTURE texture2D
#endif

#ifdef GL_ES
#define COMPAT_PRECISION mediump
#else
#define COMPAT_PRECISION
#endif

COMPAT_ATTRIBUTE vec4 VertexCoord;
COMPAT_ATTRIBUTE vec4 COLOR;
COMPAT_ATTRIBUTE vec4 TexCoord;
COMPAT_VARYING vec2 pixel;
COMPAT_VARYING vec2 scale;
COMPAT_VARYING vec2 invscale;

uniform mat4 MVPMatrix;
uniform COMPAT_PRECISION int FrameDirection;
uniform COMPAT_PRECISION int FrameCount;
uniform COMPAT_PRECISION vec2 OutputSize;
uniform COMPAT_PRECISION vec2 TextureSize;
uniform COMPAT_PRECISION vec2 InputSize;

void main()
{
    gl_Position = MVPMatrix * VertexCoord;
    pixel = TexCoord.xy * OutputSize * TextureSize / InputSize;
    scale = OutputSize / InputSize;
    invscale = InputSize / OutputSize;
}

#elif defined(FRAGMENT)

#if __VERSION__ >= 130
#define COMPAT_VARYING in
#define COMPAT_TEXTURE texture
out vec4 FragColor;
#else
#define COMPAT_VARYING varying
#define FragColor gl_FragColor
#define COMPAT_TEXTURE texture2D
#endif

#ifdef GL_ES
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
#define COMPAT_PRECISION mediump
#else
#define COMPAT_PRECISION
#endif

uniform COMPAT_PRECISION int FrameDirection;
uniform COMPAT_PRECISION int FrameCount;
uniform COMPAT_PRECISION vec2 OutputSize;
uniform COMPAT_PRECISION vec2 TextureSize;
uniform COMPAT_PRECISION vec2 InputSize;
uniform sampler2D Texture;
COMPAT_VARYING vec2 pixel; // texel to pixel scale
COMPAT_VARYING vec2 scale; // pixel to texel scale
COMPAT_VARYING vec2 invscale;

#define M_PI 3.1415926535897932384626433832795
#define GRID_SIZE 4.0
#define GRID_INTENSITY 0.25

vec2 gridDistort(vec2 p_in) {
    vec2 gridOffset = (GRID_SIZE / (2.0 * M_PI) * GRID_INTENSITY) * sin((2.0 * M_PI) * ((p_in + 0.5) / GRID_SIZE + 0.5));
    gridOffset.x = 0;
    return p_in + gridOffset;
}

void main()
{
    vec2 pixel_tl = invscale * gridDistort(floor(pixel)); // top-left of the pixel
    vec2 pixel_br = invscale * gridDistort(ceil(pixel));  // bottom-right of the pixel
    vec2 texel_tl = floor(pixel_tl); // texel the top-left of the pixel lies in
    vec2 texel_br = floor(pixel_br); // texel the bottom-right of the pixel lies in

    // the sampling point to get the correct box-filtered value
    vec2 mod_texel = texel_br + vec2(0.5, 0.5);
    mod_texel -= max(texel_br - pixel_tl, 0.0) / (pixel_br - pixel_tl);

    vec2 gridFactor = scale * (pixel_br - pixel_tl) / pow(1.0 + GRID_INTENSITY, 2.0);

    float factor = pow(gridFactor.x * gridFactor.y, 1.0 / 2.2);
    
    FragColor = vec4(factor * COMPAT_TEXTURE(Texture, mod_texel / TextureSize).rgb, 1.0);
}
#endif
