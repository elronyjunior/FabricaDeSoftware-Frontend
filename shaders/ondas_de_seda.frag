#version 460 core

// Ondas de seda: fitas de luz desfocadas que ondulam devagar (efeito no
// estilo do "Silk Waves" do React Bits, escrito do zero). Coordenadas
// deformadas por senos em camadas formam as fitas; as cores vêm do app.

#include <flutter/runtime_effect.glsl>

uniform vec2 uTamanho;
uniform float uTempo;
uniform vec3 uFundo;   // fundo
uniform vec3 uBorda;   // azul dos vãos entre as fitas
uniform vec3 uCorpo;   // cor principal das fitas
uniform vec3 uBrilho;  // reflexo claro

out vec4 fragColor;

void main() {
  vec2 p = FlutterFragCoord().xy / uTamanho;
  float aspecto = uTamanho.x / uTamanho.y;
  // Centro na esquerda (as fitas descem pela esquerda, como na referência).
  vec2 q = vec2((p.x - 0.32) * aspecto, p.y - 0.5) * 1.6;
  float t = uTempo * 0.22;

  // Gira um pouco para as fitas ficarem inclinadas.
  float a = -0.55;
  q = mat2(cos(a), -sin(a), sin(a), cos(a)) * q;

  // Deformação em camadas: dá o caimento de tecido.
  vec2 w = q;
  for (int i = 1; i < 6; i++) {
    float f = float(i);
    w.x += 0.55 / f * sin(f * w.y * 1.15 + t * 1.1 + 0.7 * f);
    w.y += 0.35 / f * cos(f * w.x * 0.9 - t * 0.8 + 1.3 * f);
  }

  // Fitas largas lado a lado; o pow deixa as bordas macias e o meio cheio.
  float onda = sin(w.x * 1.9 + t * 0.5) * 0.5 + 0.5;
  float fita = pow(onda, 1.8);
  // Reflexo fino por cima, defasado.
  float fina = pow(sin(w.x * 3.8 - w.y * 0.5 + t * 0.9) * 0.5 + 0.5, 10.0);

  // Some para a direita e nas pontas de cima/baixo (deixa respiro).
  float mascara = smoothstep(1.6, 0.1, length(vec2(q.x * 0.7, q.y * 0.55)));

  // Azul só nos vãos (onde não há fita): dá profundidade sem misturar com o
  // laranja, que viraria marrom.
  vec3 cor = mix(uFundo, uBorda, (1.0 - fita) * 0.45 * mascara);
  // Fita: laranja escuro na borda, laranja no meio, reflexo claro.
  vec3 laranjaEscuro = uCorpo * 0.42;
  cor = mix(cor, laranjaEscuro, smoothstep(0.15, 0.6, fita) * mascara);
  cor = mix(cor, uCorpo, smoothstep(0.55, 1.0, fita) * mascara);
  cor = mix(cor, uBrilho, fina * 0.35 * smoothstep(0.4, 1.0, fita) * mascara);

  fragColor = vec4(cor, 1.0);
}
