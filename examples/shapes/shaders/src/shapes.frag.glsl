#version 460

layout(location = 0) in vec3 aNormals;
layout(location = 1) in vec3 aNormalsModel;
layout(location = 2) in vec3 aModelPos;

layout(std140, set = 3, binding = 0) uniform Light {
    vec3  sunDir;
    float ambient;
    vec3  sunColor;
    float _p;
};

layout(location = 0) out vec4 outColor;

void main() {
    vec3 albedo = vec3(0.8, 0.8, 0.8);
    float ndl = max(dot(normalize(aNormals), sunDir), 0.0);
    outColor = vec4(albedo * (sunColor * ndl + ambient), 1.0);
}
