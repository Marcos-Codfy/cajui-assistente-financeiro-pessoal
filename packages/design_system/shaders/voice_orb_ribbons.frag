#version 460 core

// Fitas de luz (o padrão do app)
//
// Seis fios finos contornando um círculo, que
// ondulam e se cruzam com a voz.
//
// Um dos cinco desenhos do orbe da conversa por voz (07/12/2026), todos com
// a paleta "Pôr do sol no Jalapão". A ordem dos uniforms é o contrato com o
// `VoiceOrbPainter` e é a mesma nos cinco.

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

#define PI 3.14159265

float h1(float x) { return fract(sin(x) * 43758.5453); }

float hash(vec3 p) {
  p = fract(p * 0.3183099 + 0.1);
  p *= 17.0;
  return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// Ruído com interpolação de quinto grau: não faz quina, e nada dá tranco.
float noise(vec3 x) {
  vec3 i = floor(x);
  vec3 f = fract(x);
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

// O ponto no orbe: o centro é 0 e a borda do quadrado é 1.
vec2 P() {
  float s = min(uSize.x, uSize.y);
  return (FlutterFragCoord().xy - 0.5 * uSize) / (0.5 * s);
}

// Quanta energia o orbe tem: a voz de quem fala, a voz dela, o pensar.
float E() {
  return 0.12 + 0.75 * uLevel * uListen + 0.6 * uLevel * uSpeak + 0.15 * uThink;
}

float AA() { return 2.5 / (0.5 * min(uSize.x, uSize.y)); }

bool hasPtr() { return uPointer.x > -5.0; }

// Tudo some antes da beira do quadro (sem isso o brilho era cortado num
// quadrado), e a cor sai pré-multiplicada, como o Flutter espera.
void outp(vec3 o, float al, float r) {
  float f = 1.0 - smoothstep(0.78, 0.99, r);
  o *= f;
  al *= f;
  float A = clamp(al, 0.0, 1.0);
  fragColor = vec4(clamp(o / max(A, 0.001), 0.0, 1.0) * A, A);
}

void main(){vec2 p=P();float t=uTime,r=length(p),a=atan(p.y,p.x),e=E();
 float R=.46+.04*uLevel*(uListen+uSpeak);
 float disk=smoothstep(R,R-.3,r);vec3 o=mix(cDeep,cMid,.3)*disk*.55;float al=disk*.55;
 o+=cGold*exp(-r*3.5)*(.1+.25*e);al+=exp(-r*3.5)*(.1+.25*e);
 for(int k=0;k<6;k++){float fk=float(k);
  float f1=2.+fk,f2=3.+mod(fk*2.,5.);float sp=(.3+.1*fk)*(1.+2.5*uThink);
  float amp=(.012+.12*e)*(.6+.4*sin(t*.7+fk));
  float off=amp*(.6*sin(a*f1+t*sp+fk*1.7)+.4*sin(a*f2-t*sp*.7+fk));
  off+=uSpeak*uLevel*.05*sin(a*3.-t*6.+fk);
  float d=abs(r-(R+off));float th=.0045+.003*e;
  float line=exp(-d*d/(th*th));float halo=exp(-d*30.)*.22;
  vec3 cc=(k==1||k==4)?mix(cMid,cGold,.5):mix(cGold,cLight,fk/5.);
  o+=cc*(line+halo);al+=line+halo;}
 outp(o,al,r);}
