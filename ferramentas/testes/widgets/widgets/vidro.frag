#version 440
// CarinaeOS — vidro líquido: o papel de parede por trás do widget, dobrado na orla como por uma lente
// de vidro (refração, com uma pontinha de dispersão das cores), mais claro, e com reflexos de luz na borda.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tamanho;   // em píxeis
    float raio;     // cantos
    float borda;    // largura da orla que dobra a luz
    float forca;    // quanto a orla desvia (píxeis)
    float brilho;   // força dos reflexos
};
layout(binding = 1) uniform sampler2D fonte;

float caixa(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + vec2(r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 meio = tamanho * 0.5;
    vec2 p = qt_TexCoord0 * tamanho - meio;
    float d = caixa(p, meio, raio);                 // < 0 dentro do vidro
    float a = clamp(0.5 - d, 0.0, 1.0);             // borda suave
    if (a <= 0.0) { fragColor = vec4(0.0); return; }
    vec2 n = vec2(caixa(p + vec2(1.0, 0.0), meio, raio) - caixa(p - vec2(1.0, 0.0), meio, raio),
                  caixa(p + vec2(0.0, 1.0), meio, raio) - caixa(p - vec2(0.0, 1.0), meio, raio));
    n = length(n) > 0.0001 ? normalize(n) : vec2(0.0);
    float t = clamp(1.0 + d / borda, 0.0, 1.0);     // 0 no meio, 1 na orla
    float lente = 1.0 - sqrt(max(0.0, 1.0 - t * t)); // perfil redondo, como a borda de um vidro grosso
    vec2 desvio = -n * lente * forca / tamanho;     // puxa para dentro: a orla aumenta o que está por trás
    vec3 c = vec3(texture(fonte, qt_TexCoord0 + desvio).r,
                  texture(fonte, qt_TexCoord0 + desvio * 1.07).g,
                  texture(fonte, qt_TexCoord0 + desvio * 1.14).b);
    c = mix(c, vec3(1.0), 0.04 + 0.10 * lente);     // um pouco mais claro, mais na orla
    // a luz vem de cima, à esquerda: a orla virada para ela brilha muito, a do lado oposto um pouco
    vec2 luz = normalize(vec2(-0.55, -1.0));
    float face = dot(n, luz);
    float spec = pow(max(face, 0.0), 2.5) * 0.9 + pow(max(-face, 0.0), 2.5) * 0.4;
    float linha = clamp(1.0 + d / 1.5, 0.0, 1.0);   // a linha fina da borda
    float aro = smoothstep(0.5, 1.0, t);            // a faixa junto da borda
    c += vec3(1.0) * (linha * (0.16 + spec * 0.8) + aro * spec * 0.18) * brilho;
    fragColor = vec4(c * a, a) * qt_Opacity;
}
