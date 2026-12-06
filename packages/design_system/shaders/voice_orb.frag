#version 460 core

// O orbe da conversa com a Juju: o sol baixo do cerrado atravessando o
// capim dourado do Jalapão. Ruído em camadas faz a cor escorrer por dentro,
// a borda respira com a voz, os fios dourados giram quando ela pensa e
// ondas saem da borda quando ela fala.
//
// A ordem dos uniforms é o contrato com o `VoiceOrbPainter`.

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform float uTime;
uniform float uLevel;
uniform float uListen;
uniform float uThink;
uniform float uSpeak;
uniform vec2 uPointer;
uniform vec3 cDeep;
uniform vec3 cMid;
uniform vec3 cGold;
uniform vec3 cLight;

out vec4 fragColor;

float hash(vec3 p) {
  p = fract(p * 0.3183099 + 0.1);
  p *= 17.0;
  return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
  vec3 i = floor(x);
  vec3 f = fract(x);
  // Interpolação de quinto grau: o ruído não faz quina, e a borda não
  // dá trancos quando muda.
  f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  return mix(
    mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
        mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
    mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
        mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
    f.z);
}

float fbm(vec3 p) {
  float v = 0.0;
  float a = 0.5;
  for (int i = 0; i < 4; i++) {
    v += a * noise(p);
    p *= 2.03;
    a *= 0.5;
  }
  return v;
}

// Ruído de duas camadas só, para a borda: ondula sem tremer.
float soft(vec3 p) {
  return 0.65 * noise(p) + 0.35 * noise(p * 1.9 + 7.0);
}

void main() {
  float s = min(uSize.x, uSize.y);
  vec2 p = (FlutterFragCoord().xy - 0.5 * uSize) / (0.5 * s);
  float t = uTime;
  float r = length(p);
  float a = atan(p.y, p.x);

  // Quanta energia o orbe tem: a voz de quem fala, a voz dela, o pensar.
  float e = 0.12 + 0.75 * uLevel * uListen + 0.6 * uLevel * uSpeak + 0.15 * uThink;

  // A borda: ruído em volta do círculo, mais solto quanto mais energia.
  float wob = soft(vec3(cos(a) * 0.9, sin(a) * 0.9, t * (0.1 + 0.1 * uThink + 0.12 * uLevel))) - 0.5;
  float R = 0.5 + 0.016 * sin(t * 0.7) + wob * (0.06 + 0.1 * e) + 0.05 * uLevel * (uListen + uSpeak);
  vec2 d = p - uPointer;
  R += 0.05 * exp(-dot(d, d) * 3.0) * step(-1.5, uPointer.x);
  float aa = 2.5 / s;
  float inside = smoothstep(R + aa, R - aa, r);

  // A cor que escorre: ruído deformado por ruído, girando quando pensa.
  float sw = uThink * t * 0.3 + 0.25 * sin(t * 0.17);
  float ang = sw + r * 2.2;
  vec2 w = mat2(cos(ang), -sin(ang), sin(ang), cos(ang)) * p * 1.5;
  float n1 = fbm(vec3(w * 1.1, t * 0.05));
  float n2 = fbm(vec3(w * 1.7 + n1 * 1.4, t * 0.07 + 3.0));
  vec3 col = mix(cMid, cGold, smoothstep(0.3, 0.78, n2));
  col = mix(col, cLight, smoothstep(0.72, 1.0, n2 + 0.25 * (1.0 - r / R)) * 0.55);
  col = mix(cDeep, col, smoothstep(0.05, 0.55, n1 + 0.25));
  float core = exp(-length(p - vec2(-0.1, -0.12)) * 2.6);
  col += cLight * core * (0.22 + 0.45 * e);

  // Os fios de capim dourado: espirais finas perto da borda.
  float sp = a * 2.0 + log(r + 0.001) * 6.0 - t * (0.08 + 0.55 * uThink);
  float strand = pow(abs(sin(sp * 1.5)), 45.0) * smoothstep(R * 0.45, R * 0.92, r) * smoothstep(R, R * 0.93, r);
  col += mix(cGold, cLight, 0.5) * strand * (0.12 + 0.55 * uThink);

  // Volume de esfera: luz de cima à esquerda, borda acesa, reflexo.
  float z = sqrt(max(0.0, 1.0 - pow(min(r / R, 1.0), 2.0)));
  float lam = max(0.0, dot(normalize(vec3(p / R, z)), normalize(vec3(-0.45, -0.55, 0.7))));
  col = mix(cDeep * 0.8, col, 0.45 + 0.55 * lam);
  col += cLight * pow(r / R, 5.0) * inside * (0.35 + 0.4 * e);
  col += vec3(1.0, 0.97, 0.9) * exp(-length(p - vec2(-0.24, -0.3) * R / 0.56) * 11.0) * 0.55;

  // Fora: o halo quente e, falando, as ondas.
  float outside = max(r - R, 0.0);
  float glow = exp(-outside * (3.2 - 1.4 * e)) * (1.0 - inside) * (0.32 + 0.45 * e);
  float rip = 0.0;
  for (int k = 0; k < 2; k++) {
    float ph = fract(t * 0.32 + float(k) * 0.5);
    float rr = R + ph * 0.42;
    // Nasce e some em seno: a onda não aparece de estalo na borda.
    rip += sin(ph * 3.14159) * (1.0 - ph) * exp(-pow((r - rr) * 16.0, 2.0));
  }
  rip *= uSpeak * (0.25 + 0.5 * uLevel) * (1.0 - inside);

  // O halo e as ondas somem antes da beira do quadro: sem isso o brilho
  // era cortado num quadrado, e o orbe parecia um slide.
  float frame = 1.0 - smoothstep(0.7, 0.98, r);
  glow *= frame;
  rip *= frame;

  float alpha = clamp(inside + glow + rip * 0.7, 0.0, 1.0);
  vec3 color = col * inside + cGold * glow + cLight * rip * 0.8;
  fragColor = vec4(min(color, vec3(alpha)), alpha);
}
