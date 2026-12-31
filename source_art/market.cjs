// Regenerate the 24px shop and HUD sprites with: node source_art/market.cjs
const fs=require('fs'),{createCanvas}=require('@napi-rs/canvas')
const sheet=createCanvas(9*24,48),ctx=sheet.getContext('2d')
const K='241932',L='fffcde',W='ffffff',Y='ffd36a',D='9b4d32',O='e8843a',C='a4efff',T='6a91bf',U='316093',A='53f7cf',H='1c978c',R='ff4766',P='ff9e9b',B='99264c',V='a168fa',M='512f97'
for(let id=0;id<18;id++){
 const pix=Array(576).fill(null)
 function put(x,y,c){x=Math.round(x);y=Math.round(y);if(x>=0&&x<24&&y>=0&&y<24)pix[y*24+x]=c}
 function box(x,y,w,h,c){for(let j=0;j<h;j++)for(let i=0;i<w;i++)put(x+i,y+j,c)}
 function line(x,y,X,Z,c,w=1){let n=Math.max(Math.abs(X-x),Math.abs(Z-y),1);for(let i=0;i<=n;i++)box(x+(X-x)*i/n,y+(Z-y)*i/n,w,w,c)}
 function path(c,...p){for(let i=2;i<p.length;i+=2)line(p[i-2],p[i-1],p[i],p[i+1],c)}
 function oval(x,y,w,h,c){for(let j=-h;j<=h;j++){let k=Math.round(w*Math.sqrt(1-(j/h)**2));box(x-k,y+j,k*2+1,1,c)}}
 function poly(c,...p){for(let y=0;y<24;y++){
  let cuts=[]
  for(let i=0;i<p.length;i+=2){let j=(i+2)%p.length
   if(y>=Math.min(p[i+1],p[j+1])&&y<Math.max(p[i+1],p[j+1]))cuts.push(p[i]+(y-p[i+1])/(p[j+1]-p[i+1])*(p[j]-p[i]))
  }
  cuts.sort((a,b)=>a-b)
  for(let i=0;i<cuts.length;i+=2)for(let x=Math.ceil(cuts[i]);x<=cuts[i+1];x++)put(x,y,c)
 }
 path(c,...p,p[0],p[1])}
 function star(x,y,r,c=L){box(x-r,y,2*r+1,1,c);box(x,y-r,1,2*r+1,c);put(x,y,W)}
 function gem(x,y,r,col,hi,base){
  poly(base,x,y-r,x+r,y,x,y+r,x-r,y)
  poly(col,x,y-r,x+r-1,y,x,y+r-2,x-r,y)
  poly(hi,x,y-r,x,y,x-r,y);line(x,y,x-1,y+1,L)
 }
 function bell(x,y,b,a,hi){
  box(x-1,y-9,3,5,b);box(x-1,y-9,2,3,hi);oval(x,y+7,2,2,O)
  oval(x,y-1,6,6,b);box(x-6,y,13,5,b);box(x-8,y+4,17,3,b)
  oval(x-1,y-2,5,4,a);box(x-6,y,10,4,a);box(x-8,y+4,14,2,a)
  box(x-6,y+3,13,1,b);box(x-5,y-3,2,5,hi);line(x-4,y-4,x-1,y-6,hi);box(x-7,y+4,6,1,hi)
 }
 if([0,8,13].includes(id)){
  const [b,a,h]=id==0?[B,R,P]:id==13?[H,A,C]:[M,V,P]
  let x=11
  oval(x,14,8,7,U);oval(x-1,13,7,7,C);box(8,3,7,8,C);box(13,4,3,6,T)
  oval(x,14,7,6,b);oval(x-1,13,6,6,a);box(x-6,9,13,3,C)
  line(5,12,16,12,h,2);line(6,16,7,17,h,2);box(8,4,8,3,D);box(7,4,10,2,O);box(8,4,6,1,Y);box(9,1,6,3,D);box(9,1,4,2,Y)
  star(7,11,2);put(8,9,W);put(6,14,W);box(13,17,2,1,h)
  if(id==0){box(11,13,2,5,L);box(9,14,6,2,L);poly(H,13,5,17,3,21,4,19,7,16,7);line(16,5,20,4,A)}
  else {star(12,15,3);star(19,7,2,Y);if(id==13)path(Y,17,8,20,12,20,17,17,19)}
 }else if(id==1){
  poly(D,2,6,12,2,21,6,20,14,16,19,12,22,5,17)
  poly(Y,2,6,12,2,21,6,19,14,12,20,5,14)
  poly(U,4,7,12,4,19,7,18,13,12,18,6,14)
  poly(T,4,7,12,4,12,18,6,14);poly(C,4,7,10,5,6,11)
  gem(12,11,5,A,W,H);path(L,3,6,11,3,15,4)
 }else if(id==2){
  for(let n=0;n<2;n++){
   let x=2+n*12,y=14-n*12
   poly(O,x+1,y,x+7,y+1,x+8,y+7,x+4,y+8,x+5,y+5,x,y+5)
   line(x+1,y+1,x+6,y+3,Y,2)
  }
  oval(12,12,7,7,B);oval(11,11,6,6,R);poly(Y,5,12,11,6,15,6,6,15);poly(Y,9,17,17,9,17,13,13,17);star(9,8,2)
 }else if(id==3||id==15){
  if(id==3){bell(11,12,M,V,C);star(11,11,3,C);star(20,6,2);star(3,5,1)}
  else {bell(11,12,D,Y,L);gem(11,11,3,A,C,H);path(B,12,3,18,3,18,7,22,9);path(R,12,3,17,3,17,7,20,9)}
 }else if(id==4){
  oval(12,5,5,3,D);box(9,4,6,3,K)
  box(4,7,16,14,D);box(2,11,20,8,D);box(3,12,18,6,O);box(5,6,14,13,'b76337')
  box(5,5,14,8,O);box(5,5,14,2,Y);box(7,14,10,6,K);box(7,14,10,5,O);box(7,14,10,1,Y)
  for(let x of [7,15]){box(x,5,2,8,D);box(x,10,2,3,Y);put(x,10,L)}
  gem(12,9,2,A,L,H)
 }else if(id==5){
  box(5,4,14,16,U);box(7,4,10,16,K)
  poly(C,7,4,16,4,15,8,12,11,12,13,16,17,16,19,7,19,7,17,11,13,11,11,7,7)
  poly(H,8,7,15,7,12,11,11,11);poly(H,8,18,12,15,15,18);line(9,7,13,7,A,2);star(12,13,1,Y)
  for(let y of [2,19]){box(3,y,18,3,D);box(4,y,15,2,Y);box(5,y,6,1,L)}
 }else if(id==6){
  poly(H,8,2,21,5,15,22,3,19);poly(A,8,2,20,5,14,20,3,18)
  poly(L,8,2,19,5,19,7,7,4);line(5,16,14,18,H)
  poly(U,8,7,14,8,10,10,16,10,7,16,10,12,7,12,11,9)
  line(9,2,20,5,D,2);line(9,2,20,5,Y);star(18,4,2);line(20,5,22,10,R)
 }else if(id==7){
  path(O,11,8,13,4,19,4,20,6);star(20,5,3,Y)
  oval(10,14,8,7,M);oval(9,13,7,6,U);box(7,5,7,4,T);box(8,5,5,1,C)
  line(4,13,7,10,C);line(7,10,9,10,L)
  poly(Y,12,10,9,15,12,15,10,19,16,13,12,13,14,10)
 }else if(id==9){
  path(Y,3,3,4,7,12,11,19,6,21,3);box(10,8,5,3,D);box(11,8,3,3,Y)
  gem(12,15,7,Y,L,D);gem(12,15,5,R,P,B);star(9,12,2)
 }else if(id==10){
  path(D,12,17,11,7,15,3,18,3);poly(A,13,7,13,4,8,2,11,7);oval(8,10,5,5,H);oval(15,10,5,5,H)
  poly(H,3,11,20,11,12,21);oval(8,10,4,4,A);oval(15,10,4,4,A);poly(A,4,11,19,11,12,19);star(6,9,2)
  path(L,12,17,12,10,16,8);line(9,12,12,14,L);line(12,14,16,12,L)
 }else if(id==11){
  poly(H,6,3,15,3,14,13,21,16,21,20,4,20,4,17,8,12)
  poly(A,8,3,15,4,13,13,20,16,20,17,7,17,10,13);box(6,3,11,3,Y);box(5,19,16,2,D);box(5,18,15,2,Y)
  poly(C,9,13,1,6,8,8,12,10);line(3,7,10,10,L);line(2,11,8,13,C,2);gem(13,13,3,O,L,D)
 }else if(id==12){
  box(4,4,16,18,M);box(4,16,16,5,D);box(5,16,15,4,L);box(4,3,16,14,U);box(5,3,14,13,V);box(6,3,2,14,M)
  path(Y,8,4,18,4,18,15,8,15);gem(13,9,4,C,L,U);box(14,17,3,5,R)
 }else if(id==14){
  oval(12,12,9,9,D);oval(12,11,9,9,Y);oval(12,11,7,7,U);oval(12,11,6,6,'234463')
  for(let i=0;i<8;i++)put(12+6*Math.cos(i*Math.PI/4),11+6*Math.sin(i*Math.PI/4),L)
  poly(C,6,17,10,10,14,13);poly(R,10,10,17,5,14,13);gem(12,11,2,Y,L,D);star(5,6,2)
 }else if(id==16){
  poly(D,2,18,13,5,19,11);poly(C,2,18,13,6,17,9);line(4,17,14,8,W)
  line(10,4,18,12,O,3);line(10,4,18,12,Y,2);line(15,6,19,2,T,2);gem(19,4,3,R,L,B)
  path(O,6,20,14,16,21,18);path(Y,14,16,17,13,22,14)
 }else{
  for(let s of [1,-1]){let x=12+s*5;oval(x,9,5,5,B);oval(x,8,5,5,Y);oval(x,8,3,3,K);line(x,12,x,19,B,2);line(x,14,x,18,R)}
  gem(12,11,5,V,L,M);star(12,10,2);gem(7,19,2,Y,L,D);gem(17,19,2,Y,L,D)
 }
 for(let i=0;i<576;i++){
  let c=pix[i];if(!c&&[1,-1,24,-24].some(d=>pix[i+d]))c=K
  if(c){ctx.fillStyle='#'+c;ctx.fillRect(id%9*24+i%24,Math.floor(id/9)*24+Math.floor(i/24),1,1)}
 }
}
fs.writeFileSync('art/market.png',sheet.toBuffer('image/png'))
