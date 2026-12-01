#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform Parameters {
    mat4 qt_Matrix;
    float qt_Opacity;
    float sunLatitude;
    float sunLongitude;
    vec4 shadeColor;
};

const float pi = 3.141592653589793;

void main() {
    float longitude = (2.0 * qt_TexCoord0.x - 1.0) * pi;
    float latitude = (0.5 - qt_TexCoord0.y) * pi;
    float elevation = sin(latitude) * sin(sunLatitude)
                    + cos(latitude) * cos(sunLatitude) * cos(longitude - sunLongitude);
    float darkness = 1.0 - smoothstep(-0.13, 0.02, elevation);
    fragColor = shadeColor * (0.83 * darkness * qt_Opacity);
}
