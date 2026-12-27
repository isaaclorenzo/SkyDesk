// Render de anime: G-buffer cel → entintado → efectos → resplandor → montaje final.
import { T, V, hash } from './core.js';
import { NB } from './rig.js';
const NOISE = `
float h1(float n){return fract(sin(n*127.1+11.7)*43758.5453);}
float h2(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*7.13);}
vec2 h22(vec2 p){vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));a+=dot(a,a.yzx+33.33);return fract((a.xx+a.yz)*a.zy);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y);}
float h3(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float vn3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
`;
const VS = `precision highp float;precision highp int;
in vec3 position;in vec3 normal;in vec3 aCol;in vec4 aMat;in vec4 aExt;
uniform mat4 modelMatrix,viewMatrix,projectionMatrix;uniform vec3 cameraPosition;uniform float uT;
out vec3 vW,vN,vC,vL;out vec4 vM,vX;out float vD;flat out vec4 vI;
${NOISE}
#ifdef SKIN
in vec4 aSI,aSW;in vec3 aSN;uniform vec4 uB[${NB * 3}],uP[${NB * 3}];uniform float uSmear,uSmF;uniform vec3 uVel;
vec3 sk(int o,vec4 p,bool prev){return prev?vec3(dot(uP[o],p),dot(uP[o+1],p),dot(uP[o+2],p)):vec3(dot(uB[o],p),dot(uB[o+1],p),dot(uB[o+2],p));}
vec3 skin(vec4 p,bool q){vec3 r=vec3(0);for(int i=0;i<4;i++)if(aSW[i]>0.)r+=aSW[i]*sk(int(aSI[i]+.5)*3,p,q);return r;}
#endif
#ifdef INST
in mat4 instanceMatrix;in vec4 iC;in vec4 iD;
#endif
const vec3 DR[14]=vec3[14](vec3(0,.93,.37),vec3(.68,.71,-.19),vec3(-.6,.76,.25),vec3(.05,.72,-.69),vec3(.72,.4,.57),vec3(-.27,.33,.9),vec3(-.94,.3,-.17),vec3(.9,.02,-.43),vec3(-.45,.12,-.88),vec3(.33,-.13,.93),vec3(-.8,-.2,.56),vec3(.45,-.35,-.82),vec3(.86,-.42,.28),vec3(-.1,-.9,.1));
void main(){vec3 p=position,n=normal;vI=vec4(0);vC=aCol;vM=aMat;vX=aExt;vL=position;
#ifdef SKIN
 vec4 q=vec4(p,1);vec3 w=skin(q,false);vec3 nn=normalize(skin(vec4(n,0),false));
 float k=floor(aExt.x+.5);
 if(k==3.||k==4.){float s=aExt.y+(k==3.?aExt.w:0.);vec3 a=-uVel*.02+vec3(sin(uT*9.+p.y*14.+p.x*9.),.4*sin(uT*11.+p.x*20.),cos(uT*8.+p.z*12.))*.012;float L=length(a);a*=min(1.,.09/max(L,1e-4));w+=a*s*s*(k==3.?1.:1.);}
 if(uSmear>0.){vec3 o=skin(q,true),d=o-w;float L=length(d);if(L>.02){float g=smoothstep(-.1,.7,dot(normalize(skin(vec4(aSN,0),false)),d/L));float s=.2+.8*vn(vec2(aMat.x*2.3+p.y*uSmF,p.x*uSmF+p.z*uSmF));d*=min(1.,.75/L);w+=d*min(uSmear*g*s,1.3);}}
 p=w;n=nn;
#endif
#ifdef INST
 vI=iD;vC=iC.rgb;vM.x=iC.a;
 if(iD.x>.5){float m=-1.;for(int i=0;i<14;i++)m=max(m,dot(n,normalize(DR[i]+.35*vec3(sin(iD.y+float(i)),cos(iD.y*1.7+float(i)),sin(iD.y*2.3-float(i))))));p*=.5+.56*smoothstep(.6,1.,m);}
 p=(instanceMatrix*vec4(p,1)).xyz;n=normalize(mat3(instanceMatrix)*n);
#endif
 vec4 W=modelMatrix*vec4(p,1);vW=W.xyz;vN=mat3(modelMatrix)*n;vec4 c=projectionMatrix*viewMatrix*W;vD=c.w;gl_Position=c;}`;
const SKYF = `uniform sampler2D uSky;uniform vec3 uS0,uS1,uS2,uSun,uSunC;uniform float uHole,uCloud;uniform float uDrift,uSunR;
vec3 skyGrad(vec3 d){float y=max(d.y,-.02);vec3 c=mix(uS2,uS1,smoothstep(-.02,.24,y));c=mix(c,uS0,smoothstep(.16,.85,y));float s=max(dot(d,uSun),0.);c+=uSunC*(.45*pow(s,6.)+.5*pow(s,40.));return c;}
vec3 sky(vec3 d,out float glow){vec3 c=skyGrad(d);float s=dot(d,uSun);glow=0.;
 float sun=smoothstep(.9988,.9991,s);
 vec2 uv=vec2(atan(d.x,d.z)/6.28318+.5+uDrift,acos(clamp(d.y,-1.,1.))/3.14159);vec4 t=textureLod(uSky,uv,0.);
 float hole=uHole>0.?smoothstep(uHole*1.25,uHole*.8,acos(clamp(dot(d,normalize(vec3(0,1,.75))),-1.,1.))+(.5-t.g)*.25):0.;
 float ci=smoothstep(.55,.8,t.b)*.38*(1.-hole);c=mix(c,mix(uS2,vec3(1.,.93,.85),.6),ci*uCloud);
 float den=t.r*uCloud-hole*.6;float a=smoothstep(.495,.51,den);
 float l=t.g+.22*max(s,0.)+.1*d.y;vec3 lo=mix(uS1*.62+vec3(.02,.0,.09),uS2*.8,.25),mi=mix(uS1,uS2,.55),hi=mix(uS2,vec3(1.,.95,.86),.55);
 vec3 k=mix(lo,mi,smoothstep(.40,.43,l));k=mix(k,mix(mi,hi,.6),smoothstep(.55,.57,l));k=mix(k,hi,smoothstep(.68,.7,l));k=mix(k,k*.93,smoothstep(.45,.6,t.b));
 k+=uSunC*.35*smoothstep(.56,.505,den)*pow(max(s,0.),3.);c=mix(c,k,a);sun*=1.-a*.85;if(uSunR>0.){float bs=smoothstep(uSunR-.0004,uSunR+.0004,s);c=mix(c,mix(vec3(1.,.55,.3),vec3(1.,.86,.55),smoothstep(-.1,.18,d.y-uSun.y+.08)),bs*(1.-a*smoothstep(uSun.y,uSun.y-.12,d.y)));c+=vec3(.5,.18,.06)*pow(max(s,0.),30.)*(1.-bs);sun=0.;}glow=sun+pow(max(s,0.),60.)*.35*(1.-a);return mix(c,vec3(1.,.97,.86),sun);}`;
const FS = `precision highp float;precision highp int;
in vec3 vW,vN,vC,vL;in vec4 vM,vX;in float vD;flat in vec4 vI;
layout(location=0) out vec4 o0;layout(location=1) out vec4 o1;layout(location=2) out vec4 o2;
uniform vec3 uL,uShade,uLit,uRim,uRimC,cameraPosition;uniform mat4 viewMatrix,uSM;uniform highp sampler2D uShadow;uniform sampler2D uFace,uSign;uniform vec4 uPow;uniform float uT,uThr;uniform vec4 uCr[6];uniform float uFlashL,uSilh;
${NOISE}${SKYF}
float aa(float x){float w=max(fwidth(x),1e-4);return smoothstep(-w,w,x);}
float shadow(vec3 p){vec4 s=uSM*vec4(p,1);vec3 c=s.xyz*.5+.5;if(any(lessThan(c,vec3(.002)))||any(greaterThan(c,vec3(.998))))return 1.;float r=0.;vec2 t=vec2(1./2048.);for(int i=0;i<4;i++){vec2 o=vec2(float(i&1),float(i>>1))*1.6-.8;r+=step(c.z-.0016,texture(uShadow,c.xy+o*t).r);}return smoothstep(.2,.6,r*.25);}
vec3 vor(vec2 p){vec2 i=floor(p),f=fract(p);float a=9.,b=9.;vec2 id=vec2(0);for(int y=-1;y<2;y++)for(int x=-1;x<2;x++){vec2 g=vec2(x,y),o=h22(i+g);float d=length(g+o-f);if(d<a){b=a;a=d;id=i+g;}else if(d<b)b=d;}return vec3(b-a,id);}
void main(){vec3 N=normalize(vN),V=normalize(cameraPosition-vW);float K=floor(vX.x+.5),line=vM.w,id=vM.x,glow=vM.z;vec3 b=vC;
#ifdef INST
 K=-1.;
 if(vI.x>.5){vec3 d=normalize(vL);float m=-1.;vec3 bd=d;for(int i=0;i<14;i++){vec3 DRi;float f=float(i);
  if(i==0)DRi=vec3(0,.93,.37);else if(i==1)DRi=vec3(.68,.71,-.19);else if(i==2)DRi=vec3(-.6,.76,.25);else if(i==3)DRi=vec3(.05,.72,-.69);else if(i==4)DRi=vec3(.72,.4,.57);else if(i==5)DRi=vec3(-.27,.33,.9);else if(i==6)DRi=vec3(-.94,.3,-.17);else if(i==7)DRi=vec3(.9,.02,-.43);else if(i==8)DRi=vec3(-.45,.12,-.88);else if(i==9)DRi=vec3(.33,-.13,.93);else if(i==10)DRi=vec3(-.8,-.2,.56);else if(i==11)DRi=vec3(.45,-.35,-.82);else if(i==12)DRi=vec3(.86,-.42,.28);else DRi=vec3(-.1,-.9,.1);
  DRi=normalize(DRi+.35*vec3(sin(vI.y+f),cos(vI.y*1.7+f),sin(vI.y*2.3-f)));float q=dot(d,DRi);if(q>m){m=q;bd=DRi;}}
  float er=vI.z;if(er>0.&&vn3(d*2.6+vI.y*3.)*.8+.2*vn3(d*7.+vI.y)<er*1.05)discard;
  N=normalize(d*.8+(d-bd*m)*1.7);id+=.0;}
#endif
 if(!gl_FrontFacing&&K<0.&&vI.x>.5)N=-N;
 vec3 Ns=N;float occ=1.,skyAmt=0.;
 if(K==2.){ // fachada
  float st=floor(vX.w),sd=floor(fract(vX.w)*100.+.5);vec2 u=vX.yz;float gx=st<.5?2.6:st<1.5?3.4:1.9,gy=3.;vec2 c=vec2(floor(u.x/gx),floor((u.y-3.4)/gy));vec2 f=vec2(fract(u.x/gx)*gx,u.y-3.4-c.y*gy);
  b*=.94+.12*floor(vn(u*vec2(.35,.9)+sd)*4.)/4.;b*=1.-.1*smoothstep(.45,.75,vn(vec2(u.x*2.2,u.y*.16+sd)));float hh=h2(c+sd*7.);
  bool win=false;float fr=0.;if(u.y>3.4){if(st<.5){win=f.x>.35&&f.x<gx-.35&&f.y>.75&&f.y<2.45;fr=step(abs(f.x-gx*.5),.04);if(f.y<.7&&f.x>.12&&f.x<gx-.12){b*=mix(.86,1.05,step(.5,fract(f.x*4.)));b*=f.y>.6?1.1:1.;}}else if(st<1.5){win=f.y>.8&&f.y<2.3;fr=step(fract(f.x/1.13),.05);}else{win=f.x>.4&&f.x<gx-.4&&f.y>.9&&f.y<2.2;fr=step(abs(f.y-1.75),.03);}}
  else{float s=floor(u.x/4.2),q=h1(s+sd*3.);float fx=u.x-s*4.2;if(fx>.3&&fx<3.9&&u.y<2.8){if(q<.45){b=mix(vec3(.62,.6,.7),vec3(.7,.5,.5),step(.25,q))*(.86+.14*step(.35,fract(u.y*7.)));id+=.3;}else{b=mix(vec3(1.,.76,.47),vec3(.93,.58,.4),step(u.y,1.1));float sh=fract(u.y*2.1);b*=mix(1.,.62+.3*h2(floor(vec2(fx*5.,u.y*2.1))+s),step(sh,.62)*step(.8,u.y)*step(u.y,2.3));b*=sh>.94?.7:1.;b*=.7+.3*step(.07,fract(fx*.84));glow=.3;id+=.5;occ=-1.;}}}
  if(win){id+=.13+.6*fract(hh*7.);vec3 R=reflect(-V,N);R.y=abs(R.y);skyAmt=.75;vec3 sk=skyGrad(normalize(R+vec3(0,.06,0)));b=mix(vec3(.2,.2,.36),sk,.55)*(.8+.2*step(.5,fract((f.x+f.y*.6)*.35+hh)));if(hh<.2){b=mix(vec3(.98,.68,.42),vec3(1.,.82,.58),step(1.6,f.y));glow=.32;}else if(hh>.8)b=mix(b,vec3(.86,.8,.82),.75*step(f.x,gx*.5));if(fr>.5)b=vec3(.32,.28,.4);occ=-1.;}
  if(u.y>3.1&&u.y<3.4)b*=.8;
  for(int i=0;i<6;i++){vec4 c=uCr[i];if(c.w>=0.||c.z<=0.)continue;float r=distance(vW,vec3(c.x,-c.w-10.,c.y));if(r<c.z){vec3 v=vor(vX.yz*(2.4)+3.);float w=(1.-r/c.z);if(v.x<.085*w){b=vec3(.16,.12,.22);occ=-1.;}else{float t=h2(v.yz);b*=mix(1.,.62+.4*t,w);id+=floor(t*8.)*.5*step(.25,w);}}}
 }
 else if(K==10.||K==9.){ // suelo
  vec2 p=vW.xz;float ax=abs(p.x),az=abs(p.y);
  if(K==10.){b=vec3(.42,.385,.5)*(.92+.14*floor(vn(p*.45)*4.)/4.);b*=.95+.08*step(.5,vn(p*9.));b*=1.-.12*smoothstep(.6,.62,vn(p*vec2(.22,.9)+9.));
   float mk=0.;bool cr=false;if(ax<5.6&&az>7.2&&az<10.4)mk=step(fract((p.x+.25)/1.1),.52);else if(az<5.6&&ax>7.2&&ax<10.4)mk=step(fract((p.y+.25)/1.1),.52);else if(ax<5.7&&az>11.2&&az<11.7&&p.x*p.y<0.)mk=1.;else if(az<5.7&&ax>11.2&&ax<11.7&&p.x*p.y>0.)mk=1.;else if(ax<.08&&az>12.)mk=1.;else if(az<.08&&ax>12.)mk=1.;else if((abs(ax-5.55)<.07&&az>11.)||(abs(az-5.55)<.07&&ax>11.))mk=1.;
   mk*=step(.3,vn(p*5.)*.7+vn(p*17.)*.3);b=mix(b,vec3(.95,.9,.9),mk);
   float pd=smoothstep(.76,.765,vn(p*.42+4.)*.72+vn(p*1.7)*.28);if(pd>0.){vec3 R=reflect(-V,vec3(0,1,0));R.x+=.02*sin(p.y*3.);float g;b=mix(b,sky(normalize(R),g)*.92,pd*.85);skyAmt=pd;id+=pd*.2;}}
  else{float t=.5;vec2 q=floor(p/vec2(.6));b*=.93+.1*h2(q);if(any(lessThan(fract(p/.6),vec2(.04))))b*=.86;if(ax<6.25||az<6.25)b*=1.12;}
  for(int i=0;i<6;i++){vec4 c=uCr[i];if(c.z<=0.||c.w<0.)continue;vec2 q=p-c.xy;float r=length(q)+.5*(vn(q*1.4+c.w)-.5);if(r<c.z){float w=1.-r/c.z;float a=atan(q.y,q.x);vec3 v=vor(vec2(a*(3.2+c.w),pow(r,.7)*2.1)+c.w*7.);if(v.x<(c.z>7.?.085:.16)*w+.015&&w>.04){b=vec3(.14,.11,.2);occ=-1.;}else{float t=h2(v.yz+c.w);Ns=normalize(N+(vec3(h2(v.yz+3.),.2,h2(v.yz+8.))-.5)*1.5*w);b=mix(b,b*(.72+.35*t),smoothstep(0.,.2,w));id+=floor(t*20.)*.7*step(.08,w);line=max(line,.6*step(.08,w));}b*=mix(1.,.7,smoothstep(.72,1.,w));skyAmt=0.;}}
 }
 else if(K==7.){b=texture(uSign,vec2(vX.y,1.-vX.z)).rgb;}
 else if(K==8.){b=mix(b,vec3(.96,.92,.88),step(.5,fract(vX.y*1.4)));}
 else if(K==5.){b=mix(b,b*.62,step(.72,fract((vX.y+vX.z)*17.)));}
 else if(K==6.){float p=vX.y<1.5?uPow.x:vX.y<2.5?uPow.y:uPow.z;b=mix(vec3(.23,.08,.13),mix(b,vec3(1.,.9,.7),smoothstep(.8,1.6,p)*.75),min(p,1.));glow=min(p*.75,1.);occ=-1.;}
 vec4 fc=vec4(0);if(K==1.){fc=texture(uFace,vec2(vX.y/.18+.5,(vX.z-1.53)/.18));fc*=step(.5,vX.w)*step(abs(vX.y),.09);}
 float d=dot(Ns,uL),sh=shadow(vW+N*.03);float lit;bool recv=line>.7||K==10.||K==9.||K<0.;
 if(recv)lit=aa(d-uThr)*sh;else lit=aa(d-.02);
 if(K==9.||K==10.)lit=max(lit,skyAmt);
 if(K==1.)lit=aa(d-uThr+.12)*mix(1.,sh,.0+1.*step(vX.z,1.56));
 vec3 S=b*uShade,Lc=b*uLit;vec3 c;
 if(K<0.&&vI.x>.5){float e=dot(N,uL)*.7+.3*N.y;c=mix(b*uShade*.92,b*mix(uShade,uLit,.55),aa(e+.12));c=mix(c,b*uLit,aa(e-.38));line*=1.;}
 else{c=mix(S,Lc,lit);if(line>.7)c=mix(c,S*vec3(.74,.72,.84),aa(-d-.42)*(1.-lit)*.8);}
 if(occ<0.)c=mix(b,c,.25);
 // brillo duro
 if(vM.y>0.){vec3 H=normalize(uL+V);float s=pow(max(dot(N,H),0.),K==4.?9.:26.);if(K==4.){float bn=dot(normalize(vN),normalize(vec3(V.x,V.y+.9,V.z)));s=smoothstep(.9,.93,bn+.04*sin(vL.x*190.));c=mix(c,vec3(.45,.55,.86)*uLit,s*.55*max(lit,.35));}else c+=vM.y*.42*aa(s-.55)*lit*uLit;}
 // contraluz
 if(line>.7&&K!=6.){float f=1.-max(dot(N,V),0.);float r=aa(f*(.55+.6*max(dot(N,uRim),0.))-.62)*step(0.,dot(N,uRim));c=mix(c,uRimC,r*.85);}
 if(K==1.)c=mix(c,fc.rgb*mix(uShade,uLit,max(lit,.45)),fc.a);
 if(line>.7&&K!=6.)c=mix(c,vec3(.075,.03,.09)+c*.06,uSilh);
 c+=uFlashL*vec3(1.,.75,.5)*b*max(0.,.6);
 vec3 nv=mat3(viewMatrix)*N;o0=vec4(c,glow);o1=vec4(nv*.5+.5,1.);o2=vec4(id,vD,line,0.);}`;
const QV = `precision highp float;in vec3 position;out vec2 uv;void main(){uv=position.xy*.5+.5;gl_Position=vec4(position.xy,0,1);}`;
const quadMat = (fs, u, o = {}) => new T.RawShaderMaterial({ glslVersion: T.GLSL3, vertexShader: QV, fragmentShader: 'precision highp float;precision highp int;in vec2 uv;out vec4 O;' + fs, uniforms: u, depthTest: false, depthWrite: false, ...o });
const v3 = (r, g, b) => ({ value: new T.Vector3(r, g, b) }), fl = v => ({ value: v });

export class Render {
  constructor(canvas) {
    const r = this.r = new T.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance', preserveDrawingBuffer: true }); T.ColorManagement.enabled = false; r.outputColorSpace = T.LinearSRGBColorSpace; r.autoClear = false; r.debug.checkShaderErrors = true;
    this.scene = new T.Scene(); this.fx = new T.Scene(); this.cam = new T.PerspectiveCamera(40, 16 / 9, .05, 1500); this.sun = new T.OrthographicCamera(-12, 12, 12, -12, 1, 80);
    this.u = { uT: fl(0), uL: v3(.4, .7, .5), uShade: v3(.5, .43, .74), uLit: v3(1.03, .98, .93), uRim: v3(0, .3, 1), uRimC: v3(1.1, .78, .52), uSM: fl(new T.Matrix4()), uShadow: fl(null), uFace: fl(null), uSign: fl(null), uPow: fl(new T.Vector4(1, 0, 0, 0)), uThr: fl(.08), uFlashL: fl(0), uSilh: fl(0),
      uCr: fl([...Array(6)].map(() => new T.Vector4(0, 0, 0, 0))), uSky: fl(null), uS0: v3(.16, .24, .5), uS1: v3(.62, .4, .6), uS2: v3(1, .66, .44), uSun: fl(V(0, .13, 1).normalize()), uSunC: v3(.9, .5, .22), uHole: fl(0), uCloud: fl(1), uDrift: fl(0), uSunR: fl(0) };
    this.quad = new T.Mesh(new T.BufferGeometry().setAttribute('position', new T.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3))); this.quad.frustumCulled = false; this.qs = new T.Scene(); this.qs.add(this.quad); this.qc = new T.Camera();
    this.sh = new T.WebGLRenderTarget(2048, 2048, { minFilter: T.NearestFilter, magFilter: T.NearestFilter, depthTexture: new T.DepthTexture(2048, 2048, T.UnsignedIntType) }); this.u.uShadow.value = this.sh.depthTexture;
    this.fxDepth = fl(null); this.fxRes = fl(new T.Vector2()); this.bakeSky();
    this.ov = document.createElement('canvas'); this.ov.width = 1920; this.ov.height = 1080; this.g = this.ov.getContext('2d'); this.ovT = new T.CanvasTexture(this.ov); this.ovT.minFilter = T.LinearFilter; this.ovT.generateMipmaps = false; this.ovT.premultiplyAlpha = true;
    const P = this.p = { uFocus: fl(new T.Vector2(.5, .5)), uBg: fl(0), uBgR: fl(0), uBgA: v3(.1, .1, .3), uBgB: v3(1, 1, 1), uSeed: fl(0), uZoom: fl(0), uImp: fl(0), uImpC: v3(1, 1, 1), uFade: fl(new T.Vector4(0, 0, 0, 0)), uSat: fl(1), uBars: fl(0), uCA: fl(0), uFog: fl(1), uLine: fl(1), uBgLine: fl(1) };
    this.ink = quadMat(`uniform sampler2D g0,g1,g2;uniform vec2 uRes;uniform mat4 uIV;uniform vec3 uCam;uniform float uBg,uBgR,uSeed,uFog,uLine,uBgLine;uniform vec3 uBgA,uBgB;uniform vec2 uFocus;${NOISE}${SKYF}
float st(float x,float s){float i=floor(x),f=fract(x);return mix(h1(i+s),h1(i+1.+s),smoothstep(.35,.65,f));}
vec3 streak(vec2 p){float v,w;if(uBgR<0.){vec2 q=p-uFocus;q.x*=1.778;float a=atan(q.y,q.x)*57.,r=length(q);v=st(a*.9,uSeed)*.6+st(a*2.6,uSeed+9.)*.4;w=smoothstep(.05,.75,r);v=v*(.35+w);}
 else{float c=cos(uBgR),s=sin(uBgR);vec2 q=(p-.5)*vec2(1.778,1);q=vec2(c*q.x+s*q.y,-s*q.x+c*q.y);v=st(q.y*26.+.25*q.x,uSeed)*.55+st(q.y*90.,uSeed+5.)*.45;v+=.16*sin(q.x*2.+uSeed);}
 vec3 c=mix(uBgA,mix(uBgA,uBgB,.38),smoothstep(.44,.47,v));c=mix(c,mix(uBgA,uBgB,.75),smoothstep(.6,.62,v));return mix(c,uBgB,smoothstep(.73,.75,v));}
void main(){vec4 c=texture(g0,uv),d=texture(g2,uv);vec3 n=texture(g1,uv).xyz*2.-1.;vec4 f=uIV*vec4(uv*2.-1.,1,1);vec3 dir=normalize(f.xyz/f.w-uCam);bool isSky=d.y<=0.;float g;vec3 col=c.rgb;float glow=c.a;
 float dc=isSky?1e5:d.y;if(isSky){col=sky(dir,g);glow=g;}
 else{float bg=1.-smoothstep(.6,.8,d.z);float fo=(1.-exp(-max(d.y-14.,0.)*mix(.0052,.0026,smoothstep(25.,110.,uCam.y))))*uFog*mix(.25,1.,bg);vec3 fc=skyGrad(normalize(vec3(dir.x,.035,dir.z)));fo=mix(fo,1.,bg*smoothstep(420.,680.,d.y));col=mix(col,fc*vec3(.96,.92,1.),fo*mix(.86,1.,smoothstep(420.,680.,d.y)));glow*=1.-fo*.5;}
 vec3 keep=col;float isBg=isSky?1.:1.-step(.62,d.z);if(uBg>0.&&isBg>0.){col=mix(col,streak(uv),uBg);glow*=1.-uBg;}
 float px=uRes.y/1080.;float e=0.;vec3 ec=vec3(0);float eb=0.;
 for(int r=0;r<2;r++){float R=(r==0?.75:1.7)*px;for(int i=0;i<8;i++){float a=float(i)*.785398+float(r)*.39;vec2 o=vec2(cos(a),sin(a))*R/uRes;vec4 s=texture(g2,uv+o);float sd=s.y<=0.?1e5:s.y;bool cn=dc<=sd;float w=cn?d.z:s.z,nd=min(dc,sd);if(w<=.01)continue;
  float ds=clamp(5.5/nd,.32,1.25);float W=(w>.62?w*1.75*ds*uLine:w*1.25*clamp(26./nd,.0,1.)*uBgLine)*px;float k=0.;
  if(abs(s.x-d.x)>.04){k=abs(dc-sd)/nd>.02?1.:.72;}else{vec3 m=texture(g1,uv+o).xyz*2.-1.;float q=dot(n,m);k=q<.55&&abs(dc-sd)/nd<.3?.5:0.;if(abs(dc-sd)/nd>.06)k=.9;}
  float q=k*smoothstep(R-.55*px,R+.45*px,W*(k<.8?.8:1.05));if(q>e){e=q;ec=cn?keep:texture(g0,uv+o).rgb;eb=w>.62?1.:0.;}}}
 vec3 ik=mix(ec*.5,ec*.13+vec3(.05,.02,.07),eb);e*=eb>.5?1.:1.-uBg;col=mix(col,ik,clamp(e,0.,1.)*(eb>.5?.97:.7));O=vec4(col,glow*(1.-e*.7));}`,
      { g0: fl(null), g1: fl(null), g2: fl(null), uRes: fl(new T.Vector2()), uIV: fl(new T.Matrix4()), uCam: fl(V()), ...Object.fromEntries(['uSky', 'uS0', 'uS1', 'uS2', 'uSun', 'uSunC', 'uHole', 'uCloud', 'uDrift', 'uSunR'].map(k => [k, this.u[k]])), ...P });
    this.bright = quadMat(`uniform sampler2D a;uniform vec2 px;void main(){vec4 s=vec4(0);for(int i=0;i<4;i++){vec2 o=(vec2(i&1,i>>1)*2.-1.)*px;vec4 c=texture(a,uv+o);s+=vec4(c.rgb*c.a+max(c.rgb-.96,0.)*.6,dot(c.rgb,vec3(.33)));}O=s*.25;}`, { a: fl(null), px: fl(new T.Vector2()) });
    this.blur = quadMat(`uniform sampler2D a;uniform vec2 d;void main(){vec4 s=texture(a,uv)*.2;for(int i=1;i<5;i++){float f=float(i),w=(5.-f)*.04;s+=(texture(a,uv+d*f*1.4)+texture(a,uv-d*f*1.4))*w;}O=s;}`, { a: fl(null), d: fl(new T.Vector2()) });
    this.fin = quadMat(`uniform sampler2D a,b0,b1,ov,g2;uniform vec2 uRes,uFocus;uniform float uZoom,uImp,uSat,uBars,uCA,uSeed,uT,uHasOv;uniform vec3 uImpC;uniform vec4 uFade;${NOISE}
vec3 S(vec2 p){return texture(a,p).rgb;}
void main(){vec2 p=uv,d=p-uFocus;vec3 c;
 if(uZoom>.001){c=vec3(0);float j=h2(uv*uRes)*.12;for(int i=0;i<10;i++)c+=S(p-d*uZoom*(float(i)+j)/10.);c*=.1;}
 else{c=S(p);if(uCA>0.){c.r=S(p+d*uCA).r;c.b=S(p-d*uCA).b;}else{vec2 q=1./uRes;vec3 l=vec3(.3,.6,.1);float m=dot(c,l),n=dot(S(p+vec2(0,q.y)),l),s=dot(S(p-vec2(0,q.y)),l),e=dot(S(p+vec2(q.x,0)),l),w=dot(S(p-vec2(q.x,0)),l);float r=max(max(n,s),max(e,w))-min(min(n,s),min(e,w));if(r>.06){vec2 t=normalize(vec2(-(n-s),e-w)+1e-5)*q;c=mix(c,.5*(S(p+t*.6)+S(p-t*.6)),.75);}}}
 vec4 h=texture(b0,p),k=texture(b1,p);c+=h.rgb*.75+k.rgb*.85;c=mix(c,1.-(1.-c)*(1.-k.rgb),.3);
 vec4 o=uHasOv>.5?texture(ov,p):vec4(0);c=c*(1.-o.a)+o.rgb;
 float L=dot(c,vec3(.3,.59,.11));
 if(uImp>.5){float ch=step(.62,texture(g2,p).z);float g=dot(S(p),vec3(.3,.59,.11));float t=uImp<1.5?step(mix(.5,.34,ch),g):uImp<2.5?1.-step(mix(.42,.34,ch),g):step(.36,g);t=max(t*(1.-o.a),step(.5,dot(o.rgb,vec3(.33))));c=uImp<2.5?vec3(t):mix(vec3(.07,.02,.06),uImpC,t);if(uImp>3.5)c=mix(uImpC,vec3(.05,.02,.08),t);}
 else{c=mix(vec3(L),c,uSat);c=(c-.5)*1.05+.505;c*=1.-.32*pow(length((uv-.5)*vec2(1.05,1.)),2.6)*1.6;c+=(h2(uv*uRes+fract(uT)*91.)-.5)*.018;}
 c=mix(c,uFade.rgb,uFade.a);if(abs(uv.y-.5)>.5-uBars)c=vec3(0);O=vec4(c,1);}`,
      { a: fl(null), b0: fl(null), b1: fl(null), ov: fl(this.ovT), g2: fl(null), uRes: fl(new T.Vector2()), uT: this.u.uT, uHasOv: fl(0), ...P });
  }
  mat(def) { const m = f => new T.RawShaderMaterial({ glslVersion: T.GLSL3, vertexShader: VS, fragmentShader: f, uniforms: { ...this.u, ...(def.SKIN ? { uB: fl([]), uP: fl([]), uSmear: fl(0), uSmF: fl(14), uVel: v3(0, 0, 0) } : {}) }, defines: def, side: T.DoubleSide }); const a = m(FS), b = m(`precision highp float;in vec4 vX;flat in vec4 vI;in vec3 vL;out vec4 O;${NOISE}void main(){\n#ifdef INST\nif(vI.x>.5&&vI.z>.35)discard;\n#endif\nO=vec4(1);}`); b.uniforms = a.uniforms; return [a, b]; }
  // malla en escena; cast: proyecta sombra
  add(geo, def = {}, cast = true) { const [a, b] = this.mat(def); const m = new T.Mesh(geo, a); m.frustumCulled = false; m.userData = { a, b, cast }; this.scene.add(m); return m; }
  bakeSky() {
    const rt = new T.WebGLRenderTarget(4096, 2048, { wrapS: T.RepeatWrapping, depthBuffer: false, minFilter: T.LinearFilter });
    const m = quadMat(`${NOISE}
float fb(vec3 p){float a=.5,s=0.;for(int i=0;i<6;i++){float v=vn3(p);s+=a*(1.-abs(v*2.-1.)*.9);p=p*2.07+vec3(3.1,1.7,5.3);a*=.5;}return s;}
float fs(vec3 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*vn3(p);p=p*2.1+7.;a*=.5;}return s;}
float den(vec3 d){float y=d.y;vec3 q=vec3(d.x,y*1.25,d.z);float big=vn3(vec3(d.x,0.,d.z)*2.3+4.);float top=.10+.62*pow(big,2.2)+.07*vn3(vec3(d.x,0,d.z)*7.);float tower=(top-y)*2.4;float b=fb(q*4.6);float D=.5+min(tower,.32)*.9+(b-.62)*.62;
 float hi=fs(vec3(d.x,y*2.6,d.z)*2.9+20.);float D2=.5+(hi-.60)*1.8+(b-.62)*.35-smoothstep(.95,.4,y)*.12;D2=mix(D2,0.,smoothstep(.34,.2,y));return clamp(max(D,D2),0.,1.);}
void main(){float th=uv.y*3.14159,ph=(uv.x-.5)*6.28318;vec3 d=vec3(sin(th)*sin(ph),cos(th),sin(th)*cos(ph));if(d.y<-.06){O=vec4(.9,.4,0,1);return;}float D=den(d);vec3 L=normalize(vec3(0.,.75,.7)-d*.0);vec3 t=normalize(L-d*dot(L,d));float a=den(normalize(d+t*.022)),b=den(normalize(d+t*.06));float l=.5+(D-a)*3.2+(D-b)*1.3;
 float ci=fs(vec3(d.x*1.2+d.y*3.,d.y*13.,d.z*1.2)*1.5+3.);O=vec4(D,clamp(l,0.,1.),ci,1);}`, {}); this.q(m, rt); this.u.uSky.value = rt.texture;
  }
  q(m, rt) { this.quad.material = m; this.r.setRenderTarget(rt); this.r.render(this.qs, this.qc); }
  size(w, h, ss = 1) {
    this.w = w; this.h = h; const W = Math.round(w * ss), H = Math.round(h * ss); this.r.setPixelRatio(1); this.r.setSize(w, h, false); for (const k of ['gb', 'col', 'A', 'A2', 'B', 'B2']) this[k]?.dispose();
    const g = this.gb = new T.WebGLRenderTarget(W, H, { count: 3, minFilter: T.NearestFilter, magFilter: T.NearestFilter, depthBuffer: true }); g.textures[2].type = T.HalfFloatType; g.textures[0].minFilter = g.textures[0].magFilter = T.LinearFilter;
    const l = { depthBuffer: false, minFilter: T.LinearFilter, magFilter: T.LinearFilter, type: T.HalfFloatType }; this.col = new T.WebGLRenderTarget(W, H, l); this.A = new T.WebGLRenderTarget(w >> 2, h >> 2, l); this.A2 = this.A.clone(); this.B = new T.WebGLRenderTarget(w >> 4, h >> 4, l); this.B2 = this.B.clone();
    this.ink.uniforms.uRes.value.set(W, H); this.fin.uniforms.uRes.value.set(W, H); this.cam.aspect = w / h;
  }
  render(center, useOv) {
    const { r, cam, sun, u } = this, L = u.uL.value; cam.updateProjectionMatrix(); cam.updateMatrixWorld();
    sun.position.copy(center).addScaledVector(L, 40); sun.up.set(0, 1, .01); sun.lookAt(center); sun.updateMatrixWorld(); u.uSM.value.multiplyMatrices(sun.projectionMatrix, sun.matrixWorldInverse);
    const vis = []; this.scene.traverse(m => { if (m.isMesh) { vis.push([m, m.visible]); m.material = m.userData.b; if (!m.userData.cast) m.visible = false; } });
    u.uShadow.value = null; r.setRenderTarget(this.sh); r.clear(); r.render(this.scene, sun); u.uShadow.value = this.sh.depthTexture;
    for (const [m, v] of vis) { m.visible = v; m.material = m.userData.a; }
    r.setClearColor(0, 0); r.setRenderTarget(this.gb); r.clear(); r.render(this.scene, cam);
    const [a, b, c] = this.gb.textures, k = this.ink.uniforms; k.g0.value = a; k.g1.value = b; k.g2.value = c; k.uIV.value.copy(cam.matrixWorld).multiply(cam.projectionMatrixInverse); k.uCam.value.copy(cam.position); this.q(this.ink, this.col);
    this.fxDepth.value = c; this.fxRes.value.set(this.gb.width, this.gb.height); r.setRenderTarget(this.col); r.render(this.fx, cam);
    const br = this.bright.uniforms, bl = this.blur.uniforms; br.a.value = this.col.texture; br.px.value.set(1 / this.w, 1 / this.h); this.q(this.bright, this.A);
    const pass = (s, d, x, y) => { bl.a.value = s.texture; bl.d.value.set(x / d.width, y / d.height); this.q(this.blur, d); };
    pass(this.A, this.A2, 1, 0); pass(this.A2, this.A, 0, 1); pass(this.A, this.B2, 1, 0); pass(this.B2, this.B, 0, 1); pass(this.B, this.B2, 1.6, 0); pass(this.B2, this.B, 0, 1.6);
    const f = this.fin.uniforms; f.a.value = this.col.texture; f.b0.value = this.A.texture; f.b1.value = this.B.texture; f.g2.value = c; f.uHasOv.value = useOv ? 1 : 0; if (useOv) this.ovT.needsUpdate = true; this.q(this.fin, null);
  }
}
export { NOISE, quadMat, fl, v3 };
