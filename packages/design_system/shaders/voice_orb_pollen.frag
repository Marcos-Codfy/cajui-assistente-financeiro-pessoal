#version 460 core

// Globo de pólen
//
// Uma esfera de pontos dourados girando em 3D; os pontos
// crescem com a voz e a onda passa por eles quando ela fala.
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
 float R=.55+.03*uLevel*(uListen+uSpeak);
 vec3 o=vec3(0.);float al=0.;
 float body=smoothstep(R+AA(),R-AA(),r);
 float z0=sqrt(max(0.,1.-dot(p,p)/(R*R)));
 o+=mix(cDeep,cMid,.15)*body*(.5+.3*z0);al+=body*.75;
 if(r<R){
  vec3 Q=vec3(p.x/R,-p.y/R,z0);
  float ry=t*(.15+.7*uThink)+(hasPtr()?uPointer.x*.8:0.),tx=.35+(hasPtr()?uPointer.y*.5:0.);
  Q=vec3(Q.x,Q.y*cos(tx)-Q.z*sin(tx),Q.y*sin(tx)+Q.z*cos(tx));
  Q=vec3(Q.x*cos(ry)+Q.z*sin(ry),Q.y,-Q.x*sin(ry)+Q.z*cos(ry));
  float lat=asin(clamp(Q.y,-1.,1.)),lon=atan(Q.z,Q.x);
  float N=26.,dl=PI/N,bi=floor((lat+PI*.5)/dl);float m=0.,mn=0.;
  for(int s=-1;s<=1;s++){float b=bi+float(s);float lc=-PI*.5+(b+.5)*dl;
   float nl=max(1.,floor(2.*N*cos(lc)+.5));float dlon=2.*PI/nl;float j=floor((lon+PI)/dlon);
   for(int u=-1;u<=1;u++){float oc=-PI+(j+float(u)+.5)*dlon;
    vec3 C=vec3(cos(lc)*cos(oc),sin(lc),cos(lc)*sin(oc));
    float nz=fbm(C*2.2+vec3(0.,t*.2,t*.07));nz=clamp((nz-.25)*1.9,0.,1.);
    float wave=uSpeak*uLevel*(.5+.5*sin(lc*8.-t*5.));
    float k=pow(nz,2.2);float sz=min(dl*.55,dl*(.05+.5*k+.45*uLevel*uListen*k+.3*wave));
    float d=length(Q-C);float v=smoothstep(sz,sz*.5,d);
    if(v>m){m=v;mn=nz;}}}
  vec3 dc=mix(mix(cMid,cGold,smoothstep(.1,.5,mn)),cLight,smoothstep(.6,.95,mn));
  float lit=.3+.7*z0;o+=dc*m*lit*1.2;al+=m*lit;}
 o+=cLight*pow(min(r/R,1.),6.)*body*.25;
 float glow=exp(-max(r-R,0.)*7.)*(1.-body)*(.2+.4*e);o+=cGold*glow;al+=glow;
 outp(o,al,r);}
