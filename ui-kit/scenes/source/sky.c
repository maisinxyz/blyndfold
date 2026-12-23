// clouds: volumetric march, writes premult-free RGBA float->8bit
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
static inline uint32_t H(int x,int y,int z){uint32_t h=x*374761393u+y*668265263u+z*2147483647u*3u+z*1274126177u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
static inline float R(int x,int y,int z){return (H(x,y,z)&0xffff)/65535.f;}
static float N(float x,float y,float z){int i=floorf(x),j=floorf(y),k=floorf(z);x-=i;y-=j;z-=k;x=x*x*x*(x*(x*6-15)+10);y=y*y*y*(y*(y*6-15)+10);z=z*z*z*(z*(z*6-15)+10);
#define L(a,b,t) ((a)+((b)-(a))*(t))
return L(L(L(R(i,j,k),R(i+1,j,k),x),L(R(i,j+1,k),R(i+1,j+1,k),x),y),L(L(R(i,j,k+1),R(i+1,j,k+1),x),L(R(i,j+1,k+1),R(i+1,j+1,k+1),x),y),z);}
static float F(float x,float y,float z,int o){float a=.5,s=0;for(int i=0;i<o;i++){s+=a*N(x,y,z);x=x*2.03f+17.1f;y=y*2.03f+9.2f;z=z*2.03f+4.7f;a*=.5f;}return s;}
float B0=1.5f,B1=3.3f,COV;float SEED;
static float D(float x,float y,float z,int o){if(y<B0||y>B1)return 0;float h=(y-B0)/(B1-B0);float base=N(x*.33f+SEED,3.1f,z*.33f)*.62f+N(x*.8f+SEED,7.7f,z*.8f)*.38f;float cov=(base-COV)/(1-COV);if(cov<=0)return 0;float top=cov*2.3f;if(top>1)top=1;float sh=1-h/top; if(sh<=0)return 0;float bot=h*9;if(bot>1)bot=1;float e=F(x*1.9f,y*1.9f,z*1.9f,o);float d=sh*bot*1.15f-(1-e)*.92f;return d>0?d*5.f:0;}
int main(int c,char**v){int W=atoi(v[1]),HH=atoi(v[2]);SEED=atof(v[3]);COV=atof(v[4]);float up=atof(v[5]);FILE*f=fopen(v[6],"wb");
float sx=-.55,sy=.62,sz=-.35,l=sqrtf(sx*sx+sy*sy+sz*sz);sx/=l;sy/=l;sz/=l;uint8_t*o=malloc(W*HH*4);
#pragma omp parallel for schedule(dynamic,8)
for(int j=0;j<HH;j++)for(int i=0;i<W;i++){float x=(i-W*.5f)/HH*1.5f,y=(HH*.5f-j)/HH*1.5f+up,z=1.25f;float n=sqrtf(x*x+y*y+z*z);x/=n;y/=n;z/=n;float T=1,Lr=0,Lg=0,Lb=0;
if(y>.02f){float t0=B0/y,t1=B1/y;if(t1>26)t1=26;if(t0<26){int S=110;float dt=(t1-t0)/S;if(dt>.09f)dt=.09f;if(dt<.01f)dt=.01f;float t=t0+dt*(H(i,j,7)&255)/255.f;for(;t<t1&&T>.01f;t+=dt){float px=x*t,py=y*t,pz=z*t;float d=D(px,py,pz,5)*(t<4.2f?(t<3.2f?0:(t-3.2f)):1);if(d>0){float s=0;for(int k=1;k<=6;k++){float q=k*.13f*(1+k*.12f);s+=D(px+sx*q,py+sy*q,pz+sz*q,3)*.13f*(1+k*.12f);}float lit=expf(-s*1.5f)*.75f+expf(-s*.33f)*.25f;float pw=1-expf(-d*1.2f)*.35f;float h=(py-B0)/(B1-B0);float a=1-expf(-d*dt*5.5f);float amb=.55f+.45f*h;
float r=lit*pw*1.0f*.92f+amb*.40f,g=lit*pw*.985f*.90f+amb*.45f,b=lit*pw*.95f*.87f+amb*.54f;float fog=expf(-t*.028f);Lr+=T*a*(r*fog+(1-fog)*.80f);Lg+=T*a*(g*fog+(1-fog)*.90f);Lb+=T*a*(b*fog+(1-fog)*1.0f);T*=1-a;}}}}
float A=1-T;uint8_t*p=o+4*(j*W+i);if(A>.002f){float q[3]={Lr/A,Lg/A,Lb/A};for(int k=0;k<3;k++){float u=q[k];u=u>1?1:u;p[k]=powf(u,.92f)*255;}}else p[0]=p[1]=p[2]=255;p[3]=A*255;}
fwrite(o,1,W*HH*4,f);fclose(f);}
