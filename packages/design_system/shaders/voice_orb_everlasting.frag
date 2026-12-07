#version 460 core

// Sempre-viva
//
// Fios de capim dourado com a flor na ponta, como a sempre-viva
// do Jalapão; crescem com a voz e giram em espiral quando ela pensa.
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
 float a=atan(p.y,p.x)+t*(.04+.3*uThink)+uThink*r*1.6;
 float M=72.,st=2.*PI/M,id0=floor(a/st);vec3 o=vec3(0.);float al=0.;
 for(int s=-1;s<=1;s++){float id=id0+float(s);float ca=(id+.5)*st;float im=mod(id,M);
  float rn=h1(im*7.13+1.);
  float len=.3+.16*noise(vec3(im*.35,t*.25,1.))+.06*rn;
  len+=.2*uLevel*uListen*(.5+.5*noise(vec3(im*.5,t*1.2,3.)));
  len+=.15*uSpeak*uLevel*(.5+.5*sin(im*.45-t*5.));
  len*=1.-.12*uThink;
  float da=mod(a-ca+PI,2.*PI)-PI;float dp=abs(sin(da))*r,al2=cos(da)*r;
  float th=.0032*(1.-.5*al2/len);
  float stem=exp(-dp*dp/(th*th))*smoothstep(.07,.13,al2)*smoothstep(len+.004,len-.012,al2);
  float tl=length(vec2(al2-len,dp));float hs=.011+.007*rn+.008*e;
  float head=smoothstep(hs,hs*.35,tl);float hg=exp(-tl*55.)*.45;
  o+=mix(cMid,cGold,clamp(al2/len,0.,1.))*stem*1.2+mix(cGold,cLight,.75)*(head+hg);
  al+=stem*.85+head+hg;}
 float core=smoothstep(.13,.1,r);float tex=fbm(vec3(p*16.,t*.2));
 o+=mix(cMid,cGold,tex)*(.6+.7*exp(-r*12.))*core;al+=core;
 float g=exp(-r*4.)*(.14+.3*e);o+=cGold*g*.6;al+=g*.6;
 outp(o,al,r);}
