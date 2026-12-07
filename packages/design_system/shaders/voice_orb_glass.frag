#version 460 core

// Esfera de vidro
//
// Luz líquida girando dentro de uma bola de vidro, com borda
// acesa e o reflexo de uma lâmpada.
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

void main(){vec2 p=P();float t=uTime,r=length(p),e=E();
 float R=.56+.015*sin(t*.8)+.05*uLevel*(uListen+uSpeak);
 float inside=smoothstep(R+AA(),R-AA(),r);
 vec2 q=p/R;float rr=min(length(q),1.);float z=sqrt(max(0.,1.-rr*rr));
 vec2 lens=q*(.5+.5*z);if(hasPtr())lens-=uPointer*.12*z;
 float sp=t*(.1+.45*uThink);mat2 ro=mat2(cos(sp),-sin(sp),sin(sp),cos(sp));
 vec2 w=ro*lens*1.1;
 float n1=fbm(vec3(w,t*.08));float n2=fbm(vec3(w*1.8+n1*2.,t*.11+4.));
 float vein=pow(1.-abs(n2-.5)*2.,4.)*(.18+.6*e);
 vec3 col=mix(mix(cDeep,cMid,.45),cMid,smoothstep(.25,.75,n1));
 col=mix(col,cGold,smoothstep(.45,.85,n2)*.8);
 col+=mix(cGold,cLight,.6)*vein;
 col*=.5+.65*smoothstep(-1.,1.,-q.y*.7-q.x*.3+.2);
 col+=cLight*(sin(rr*18.-t*5.)*.5+.5)*pow(1.-rr,1.5)*uSpeak*uLevel*.4;
 col+=cLight*exp(-rr*3.)*(.12+.35*e);
 col=mix(col,cLight,pow(1.-z,3.)*.55);
 vec2 hl=(q-vec2(-.36,-.44))*vec2(1.,1.7);col+=vec3(1.)*exp(-dot(hl,hl)*16.)*.8;
 vec2 h2=q-vec2(.4,.52);col+=cLight*exp(-dot(h2,h2)*40.)*.25;
 float glow=exp(-max(r-R,0.)*6.)*(1.-inside)*(.22+.45*e);
 outp(col*inside+cGold*glow,inside+glow,r);}
