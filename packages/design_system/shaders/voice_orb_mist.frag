#version 460 core

// Névoa de luz
//
// Um círculo sem borda dura, com as cores escorrendo e girando
// por dentro.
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

vec3 pal(float x){x=fract(x)*4.;
 vec3 a=cMid,b=cGold,c=cLight,d=mix(cMid,cLight,.45);
 return x<1.?mix(a,b,x):x<2.?mix(b,c,x-1.):x<3.?mix(c,d,x-2.):mix(d,a,x-3.);}
void main(){vec2 p=P();float t=uTime,e=E();
 if(hasPtr())p-=uPointer*.08;
 float r=length(p),a=atan(p.y,p.x);
 float sc=1.+.16*uLevel*(uListen+uSpeak)+.03*sin(t*.9);
 float R=.48*sc;
 float wv=fbm(vec3(p*1.6,t*(.12+.35*uThink)));
 float edge=R+(.06+.1*e)*(wv-.5)+uSpeak*uLevel*.03*sin(a*4.-t*5.);
 float body=smoothstep(edge+.05,edge-.12,r);
 float hue=a/(2.*PI)+t*(.04+.25*uThink)+wv*.9+r*.5;
 vec3 col=pal(hue);
 col=mix(col,cLight,exp(-r*r/.035)*(.35+.4*e));
 col*=.75+.35*smoothstep(.2,.8,fbm(vec3(p*3.,t*.2+7.)));
 float bloom=exp(-max(r-edge,0.)*5.)*(1.-body)*(.35+.45*e);
 outp(col*body+pal(hue+.1)*bloom*.8,body+bloom,r);}
