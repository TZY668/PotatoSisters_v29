// Run node source_art/visions.cjs from the project root. No runtime drawing to textures.
// Integer silhouettes, enamel inlays, gold edges and a short, baked light falloff.
// Eight columns in each sheet. Rows 0..5 match the job index, row 6 is the second sword.
const {createCanvas}=require('@napi-rs/canvas'), fs=require('node:fs')
const {PI,cos,sin,sqrt,hypot,round,ceil,floor,max,min}=Math,T=PI*2
const dyes=[
 ['07354e','0a6c70','1bc690','86ffc5','e9ffcb'],
 ['561f46','af2745','ff5837','ffad45','fff7b8'],
 ['41203c','963e35','ff8132','ffcc43','fff8bc'],
 ['201d55','4c39a7','996bff','e0a9ff','fff2f4'],
 ['0b2958','1959ab','179eee','5cffff','f6fbd8'],
 ['063049','076876','0cc5aa','78ffdf','ecffd1'],
 ['56204b','c12956','fa5867','ffac77','fff2cd']
]
const G='ffca53',Y='ffffbe',O='ce6732',W='fffef2',N='100f2a',S='fff2a7'
function build(w,h,rows,out,fn){
 const sheet=createCanvas(w*8,h*rows),ctx=sheet.getContext('2d')
 for(let row=0;row<rows;row++)for(let f=0;f<8;f++){
 const pixels=new Array(w*h).fill(null),ph=f*PI/4
 const [d,b,m,a,l]=dyes[row]
 const dot=(x,y,c)=>{x=round(x);y=round(y);if(x>=0&&x<w&&y>=0&&y<h)pixels[x+y*w]=c}
 function box(x,y,u,v,c){for(let j=0;j<v;j++)for(let i=0;i<u;i++)dot(x+i,y+j,c)}
 function oval(x,y,r,s,c){
  r=max(0.1,r);s=max(0.1,s)
  for(let j=ceil(-s);j<=s;j++){
   const u=round(r*sqrt(max(0,1-(j/s)**2)))
   box(x-u,y+j,2*u+1,1,c)
  }
 }
 function line(x,y,X,Y,c,r=1){
  let n=ceil(max(1,hypot(X-x,Y-y)))
  for(let k=0;k<=n;k++)box(x+(X-x)*k/n-floor(r/2),y+(Y-y)*k/n-floor(r/2),r,r,c)
 }
 function path(p,c,r=1){for(let j=2;j<p.length;j+=2)line(p[j-2],p[j-1],p[j],p[j+1],c,r)}
 function poly(c,...p){
  const y=p.filter((_,i)=>i%2)
  for(let j=ceil(min(...y));j<=max(...y);j++){
   let xs=[]
   for(let i=0;i<p.length;i+=2){
    let k=(i+2)%p.length,y0=p[i+1],y1=p[k+1]
    if(j>=min(y0,y1)&&j<max(y0,y1))xs.push(p[i]+(p[k]-p[i])*(j-y0)/(y1-y0))
   }
   xs.sort((u,v)=>u-v)
   for(let i=0;i<xs.length;i+=2)for(let x=ceil(xs[i]);x<=xs[i+1];x++)dot(x,j,c)
  }
  path(p.concat(p[0],p[1]),c)
 }
 function star(x,y,r,c=W){poly(c,x,y-r*1.35,x+r*.24,y-r*.27,x+r,y,x+r*.22,y+r*.23,x,y+r*1.35,x-r*.21,y+r*.22,x-r,y,x-r*.22,y-r*.23);dot(x,y,W)}
 function gem(x,y,r,c=m){oval(x,y,r,r,G);oval(x,y,r-1,r-1,d);oval(x,y,r-2,r-2,c);star(x-.5,y-1,round(r*.53),W)}
 function curve(p,c,r=1){
  let xy=[]
  for(let i=0;i<=40;i++){
   let q=i/40,k=1-q
   for(let j=0;j<2;j++)xy.push(k*k*k*p[j]+3*k*k*q*p[j+2]+3*k*q*q*p[j+4]+q*q*q*p[j+6])
  }
  path(xy,c,r)
 }
 // Flared ribbon. The two halves shade separately as the plume twists.
 function plume(x,y,X,Z,r,c,v,bend=0){
  const L=max(1,hypot(X-x,Z-y)),u=-(Z-y)/L,k=(X-x)/L
  const tx=x+(X-x)*.61+u*bend,ty=y+(Z-y)*.61+k*bend
  poly(d,x-u*r,y-k*r,tx-u*r*.6,ty-k*r*.6,X,Z,tx+u*r*.85,ty+k*r*.85,x+u*r,y+k*r)
  poly(c,x-u*r*.7,y-k*r*.7,tx-u*r*.4,ty-k*r*.4,X,Z,tx+u*r*.66,ty+k*r*.66,x+u*r*.78,y+k*r*.78)
  poly(v,x,y,tx,ty,X,Z,tx+u*r*.55,ty+k*r*.55)
 }
 fn({row,f,ph,d,b,m,a,l,dot,box,oval,line,path,poly,star,gem,curve,plume})
 // One dark key line, then a fine coloured outer edge. Only highlights spill light.
 let img=ctx.createImageData(w,h),q=img.data, halo=new Float32Array(w*h), ink=new Uint8Array(w*h)
 for(let i=0;i<w*h;i++)if(pixels[i]){
  for(let j of [-1,1,-w,w])ink[i+j]=2
  if([a,l,G,Y,S,W].includes(pixels[i]))halo[i]=1
 }
 for(let i=0;i<w*h;i++)if(ink[i]===2)for(let j of [-1,1,-w,w])if(!ink[i+j])ink[i+j]=1
 for(let z=0;z<2;z++){
  for(let k of [1,w]){
   const buff=new Float32Array(w*h)
   for(let i=0;i<w*h;i++){let v=0;for(let j=-3;j<=3;j++)v+=halo[i+j*k]||0;buff[i]=v/7}
   halo=buff
  }
 }
 for(let i=0;i<w*h;i++){
  const x=i%w,y=floor(i/w),col=pixels[i]||(ink[i]==2?d:ink[i]?a:m)
  const v=parseInt(col,16)
  q[i*4]=v>>16;q[i*4+1]=v>>8&255;q[i*4+2]=v&255
  q[i*4+3]=(x<1||x>=w-1||y<1||y>=h-1)?0:pixels[i]?255:ink[i]==2?224:ink[i]==1?135:round(min(1,halo[i]*3.2)*132)
 }
 ctx.putImageData(img,f*w,row*h)
 }
 fs.writeFileSync('art/'+out+'.png',sheet.toBuffer('image/png'))
}
function beasts({row,f,ph,d,b,m,a,l,dot,box,oval,line,path,poly,star,gem,curve,plume}){
 const u=sin(ph),v=cos(ph)
 if(row===5){
  // Tide dragon. The body flexes through three turns but the jaw stays anchored to the blade.
  const sy=t=>sin(ph+4*t)
  const points=[ [8,81+10*u],[24,97+6*u],[32,96+6*u],[41,69+9*sy(1)],[47,46+7*sy(1)],[63,43+7*sy(1)],[73,76+3*v],[84,103+6*v],[109,103+3*v],[119,83+4*v],[130,57],[123,43],[146,53] ]
  const segs=[]
  for(let j=0;j<4;j++)for(let k=0;k<25;k++){
   let t=k/25,s=1-t,pt=[]
   for(let i=0;i<2;i++)pt.push(s*s*s*points[j*3][i]+3*s*s*t*points[1+j*3][i]+3*s*t*t*points[2+j*3][i]+t*t*t*points[3+j*3][i])
   segs.push(pt)
  }
  const vertebra=i=>{let [x,y]=segs[i],p=segs[max(0,i-1)],q=segs[min(99,i+1)],L=hypot(q[1]-p[1],q[0]-p[0])||1
    return [x,y,(p[1]-q[1])/L,(q[0]-p[0])/L, min(11,1+i*.16)]}
  for(let i=20;i<96;i+=3){
   let [x,y,nx,ny,r]=vertebra(i)
   plume(x,y,x-nx*(r+7)-ny*5,y-ny*(r+7)+nx*5,r*.45,a,G)
  }
  for(let i=0;i<100;i++){
   let [x,y,nx,ny,r]=vertebra(i)
   const shell=[d,b,m,a,b,a,m,b,G,Y,Y,l,G,d]
   for(let j=0;j<shell.length;j++){
    let s=j/(shell.length-1)
    let c=shell[j]
    if(i%4===0 && j>8)c=O
    if(i%4===1 && j<8)c=j%2?l:a
    if((i+j)%4===0 && j<8)c=b
    let q=(s*2-1)*r
    line(x+nx*q-ny*2,y+ny*q+nx*2,x+nx*q+ny,y+ny*q-nx,c,2)
   }
  }
  // Reaching foreleg and individual gold talons.
  path([125,67,126,85,143,92,154,89],d,9);path([125,67,126,85,143,92,154,89],m,6);path([127,70,129,83,145,90],l,2)
  for(let j=0;j<3;j++)plume(147+3*j,91,156+5*j,84+6*j,3,G,W)
  for(let i=0;i<7;i++)plume(140,49+i*2,85+4*(i%3)+u*5,22+i*10+v*4,7,m,i%2?l:a,7*sin(i+ph))
  // Antlers, swept-back ears and fiery eyebrows.
  for(let [x,y] of [[131,38],[144,36]]){
   const z=x==131?-5:0
   let branch=[x,y,x-9,26+z,x-25,23+z,x-32,14+z]
   path(branch,O,5);path(branch,G,3);path(branch,Y)
   path([x-10,26+z,x-15,14+z,x-23,10+z],G,3);path([x-21,22+z,x-27,11+z],Y,2)
  }
  poly(d,125,37,145,31,159,39,164,50,181,48,185,56,178,63,174,64,179,73,167,78,135,69,120,56)
  poly(m,127,37,146,33,157,40,162,52,180,51,182,56,169,59,159,60,150,54,144,61,138,58,126,54)
  poly(a,130,38,147,34,157,40,141,42,136,51,125,51)
  poly(m,134,44,107,30,119,48,134,52);poly(l,131,44,112,34,123,43,131,48)
  poly(l,135,50,145,56,151,53,161,57,180,55,178,61,154,59,167,66,144,63,134,72,136,62,119,65)
  poly(d,140,43,156,48,159,45,156,54,148,53);poly(G,145,46,156,49,153,52,148,51);box(152,49,2,3,N);line(147,46,155,48,W,2)
  path([139,36,148,42,156,44,162,39],G,3);path([138,34,148,40,158,42],Y,2)
  poly(d,167,53,171,48,182,48,184,54,180,56,174,53);line(171,49,180,49,a,2)
  poly('ae2350',151,62,168,65,176,72,161,70)
  poly(G,145,62,160,70,178,70,175,75,152,75,138,71)
  poly(Y,146,64,162,71,178,70,168,73,153,72)
  for(let j of [161,169,176])poly(W,j-3,60,j,66,j+1,60)
  for(let j=0;j<4;j++)plume(152+j*4,73,130+j*6-u*7,80+j*3,4,m,a)
  curve([171,57,144,60,162+v*7,10,109,30+4*v],G,2)
  curve([174,57,136,60,127,111,78,103+10*u],Y,2)
  curve([173,57,131,55,113,95,98,85+6*u],a,1)
  gem(134,36,5);star(179,47,2)
  for(let i=0;i<6;i++)star(27+i*14,29+12*sin(i*2.2+ph),i%2+1,Y)
 }
 if(row===0||row===6){
  const fire=row===6
  // Opposite wing, train, two tucked feet, breast and primary feathers.
  for(let j=8;j>=0;j--){
   const x=fire?45+j*6:46+j*7
   plume(111-j*3,62,x,111-j*3-u*(9+j),7,b,fire?G:m,4+v*3)
  }
  for(let j=0;j<6;j++){
   const y=61+j*7
   if(fire){
    const c=j%2?a:G
    curve([85,67,54,y+sin(ph+j)*26,35,y+26+u*9,9+j*4,y+sin(ph+j)*15],b,6)
    curve([85,65,54,y+sin(ph+j)*26,35,y+26+u*9,9+j*4,y+sin(ph+j)*15],c,3)
    gem(13+j*4,y+sin(ph+j)*15+3,4)
   }else plume(90,68,20+j*2,55+j*9+v*6,5,j%2?m:b,j%2?G:a,3+v*4)
  }
  for(let j of [0,1]){
   const x=94+j*21,y=88-j*4
   path([92+j*9,72,x-8,y,x+8,y+2],G,4)
   for(let i=0;i<3;i++)path([x+3*i,y,x+5+4*i,y+3,x+4+4*i,y+7],Y,2)
  }
  poly(d,60,68,92,52,123,45,144,48,138,65,128,77,113,81,82,80)
  poly(m,66,66,98,51,127,48,134,65,114,79,83,76)
  poly(l,95,74,126,51,138,62,125,76,112,79)
  for(let i=0;i<6;i++)plume(116-i*4,68,89-i*4,73+i,4,i%2?G:a,l)
  for(let j=0;j<11;j++){
   const flap=(u+1)*.5
   let x=94-7*j+flap*18,y=6+1.2*j+0.32*j*j+flap*(12+j*1.6)
   plume(110-2*j,59+j,x,y,7+(j%3),j%2?m:b,j%2?l:a,6+v*4)
   plume(107-2*j,58+j,x*.78+21,y*.8+10,5,fire?m:a,j%2?G:l,3+v*4)
  }
  for(let j=0;j<8;j++)plume(114-j*2,58+j,99-8*j,23+5*j+u*7,6,j%2?a:m,j%3?l:G,2)
  path([72,63,96,51,109,54,120,64],G,4);path([72,62,96,50,109,53,120,63],Y,2)
  gem(105,57,7)
  if(fire) {
   for(let j=0;j<4;j++){
    const x=59+j*10,y=11+3*j+u*6
    curve([132,47,127,7+5*j,84,y+22,x,y],j%2?a:G,2)
    gem(x,y,4)
   }
   for(let i=0;i<4;i++)plume(135,62,98+i*7,89+i*5+5*u,7,jumpTint(i),G,8)
   function jumpTint(i){return i%2?m:a}
  }
  for(let j=0;j<(fire?5:3);j++)plume(140,48,97+5*j,fire?18+6*j+v*7:29+5*j+v*3,5,j%2?G:a,l,-7)
  poly(d,111,60,127,38,144,35,154,39,162,49,175,51,179,59,174,65,172,59,159,59,150,67,137,74,141,68,116,76,122,66,109,67)
  poly(l,121,55,129,40,144,37,155,42,163,54,154,62,133,69,138,61,119,69,126,59,114,62)
  poly(m,118,53,130,43,144,45,150,49,160,49,153,56,145,56,134,61,138,55,123,59)
  poly(d,135,44,158,49,147,54,142,52);poly(G,143,48,154,50,146,52);dot(148,51,N)
  poly(G,161,48,175,52,178,58,176,61,172,57,153,57)
  path([159,50,171,53,175,55],Y,2);line(162,53,165,53,O)
  if(fire){
   plume(143,40,130+3*u,11+u*5,5,a,G,6);gem(134,34,4)
   poly(G,169,53,185,61,168,57);star(156,43,3,W)
  }
  for(let j=0;j<5;j++)star(36+j*14,35+7*sin(ph+j),j%2+1,Y)
 }
 if(row===3){
  // The star whale carries a constellation in blue enamel.
  const y=38+v*9
  for(let j=0;j<4;j++)curve([12,72+j*8+u*6,44,77+j*9,69,88+j*8,116,78+j*4],j%2?m:G,1)
  poly(d,78,49,85,26,106,17,101,29,108,37);poly(m,82,49,86,28,102,21,94,36)
  poly(d,48,y+15,25,y+12,10,y-12,28,y-11,41,y-4,56,y-21,79,y-24,62,y-14,52,y+6)
  poly(m,45,y+13,29,y+10,14,y-10,31,y-6,42,y+4,56,y-15,73,y-22,51,y+3)
  path([16,y-9,31,y-6,42,y+2,56,y-15,72,y-21],a,2)
  let up=[44,y+6,60,96,73,33,125,32],top=[125,32,178,28,192,72,165,86]
  let end=[165,86,101,120,51,80,44,y+6]
  const pts=[]
  for(let p of [up,top,end])for(let k=0;k<40;k++){
   let t=k/40,s=1-t
   for(let j=0;j<2;j++)pts.push(p[j]*s*s*s+3*p[j+2]*s*s*t+3*p[j+4]*s*t*t+p[j+6]*t*t*t)
  }
  poly(b,...pts);curve(up,m,3);curve(top,m,3);curve(end,l,3)
  curve([47,y+8,73,110,91,19,159,43],a,2)
  curve([81,78,93,83,135,66,177,70],m,7)
  curve([71,78,109,107,146,100,172,77],a,8)
  curve([71,74,110,98,144,81,175,75],l,10)
  curve([72,71,95,96,132,69,177,72],d,3)
  for(let j=0;j<11;j++)path([100+j*6,83-max(0,j-4),104+j*6,92-max(0,j-4)*2],m)
  oval(146,65,7,6,d);oval(146,64,4,4,G);oval(148,63,2,3,N);box(146,62,2,2,W)
  line(154,57,163,54,a,2)
  for(let j=0;j<17;j++)dot(92+(j*49)%64,44+(j*13)%16,a)
  path([80,64,92,52,107,59,121,43,136,52,149,46],G)
  for(let [x,z] of [[80,64],[92,52],[107,59],[121,43],[136,52],[149,46]])star(x,z,(x%3)+2,Y)
  const tailY=111+u*8
  poly(d,122,74,118,91,101,tailY-4,76,tailY,90,tailY-10,99,78)
  poly(m,120,77,114,92,100,tailY-6,81,tailY-2,105,78);path([120,78,114,92,99,tailY-6,81,tailY-2],l,2)
  for(let j=0;j<3;j++)line(99+6*j,80,98+6*j,87,G,2)
  for(let j=0;j<6;j++)star(21+24*j,16+6*sin(ph+j),2+j%3,Y)
  for(let j=0;j<6;j++)star(21+8*j,79+j*5+u*6,2+j%2,m)
  curve([124,34,110,14+u*7,107,14-v*5,101,16-u*6],a,1)
  curve([124,34,124,15,149,9+u*8,157,13+u*8],a,2)
  star(159,13+u*8,4,W)
 }
 if(row===4){
  // The bolt-wolf in profile. A pointed ruff and streaming fur follow the lunge.
  for(let j=0;j<6;j++){
   let y=23+j*14,x=16+16*sin(ph+j)
   let z=[120,y+11,68,y-5,80,y+11,47,y-4,51,y+11,x+5,y-2]
   path(z,b,5);path(z,a,3);path(z,Y)
  }
  for(let j=0;j<10;j++){
   let y=24+j*9+sin(ph+j)*8,x=18+floor(4*Math.abs(j-4))+8*cos(ph+j)
   plume(114,50+j*4,x,y,14,j%2?m:b,j%2?l:a,13+4*v)
  }
  for(let j=0;j<5;j++)plume(112,50+j*8,58+5*j,47+j*15+u*5,12,j%2?a:m,l,j%2?12:-5)
  poly(d,76,62,84,38,54,14,95,20,106,29,129,8,128,36,146,46,154,55,178,55,184,60,174,75,150,78,173,93,160,99,126,97,110,109,86,111)
  poly(m,81,56,86,35,64,19,95,24,106,35,124,16,122,40,141,47,151,60,169,58,164,68,136,62,119,75,85,88)
  poly(a,67,20,90,26,103,49,86,40)
  poly(d,78,26,89,29,99,44,91,39)
  poly(a,107,37,123,18,114,39)
  poly(b,108,47,118,39,133,42,143,53,119,60,113,85,88,91)
  poly(l,99,71,120,57,141,62,170,59,178,64,170,70,147,70,133,66,122,78,103,92,111,80,75,92)
  poly(d,110,46,130,50,142,57,128,61,119,57)
  poly(G,119,51,136,56,127,58);box(129,54,2,4,N);line(121,51,136,55,W,2)
  poly(a,102,35,133,46,141,54,119,47);path([102,41,126,47,136,52],Y,2)
  poly(d,164,59,169,54,181,55,182,62,175,64);line(170,56,178,56,a,2)
  poly('992154',130,70,146,74,164,91,134,87);poly('fc5683',131,78,154,84,158,89,140,86)
  poly(a,121,72,138,87,168,92,158,97,134,94,112,102)
  poly(W,122,79,141,87,166,91,145,92,129,89)
  for(let i=0;i<4;i++)poly(W,140+i*9,70,144+i*9,76+i,146+i*9,70)
  poly(Y,150,89,157,81,157,90)
  for(let j=0;j<5;j++)plume(107+j*4,77+j*2,56+11*j,109+j*2+v*4,10,j%2?m:a,l,-10)
  path([57,59,84,58,80,65,107,60,98,68,124,63],a,4)
  path([57,59,84,58,80,65,107,60,98,68,124,63],W,2)
  gem(95,57,7);star(177,53,3)
 }
 if(row===1){
  // Roaring tiger.
  for(let s of [-1,1]){
   const X=x=>96+x*s,flip=p=>p.map((x,i)=>i%2?x:X(x))
   const shape=(c,...p)=>poly(c,...flip(p)),stroke=(p,c,w)=>path(flip(p),c,w)
   for(let j=0;j<10;j++){
    let y=20+j*9+sin(ph+j)*5,x=54+18*sin(j/3)+cos(ph+j)*7
     let p=[24,65,x+2,y+15,x+20,y+5,x,y-14]
     curve(flip(p),b,6);curve(flip(p),j%2?G:m,3)
    plume(X(26),63,X(x),y,10,b,j%2?m:a,9*s)
   }
    oval(X(36),35,17,19,d);oval(X(36),35,14,16,G);oval(X(36),35,12,14,b);oval(X(36),35,8,10,N)
   shape(d,-1,22,17,24,39,38,47,60,56,73,41,74,45,90,29,87,22,103,0,113)
   shape(m,0,23,21,29,43,45,46,66,51,71,26,75,22,93,0,103)
   shape(a,0,25,17,27,38,39,45,55,30,46,11,40,0,51)
   shape(b,0,44,6,50,2,67,22,77,23,93,12,103,0,107)
   for(let j=0;j<4;j++)plume(X(31),58+j*8,X(60-7*j+5*u),53+16*j+4*v,9,j%2?l:a,j%2?G:l,s*3)
   shape(l,5,59,13,54,37,51,32,64,43,63,33,72,21,80,9,75)
   shape(d,6,62,7,49,15,43,42,42,33,53,23,61,12,63)
   shape(G,10,54,31,48,26,55,14,60)
   shape(N,17,54,22,50,20,57,18,58)
   stroke([11,53,25,48,34,47],W,2)
   shape(l,5,52,14,41,25,41,43,35,30,47,17,47)
   shape(d,32,57,44,51,40,60,32,60,23,66,31,58)
   shape(d,30,71,45,68,52,73,35,73,24,78)
    for(let i=0;i<3;i++)shape(d,1,27+i*6,12+i*3,29+i*5,8,32+i*5,2,31+i*5)
    shape(d,0,28,4,33,0,49)
   const jaw=9+6*u
   shape(d,-1,71,18,71,22,79,13,96+jaw,0,99+jaw)
   shape('8e2442',0,80,13,81,11,93+jaw,0,95+jaw)
   shape('ff5264',0,88+jaw,10,91+jaw,5,95+jaw,0,95+jaw)
   shape(W,11,76,18,75,18,83,12,90)
   shape(Y,9,94+jaw,15,85,15,90+jaw)
   shape(l,0,97+jaw,9,94+jaw,18,90+jaw,11,99+jaw,0,102+jaw)
   shape(l,0,66,11,61,24,69,21,78,15,81,0,77)
   shape(d,0,63,9,62,12,65,0,74)
   shape(b,0,64,8,63,6,66,0,69)
   stroke([0,74,8,78,18,77],d,2)
   for(let j=0;j<3;j++)curve(flip([18,70+j*2,30,68+j*3,52,74+j*3,72,57+14*j+u*5]),Y)
  }
  for(let i=0;i<5;i++)star(36+i*29,17+9*sin(ph+i),i%3+1,Y)
 }
 if(row===2){
  // Brass ignition wheel, cam teeth and four spent cartridges.
  function polar(x,r,h=0){return[96+cos(x)*r-sin(x)*h,64+sin(x)*r+cos(x)*h]}
  for(let j=0;j<4;j++){
   let phi=ph*.25+j*PI*.5
   let p=[]
   for(let i=0;i<24;i++)p.push(...polar(phi+.26+.99*i/23,53))
   path(p,b,6);path(p,G,3);path(p,Y)
  }
  for(let j=0;j<12;j++){
   let t=ph/6+j*T/12
   let pt=(r,z)=>polar(t,r,z)
   poly(d,...pt(34,-8),...pt(49,-8),...pt(55,0),...pt(49,8),...pt(34,8))
   poly(O,...pt(33,-7),...pt(48,-6),...pt(52,0),...pt(48,6),...pt(33,6))
   poly(G,...pt(39,-5),...pt(45,-5),...pt(49,0),...pt(45,5),...pt(39,5))
   line(...pt(43,-4),...pt(43,4),Y,2)
   line(...pt(31,0),...pt(45,0),d,3)
   oval(...pt(36,0),2,2,l)
  }
  for(let j=0;j<4;j++){
   const t=PI*.5*j
   for(let i=0;i<3;i++){
    let r=50+(j%2?0:17)-i*10
    let pt=(rr,z)=>polar(t,rr,z)
    poly(d,...pt(r,-13),...pt(r+12,0),...pt(r,13),...pt(r-5,13),...pt(r+5,0),...pt(r-5,-13))
    path([...pt(r-3,-12),...pt(r+8,0),...pt(r-3,12)],i%2?G:Y,3)
   }
  }
  for(let j=0;j<8;j++){
   let p=[]
   for(let i=0;i<=8;i++)p.push(...polar(j*PI/4+i*.086,32))
   path(p,G,3);path(p,Y)
   let t=j*PI/4+.32
   line(...polar(t,27),...polar(t,18),m,3)
   line(...polar(t,25),...polar(t,18),Y)
  }
  for(let j=0;j<4;j++){
   let phi=.42+j*1.68,dx=-54+32*j
   star(96+dx+u*8,62+30*sin(phi)+13*v,3,G)
  }
  star(96,64,12+3*u,G);star(96,64,9+2*u,W)
 }
}
function burst({row,f,ph,d,b,m,a,l,dot,box,oval,line,path,poly,star,gem,curve,plume}){
 const t=f/8,z=48
 for(let j=0;j<(row===3?5:8);j++){
  let dir=j*T/(row===3?5:8)+(row===3?-PI/2:.14)+t*(row===1?.86:.28)
  const pt=(r,h=0)=>[z+r*cos(dir)-h*sin(dir),z+r*sin(dir)+h*cos(dir)]
  let R=min(43,(j%2===0?30:22)+j%3*2)+(t-.3)*12
  let dest=R*(1-(1-t)**4*.8),src=R*t*.91
  if(row===4){
   let p=[...pt(src),...pt((src+dest)/2,-6*(1-t)),...pt((src+dest)*.56,3*(1-t)),...pt(dest)]
   path(p,m,3);path(p,l)
  }else if(row===3)star(...pt(dest),5*(1-t),j%2?a:G)
  else if(row===2) {
   line(...pt(src),...pt(dest),G,ceil(4-4*t));box(...pt(dest),3,3,Y)
  }else plume(...pt(src),...pt(dest),4.5*(1-t),j%2?G:m,j%2?Y:a,(row===1?7:2)*(1-t))
  if(j%2&&t>0)box(...pt(dest+6,-2),2,2,W)
 }
 if(f<6){star(z,z,19*(1-.15*f),a);star(z,z,15*(1-.15*f),W)}
}
build(192,128,7,'visions',beasts)
build(96,96,6,'bursts',burst)
