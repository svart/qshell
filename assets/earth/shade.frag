#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform Parameters {
    mat4 qt_Matrix;
    float qt_Opacity;
    float sunLatitude;
    float sunLongitude;
    vec4 shadeColor;
    float cloudOpacity;
};

layout(binding = 1) uniform sampler2D clouds;

const float pi = 3.141592653589793;

void main() {
    float longitude = (2.0 * qt_TexCoord0.x - 1.0) * pi;
    float latitude = (0.5 - qt_TexCoord0.y) * pi;
    float elevation = sin(latitude) * sin(sunLatitude)
                    + cos(latitude) * cos(sunLatitude) * cos(longitude - sunLongitude);
    float darkness = 1.0 - smoothstep(-0.13, 0.02, elevation);
    float shadow = 0.83 * darkness;
    vec4 cloud = vec4(0.0);
    if (cloudOpacity > 0.0) {
        // Fade out before the start of the provider's mirrored polar bands.
        float coverage = 1.0 - smoothstep(pi / 3.0, 3.0 * pi / 8.0, abs(latitude));
        cloud = texture(clouds, qt_TexCoord0) * (cloudOpacity * coverage);
    }
    fragColor = (shadeColor * shadow + cloud * (1.0 - shadow)) * qt_Opacity;
}
