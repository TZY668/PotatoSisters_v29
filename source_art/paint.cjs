// Run with node from the Godot project root. Original pixel assets, no dependencies.
const fs=require('fs'),z=require('zlib')
let W,H,A,seed,colors={},rand=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296),R=(a,b)=>Math.floor(a+rand()*(b-a+1)),pick=a=>a[R(0,a.length-1)]
const {sin,cos,atan2,sqrt,round,abs,PI,floor,hypot,min,max}=Math,T=2*PI
function init(w,h,s){W=w;H=h;seed=s;A=Buffer.alloc(w*h*4)}
function C(c){if(typeof c=='number')return c;return colors[c]??=(parseInt(c.length==6?c+'ff':c,16)>>>0)}
function box(x,y,w,h,c){c=C(c);x=round(x);y=round(y);for(let j=max(y,0);j<min(y+h,H);j++) for(let i=max(x,0);i<min(x+w,W);i++)A.writeUInt32BE(c,(i+j*W)*4)}
function dot(x,y,c,r=1){box(x-r+1,y-r+1,r*2-1,r*2-1,c)}
function oval(x,y,w,h,c){for(let j=-h;j<=h;j++){let n=round(w*sqrt(1-(j/(h+.28))**2));box(x-n,y+j,n*2+1,1,c)}}
function line(x,y,u,v,c,r=1){let n=max(1,Math.ceil(hypot(x-u,y-v)));for(let i=0;i<=n;i++)dot(x+(u-x)*i/n,y+(v-y)*i/n,c,r)}
function stamp(x,y,a,p,k=1){a.forEach((row,j)=>[...row].forEach((s,i)=>{if(p[s])box(x+i*k,y+j*k,k,k,p[s])}))}
function png(name){function int(a){let b=Buffer.alloc(4);b.writeUInt32BE(a>>>0);return b}
function chunk(k,v){let b=Buffer.concat([Buffer.from(k),v]),a=-1;for(let u of b){a^=u;for(let i=0;i<8;i++)a=a&1?(a>>>1)^0xedb88320:a>>>1}return Buffer.concat([int(v.length),b,int(~a)])}
let scan=Buffer.alloc((W*4+1)*H);for(let j=0;j<H;j++)A.copy(scan,j*(4*W+1)+1,j*4*W,(j+1)*4*W)
fs.writeFileSync('art/'+name+'.png',Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([int(W),int(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',z.deflateSync(scan)),chunk('IEND',Buffer.alloc(0))]))}
let ink='302749',white='fff6ca',gold='ffbf60',aqua='7bf4e6',pink='ff86c4'
function star(x,y,c,r){box(x-r,y,r*2+1,1,c);box(x,y-r,1,2*r+1,c);if(r>=3)dot(x,y,c,2);dot(x,y,white)}
const themes=[
'84c789 92cf89 69b385 559a75 bdda83 c6ad78 dcc58e 386674 255062 3b9471 69be6b a8df76 f8939c',
'79abc8 8fc2d9 689bc2 6086ab bcf0eb 9dcad5 cbe4df 40538a 323964 587fba 8ac6e4 d8ffff ffc787',
'd9946b e6a476 c27e65 ad6761 f4c37e cd8157 f1b978 86455b 623550 b86553 eb9056 ffd479 ffdddd',
'668fb0 749ab8 627fa2 526693 96d8c9 9e91b5 c3acc6 434274 342c5e 5465a5 8980c6 d8acf0 f98da5',
'dca9ad eebbb7 c990a2 a57884 fbe9ae ca917d ffddad 754c70 602e5a a44973 f683a5 ffd6cc fff2bb',
'58b6ba 77cacc 4b99b0 438da0 a4ffff aa8071 edbe88 2e6387 204778 3182ad 75ceec e5fffd fde058',
'755466 866476 674965 593c51 f59962 a45246 ce7354 7c353c 39233d 813541 fd693d ffc868 ffa271',
'5566a0 637ab3 495f93 434378 a8bcff 8171af b8abde 523b80 322452 4e468f 9a7ae8 f6b0fc 7bfcde'].map(s=>s.split(' '))
function wall(x,y,n){let u=min(x,24-x),v=min(y,19-y);return u<0||v<0||n==1&&u<5&&abs(y-10)<=2||n==2&&u+v<7||n==3&&u+v<3||n==4&&v<4&&abs(x-12)<3||n==5&&u<6&&(y<4||y>15)||n==6&&u<3&&v<7||n==7&&u*2+v<8}
function bush(x,y,p,s){let [d,b,l,h]=p.slice(8,12)
oval(x,y+4,s+1,round(s*.66),d)
for(let i=0;i<7;i++){let a=i*T/7;oval(x+cos(a)*s*.62,y+sin(a)*s*.43,round(s*.55),round(s*.48),d)}
for(let j=1;j>=-1;j--)for(let i=-1;i<2;i++){
let X=x+i*s*.56+R(-2,2),Y=y+j*s*.37
oval(X,Y,round(s*.51),round(s*.4),b)
oval(X-1,Y-2,round(s*.43),round(s*.3),l)
for(let k=0;k<4;k++)box(X+R(-4,2),Y+R(-5,-2),R(2,4),2,h)}
if(rand()<.72)for(let i=0;i<4;i++){let X=x+R(-s+3,s-4),Y=y+R(-5,5);oval(X,Y,2,2,p[12]);dot(X,Y,white)}}
function crystal(x,y,h){
let w=round(h*.29)
for(let j=0;j<h;j++){let b=round(w*min(1,j/(h*.34),(h-j)/(h*.17)));box(x-b-1,y-h+j,2*b+3,1,'4e346b');box(x-b,y-h+j,b+1,1,j<h*.4?'ffd0fa':'c876fa');box(x+1,y-h+j,b,1,j<h*.44?'bc7df8':'7658c4')}
line(x-1,y-h+2,x-w+1,y-h*.6,'fff4fc');star(x-w,y-round(h*.66),'ffd6ef',2)}
function pit(x,y,w){
let h=round(w*.53);for(let [r,c] of [[1,'977272'],[.91,'694b67'],[.78,'473857'],[.58,'5e4379']])oval(x,y,round(w*r),round(h*r),c)
for(let i=0;i<35;i++){let a=rand()*T,t=rand()*.6+.72;oval(x+w*t*cos(a),y+h*t*sin(a),R(1,5),R(1,2),pick(['855869','b47d72','624859']))}
for(let i=0;i<6;i++){let a=rand()*T,X=x+cos(a)*w*.43,Y=y+sin(a)*h*.4;for(let j=0;j<5;j++){let u=X+cos(a)*w*.18+R(-4,4),v=Y+sin(a)*h*.22+R(-2,2);line(X,Y,u,v,'523955',2);line(X,Y,u,v,j<3?'e58ddc':'9960ad');X=u;Y=v}}}
function ufo(x,y){
for(let j=0;j<47;j++){let w=40-j*.7;for(let i=0;i<4;i++)oval(x+1.36*j+R(-w,w),y-j,R(2,9),R(1,3),pick(['976e73','786077','9f8172','686277']))}
pit(x,y+6,51)
for(let i=-1;i<=1;i+=2){line(x+18*i,y,x+27*i,y+15,ink,3);box(x+27*i-5,y+14,11,4,ink)}
oval(x,y+4,37,11,ink);oval(x,y+3,35,10,'625180')
for(let i=-2;i<=2;i++)box(x+i*11-3,y+8-abs(i)*2,6,3,'f677a0')
oval(x,y,43,11,ink);oval(x,y-2,41,10,'8d76a9');oval(x,y-4,39,8,'ffe0bf')
oval(x,y-6,33,7,'bb8abc');oval(x,y-6,30,6,'826a9c')
line(x-12,y-16,x-21,y-32,ink,2);oval(x-22,y-33,4,4,ink);oval(x-22,y-34,3,3,pink);dot(x-23,y-35,white)
oval(x,y-11,23,17,ink);oval(x,y-12,21,15,'368baf');oval(x-1,y-14,20,13,'72d8d8')
oval(x-3,y-17,16,10,'b5f4e3');oval(x-11,y-21,4,2,'ffffe0');dot(x-16,y-17,'ffffff',2)
for(let i of [-1,1]){line(x+i*6,y-12,x+i*9,y-20,'487983',2);oval(x+i*10,y-20,2,2,'5d857e')}
oval(x,y-10,12,8,'4b6281');oval(x,y-10,11,7,'a4f090')
for(let i of [-1,1]){line(x+i*7,y-13,x+i*4,y-10,ink);line(x+i*7,y-10,x+i*4,y-13,ink);box(x+8*i-1,y-9,3,1,'fe9394')}
box(x-1,y-9,3,2,ink)
oval(x,y-3,24,3,'514465');oval(x,y-4,21,2,'8071a5')
for(let i=-3;i<=3;i++){let X=x+i*12,Y=y+5-round(i*i*.6);oval(X,Y,4,3,ink);oval(X,Y-1,3,2,i%2?aqua:gold);box(X-2,Y-2,3,1,white)}
for(let i=0;i<3;i++)line(x+11+i*2,y-26+i*5,x+17-i*3,y-20+i*6,'627b97')
crystal(x-32,y+17,19);crystal(x-41,y+14,12)
}
function flag(x,y,side){
let c=side?'45c9ca':'f27d67'
oval(x,y,12,4,'585167');box(x-2,y-34,4,35,ink);box(x-1,y-33,1,32,gold)
for(let i=0;i<20;i++){let a=round(2*sin(i*.36));box(x+2+i,y-32+a,1,15-(i%4==2?3:0),ink);box(x+2+i,y-31+a,1,12-(i%4==2?3:0),c)}
oval(x,y-36,3,3,ink);dot(x,y-36,gold,2)
oval(x+11,y-24,3,2,white);for(let i=-1;i<=1;i++)dot(x+11+i*3,y-28+abs(i),white)
}
function map(n){
init(696,576,1924+n*77);let p=themes[n];box(0,0,W,H,p[7])
for(let j=0;j<1000;j++)oval(R(0,W),R(0,H),R(3,11),R(1,4),pick([p[8],p[9]]))
for(let j=0;j<20;j++)for(let i=0;i<25;i++)if(!wall(i,j,n))box(48+i*24,48+j*24,24,24,p[0])
function inside(x,y){return !wall(floor((x-48)/24),floor((y-48)/24),n)}
for(let i=0;i<470;i++){let x=R(48,648),y=R(48,528),c=pick([p[1],p[2],p[0]]);if(!inside(x,y))continue;for(let j=0;j<12;j++)oval(x+R(-19,19),y+R(-12,12),R(4,12),R(2,5),c)}
for(let i=0;i<3700;i++){let x=R(48,648),y=R(48,528);if(!inside(x,y))continue
box(x,y,R(2,5),1,pick([p[4],p[1],p[2]]))
if(i%4==0){box(x,y,4,1,p[3]);box(x-1,y-2,2,2,p[2]);box(x+2,y-3,1,3,p[4])}}
for(let i=0;i<125;i++){let x=R(58,638),y=R(58,518);if(!inside(x,y))continue
for(let j=0;j<4;j++){let X=x+R(-6,6),Y=y+R(-6,6);box(X,Y,1,3,p[3]);star(X,Y-1,pick([white,p[12],gold]),1)}}
for(let y=48;y<528;y+=2)for(let x=48;x<648;x+=2){
if(!inside(x,y))continue
let d=min(abs(y-286-18*sin((x-348)*.022)-23*sin((x-348)*.007+n)),abs(x-345-32*sin((y-288)*.024+n)),hypot(x-348,y-288)-41)+R(-3,3)+2*sin(x*.3+y*.12)
if(n==4)d=min(abs(y-288+.5*(x-348)),abs(y-288-.5*(x-348)))
if(n==5)d=min(abs(y-284),abs(x-348),abs(y-130),abs(y-440))
if(n==6)d=abs(max(abs(x-348)*.75,abs(y-288))-139)
if(n==7)d=abs(hypot(x-348,y-288)-158)
if(d<20)box(x,y,2,2,d<16?p[6]:p[5])}
for(let i=0;i<2300;i++){let x=R(50,645),y=R(48,524);if(A.readUInt32BE((y*W+x)*4)==C(p[6]))box(x,y,R(2,6),R(1,2),pick([p[5],p[4]]))}
for(let r of [42,39,28])for(let i=0;i<640;i++){let a=i/640*T;if(i%80>6)dot(348+cos(a)*r,288+sin(a)*r,p[5])}
oval(348,295,12,8,p[5]);for(let j=0;j<4;j++)oval(330+12*j,283+(j%3? -6:0),4,5,p[5])
for(let j=-2;j<22;j++)for(let i=-2;i<27;i++)if(wall(i,j,n)){
let x=48+i*24,y=48+j*24;box(x,y,24,24,p[8])
if(n==2){for(let l=0;l<3;l++){let Y=y+l*8;box(x,Y,23,7,p[7]);box(x,Y,23,2,p[5]);box(x+2,Y+2,8,1,p[6])}}
else bush(x+12,y+8,p,12)
if(!wall(i,j+1,n)){box(x,y+21,24,3,p[8]);box(x,y+17,24,3,p[7])}
if(!wall(i,j-1,n))box(x,y,24,2,p[11])
}
for(let x=60;x<648;x+=24)for(let y of [48,526])if(inside(x,y)&&abs(x-348)>42&&rand()<.73){
box(x-12,y-3,24,5,'5c4156');box(x-12,y-3,24,2,'d59063');box(x-3,y-9,7,12,ink);box(x-2,y-8,5,10,'b46b57');box(x-2,y-8,5,3,'ffcd86')}
for(let [x,y] of [[179,305],[481,381],[404,143],[260,446],[565,210],[105,368]])if(inside(x,y)){
pit(x,y,25);crystal(x-7,y+3,15);crystal(x+2,y+6,24);crystal(x+10,y+6,11)}
ufo(211,185)
for(let [x,y] of [[431,221],[248,352],[575,421],[120,181],[390,428]]){
if(!inside(x,y))continue
for(let j=0;j<11;j++){let X=x+R(-28,26),Y=y+R(-14,12);box(X,Y,R(2,6),3,'584761');box(X,Y,3,1,gold)}
oval(x,y,14,6,'66546f');line(x-11,y-6,x+9,y+2,ink,4);line(x-10,y-7,x+8,y,'a59ab1',3);line(x-6,y-7,x+6,y-2,'76f0cb')
box(x-9,y-7,4,5,'7d589f');box(x+5,y-2,4,4,ink)}
flag(289,251,0);flag(393,347,1)
for(let x of [154,485])for(let y of [111,477])if(inside(x,y))flag(x,y,x>300)
if(n>=4)landmark(n,inside)
png('land'+n)
}
for(let i=0;i<4;i++)map(i)
// Twelve directional weapon poses; the hero stays upright while the hands aim.
const mint='5affcf',rose='ff679e',sun='ff9440',ice='eaffff'
function paw(x,y){oval(x,y,3,3,ink);oval(x,y,2,2,white);box(x-1,y+1,3,1,'ffa785')}
function rig(k,i){
 let x=32+i*64,y=32,d=[0,3,6,7,0,-2,0,0,0,0,0,0][i]
 if(k==0){
 let b=x+16
 for(let a of [-1,1]){
 line(b-5,y+a*13,x+7-d,y,'feffc8')
 for(let [r,c] of [[3,ink],[2,'199693'],[1,mint]]){
 line(b-5,y+a*13,b+3,y+a*6,c,r);line(b+3,y+a*6,b,y,c,r)}
 star(b-5,y+a*13,gold,2)}
 if(i<=3){line(x+7-d,y,x+28-d,y,ink,2);line(x+7-d,y,x+28-d,y,ice);star(x+28-d,y,mint,3)}
 paw(b,y);paw(x+7-d,y+2)
 }else if(k==1){
 line(x+5,y,x+29,y,ink,4);line(x+11,y,x+29,y-1,rose,3);line(x+12,y-2,x+29,y-2,ice,2)
 line(x+11,y-5,x+11,y+5,ink,2);line(x+11,y-5,x+11,y+5,gold);star(x+13,y,white,3);paw(x+7,y)
 }else{
 let b=x+9-[0,0,0,0,4,2,0,4,2,0,1,0][i]
 box(b,y-5,17,9,ink);box(b+2,y-4,12,6,'71567e');box(b+1,y-3,13,2,gold);box(b+3,y-7,5,3,ink);box(b+4,y-6,3,1,aqua);box(b+12,y-5,3,8,sun);box(b+3,y,5,7,ink)
 paw(b+3,y+4);paw(b+11,y+4);if([3,4,6,7,9].includes(i))star(b+18,y-1,gold,4)}
}
for(let k=0;k<3;k++){init(768,64,k);for(let i=0;i<12;i++)rig(k,i);png('pose'+k)}
const dims=[[264,48],[180,180],[154,24]]
for(let k=0;k<3;k++){
 let [w,h]=dims[k];init(w*4,h*4,k)
 for(let f=0;f<16;f++){
 let t=f/15,q=1-(1-t)**7,x=f%4*w,y=floor(f/4)*h+h/2
 if(k==1){
 x+=90
 for(let a=0;a<2;a++)for(let j=0;j<450;j++){
 let u=j/450,b=PI*(a+u)+t*7,r=(79-9*sin(PI*u))*q,sz=round(10*sin(u*PI)*(1-t*.8))
 for(let s=-sz;s<=sz;s++)dot(x+(r+s)*cos(b),y+(r+s)*sin(b),s<-sz*.6?'b94499':s>sz*.65?gold:s<0?rose:ice)
 }
 for(let j=0;j<21;j++){let b=j*2.4+t*2,r=(36+j%5*9)*q+t*11;star(x+cos(b)*r,y+sin(b)*r,j%2?pink:gold,j%4+1)}
 }else{
 let end=round((w-6)*q),c=k?sun:mint
 for(let j=0;j<end;j++){
 let p=j/end,l=round((k?3:6)*(1-t)*p)+1
 box(x+j,y-l,1,2*l+1,k?'fc4d4d':'19a2a9')
 box(x+j,y-l+1,1,l*2-1,c);dot(x+j,y,ice)
 for(let a of [-1,1])dot(x+j,y+a*((k?6:13)+3*sin(p*10-t*8)),c)
 }
 if(!k)for(let a of [-1,1])for(let j=0;j<3;j++){
 let h=end-1-j*12;if(h<29)continue
 line(x+h,y,x+h-24,y+a*(15-j*3),'126c88',4);line(x+h,y,x+h-24,y+a*(15-j*3),mint,3);line(x+h,y,x+h-24,y+a*(15-j*3),ice)}
 for(let j=0;j<(k?5:14);j++)star(x+R(3,max(4,end-3)),y+R(3-h/2,h/2-4),c,R(1,3))
 star(x+end,y,white,5)
 }
 }
 png('arc'+k)
}
// Starfall sanctuary. 6 animals x 6 poses, 40 pixels per cel.
function baby(k,f,x,y){
 let fur=['fff1e6','ffdf67','ee7646','bcdeff','ffb5d3','70e5bb'][k],lo=['e6a8bd','ff973c','973e4e','7d94d1','df689d','368c9c'][k],milk='fff3d8',eye='382039',blush='ff8793',c=f==2?1:f==3?-2:0,b=f==5?2:0
 function ball(u,v,a,h,col,edge=ink){oval(x+u,y+v,a+1,h+1,edge);oval(x+u,y+v,a,h,col)}
 function bar(u,v,w,h,col){box(x+u,y+v,w,h,col)}
 function rod(u,v,l,m,col,r){line(x+u,y+v,x+l,y+m,col,r)}
 if(k==2||k==5){for(let i=0;i<10;i++)ball(7+i,10-floor(i*i/8)+c,2,3,i%4<2?lo:fur)}
 for(let d of [-1,1])ball(d*5,14+(f==1?d:0),3,2,k==1?lo:milk)
 ball(0,9,9,7,lo);oval(x,y+8,8,6,fur);oval(x,y+11,5,4,milk)
 y+=c+b
 for(let d of [-1,1]){
 if(!k){let u=d*(7+(f==2?3:0));ball(u,-8,3,8,fur);oval(x+u,y-9,1,6,blush)}
 if(k==1&&d==1){ball(2,-10,2,4,fur);ball(-2,-11,2,3,fur)}
 if(k==2){ball(d*9,-7,4,5,fur);oval(x+d*9,y-7,2,3,eye)}
 if(k==4)for(let n=-1;n<=1;n++){ball(d*14,-1+n*5,3,2,lo);bar(d*14-1,-2+n*5,3,1,blush)}
 if(k==5){ball(d*8,-9,2,5,gold);ball(d*13,-2,3,4,lo)}
 }
 ball(0,0,13,10,lo);oval(x,y-1,13,9,fur);oval(x,y+4,10,5,milk)
 if(k==3){for(let i of [-2,0,2])dot(x+i,y-7,lo)}
 for(let d of [-1,1]){
 let u=d*6
 if(k==2){oval(x+u,y,4,5,milk);oval(x+u,y+1,3,4,lo);bar(u-2,-6,4,2,milk)}
 if(f==2||f==4||f==5){bar(u-2,0,5,1,eye);if(f==4)bar(u-1,-1,3,1,eye)}
 else {oval(x+u,y,2,3,eye);bar(u-1,-2,2,2,'ffffff');bar(u,2,1,1,'c77384')}
 bar(d*9-2,3,4,2,blush);bar(d*9-1,3,1,1,'ffc9bd')
 let h=f==4?-5:f==1?d*2:0
 ball(d*(f==4?12:8),10+h,2,3,fur)
 }
 if(k==1)ball(0,3,3,1,lo)
 else {bar(-1,2,3,1,eye);bar(0,3,1,1,eye);bar(-2,4,2,1,eye);bar(1,4,2,1,eye);if(f==4){bar(-1,4,3,3,eye);bar(0,5,1,2,blush)}}
 let scarf=['fb6e94','63cabc','fbb44a','8878fb','7fd2c9','ed7279'][k]
 bar(-6,9,13,2,ink);bar(-5,9,11,1,scarf);star(x,y+10,gold,2)
 if(k==0||k==3||k==5){ball(7,-9,3,2,scarf);ball(12,-9,2,2,scarf);dot(x+10,y-9,gold,2)}
 if(f==4){star(x-15,y-11,gold,2);star(x+15,y-14,white,2)}
}
init(240,240,13)
for(let k=0;k<6;k++)for(let f=0;f<6;f++)baby(k,f,f*40+20,k*40+20)
png('babies')
init(480,270,74)
box(0,0,W,H,'95e2f4')
for(let j=0;j<14;j++){let x=R(0,W),y=R(12,60);oval(x,y,20,4,milkSky());oval(x+3,y-3,10,6,milkSky())}
function milkSky(){return 'fff4db'}
for(let x=0;x<W;x+=2)box(x,50+10*sin(x*.04),2,45,'73bda0')
box(0,72,W,198,'89d285')
for(let j=0;j<1300;j++){let x=R(0,W),y=R(73,270);oval(x,y,R(2,6),1,pick(['74c28a','9add81','a2d983']))}
for(let y of [67,74]){box(0,y,W,4,'985369');box(0,y,W,2,'ffd390')}
for(let x=0;x<W;x+=14){box(x,63,6,18,'92576a');box(x+1,64,4,15,'ffcd87');box(x+1,64,1,15,'fff3bf')}
for(let x of [30,92,389,451]){
 oval(x,88,21,4,'5fac81');box(x-5,40,10,49,'663c59');box(x-2,48,6,38,'ac6260')
 for(let [u,v] of [[-13,55],[13,55],[0,37]]){oval(x+u,v,18,16,ink);oval(x+u,v,17,15,'b34772');oval(x+u,v-3,16,12,'ff8596');oval(x+u,v-6,14,9,'ffb19c')
 for(let i=0;i<9;i++)star(x+u+R(-10,10),v+R(-10,6),white,1)}
}
for(let j=0;j<180;j++)star(R(0,479),R(85,269),pick([white,pink,gold]),1)
png('grove')
// Star spirits, animated in a 48px grid.
init(384,144,22)
function spirit(k,f){
 let x=f*48+24,y=k*48+25+round(sin(PI*f/4)*2),p=['ffcf4b','70e6fd','ff8655'][k],d=['b45452','516aca','b43a6f'][k],hi=['fff8a3','dbffff','ffdc6e'][k],a=round(3*cos(f*PI/4))
 function blob(u,v,w,h,c,b=ink){oval(x+u,y+v,w+1,h+1,b);oval(x+u,y+v,w,h,c)}
 for(let s of [-1,1]){
 if(k==0){
 let X=x+s*14,Y=y-7
 for(let [r,c] of [[4,ink],[3,p],[1,hi]]){line(X-s*6,Y+4,X+s*3,Y-2,c,r);line(X+s*3,Y-2,X-s,Y-3,c,r);line(X-s,Y-3,X+s*4,Y-10,c,r)}
 }else if(k==1){
 for(let j=0;j<3;j++){let u=17-j*2,v=-6+j*6+a
 line(x+s*10,y+4,x+s*u,y+v,ink,5);line(x+s*10,y+4,x+s*u,y+v,p,4);line(x+s*11,y+4,x+s*u,y+v,ice,2)}
 }else {
 blob(s*10,13,4,3,d)
 blob(s*11,-8,4,5,d);blob(s*11,-8,2,3,hi,d)
 }
 }
 if(k==2)for(let [r,c] of [[6,ink],[5,d],[4,p],[2,hi]]){line(x,y-9,x-4,y-14,c,r);line(x-4,y-14,x+a,y-19,c,r-1)}
 blob(0,2,14,13,d);oval(x,y,14,12,p);oval(x,y+4,11,8,hi)
 if(k==1){for(let j=-1;j<=1;j++)blob(j*6,-11,2,j==0?6:4,hi,d);star(x,y-10,white,3)}
 if(k==0){line(x-2,y-5,x+2,y-10,d,2);line(x-2,y-5,x+2,y-5,d,2);line(x+2,y-5,x,y-2,d,2)}
 for(let s of [-1,1]){
 let u=x+s*6
 if(f==6){box(u-2,y+2,5,1,ink);box(u-1,y+1,3,1,ink)}
 else {oval(u,y+1,2,3,ink);box(u-1,y-1,2,2,'ffffff');dot(u+1,y+3,d)}
 box(x+s*10-2,y+5,4,2,'ff8198')
 blob(s*10,10+a/2,3,2,white)
 }
 box(x-2,y+5,5,1,ink);dot(x,y+4,ink);if(f==2||f==3){box(x-1,y+6,3,2,ink);dot(x,y+7,pink)}
 for(let i=0;i<2;i++)star(x+(i?19:-19),y+12-a-i*5,hi,2)
}
for(let i=0;i<3;i++)for(let f=0;f<8;f++)spirit(i,f)
png('spirits')

function landmark(n,inside){
for(let x of [127,268,434,576])for(let y of [148,403]){
 if(!inside(x,y))continue
 if(n==4){
 oval(x,y,32,10,'ad7185');box(x-6,y-39,12,39,ink);box(x-3,y-37,6,35,'aa5968')
 for(let [u,v] of [[-16,-33],[14,-36],[1,-52]]){
 oval(x+u,y+v,23,18,'783552');oval(x+u,y+v-2,22,15,'c34876');oval(x+u,y+v-6,21,12,'fc8aab');oval(x+u,y+v-10,16,8,'ffc1c4')
 for(let i=0;i<15;i++)star(x+u+R(-15,15),y+v+R(-12,2),white,1)}
 for(let i=0;i<36;i++)box(x+R(-36,36),y+R(-8,22),3,2,'ffdbce')
 }else if(n==5){
 for(let j=0;j<9;j++)box(x+R(-40,23),y+R(-21,15),R(6,15),2,'eaffff')
 oval(x,y,19,6,'306c89');box(x-11,y-36,22,37,ink);box(x-9,y-35,18,33,white);box(x-9,y-24,18,11,'f05d5a')
 box(x-14,y-40,28,6,ink);box(x-10,y-53,20,13,ink);box(x-7,y-50,14,10,gold);star(x,y-45,'eaffff',5)
 for(let j=0;j<10;j++)box(x-2-j,y-62+j,5+j*2,1,'cd4151')
 }else if(n==6){
 for(let j=0;j<5;j++){let a=j*T/5;for(let [r,c] of [[4,ink],[2,'fe522b'],[1,'ffdc65']])line(x,y,x+cos(a)*37,y+sin(a)*28,c,r)}
 oval(x,y,21,16,ink);oval(x,y,18,13,'ff652e');oval(x,y,12,9,'ffc147');oval(x,y,7,5,'fffbbf')
 for(let j=0;j<14;j++)dot(x+R(-19,19),y-R(12,49),gold,2)
 }else{
 oval(x,y,36,15,'2e386c');oval(x,y,32,12,'4a9aab')
 for(let j=0;j<8;j++){let a=j*T/8;oval(x+cos(a)*15,y+sin(a)*8,9,5,'76d6ba')}
 for(let j=-2;j<=2;j++){oval(x+j*6,y-6+abs(j)*2,6,10,'d271bb');oval(x+j*6,y-9+abs(j)*2,4,8,'ffaddb')}
 star(x,y-14,white,5)
 for(let j=0;j<9;j++)star(x+R(-31,31),y-R(12,38),aqua,2)
 }
}
}
init(768,64,77)
for(let i=0;i<12;i++){
 let x=32+i*64
 line(x+3,32,x+24,32,ink,3);line(x+3,32,x+24,32,gold,2)
 oval(x+21,32,7,7,ink);oval(x+21,32,6,6,'a279f7');star(x+21,32,ice,4+i%3)
 paw(x+9,32)
}
png('pose3')
// Distinct playable surfaces. Composite along the same grid as the collision layer.
function specialMap(k){
 init(696,576,921+k)
 function ring(x,y,r,c,s=1,h=1){for(let i=0;i<r*7;i++){let a=i*T/(r*7);dot(x+r*cos(a),y+h*r*sin(a),c,s)}}
 function gear(x,y,r){
 for(let i=0;i<12;i++){let a=i*PI/6;line(x+cos(a)*r*.7,y+sin(a)*r*.7,x+r*cos(a),y+r*sin(a),ink,7)}
 for(let [s,c] of [[.94,ink],[.85,'ae6751'],[.78,'68475a'],[.64,'392a45'],[.36,'975850'],[.26,'ffc26a'],[.16,ink]])oval(x,y,round(r*s),round(r*s),c)
 for(let i=0;i<6;i++){let a=i*T/6;line(x+cos(a)*r*.33,y+sin(a)*r*.33,x+r*.78*cos(a),y+r*.78*sin(a),'86515b',4);dot(x+r*.72*cos(a),y+r*.72*sin(a),'ecaa74',2)}
 }
 function gate(x,y){
 for(let i of [-1,1]){box(x+37*i-5,y-50,10,54,ink);box(x+37*i-3,y-49,6,47,'d44b47');box(x+37*i-2,y-45,2,43,'ff914f')
 oval(x+37*i,y,9,4,ink);box(x+25*i,y-43,1,15,ink);oval(x+25*i,y-25,5,8,'8c3345');oval(x+25*i,y-25,4,6,'ffb768')}
 box(x-51,y-48,102,7,ink);box(x-51,y-47,102,3,'ec6245')
 for(let i=-60;i<=60;i++){let q=y-60-round(i*i/450);box(x+i,q,1,9,ink);box(x+i,q+1,1,2,'6b4860');box(x+i,q+6,1,2,'fe874e')}
 box(x-7,y-54,15,18,gold);box(x-6,y-53,13,16,ink);star(x,y-45,gold,4)
 }
 function boat(x,y){
 oval(x,y+5,44,12,'30668d');oval(x,y,41,13,ink);oval(x,y-3,38,10,'c67652');oval(x,y-3,33,7,'69405b')
 box(x-2,y-49,4,47,ink)
 for(let i=0;i<38;i++){box(x+3,y-47+i,2+i*.73,1,i<7?'f67058':'fff1ce');box(x-4-i*.48,y-47+i,1+i*.46,1,'fac26e')}
 }
 function lotus(x,y){
 oval(x,y+8,34,12,'20548a');oval(x,y+6,30,10,'48aca5')
 for(let j of [-2,2,-1,1,0]){let h=abs(j)*4;oval(x+8*j,y+h-8,8,13,'a34398');oval(x+8*j,y+h-10,6,10,'ff90d2');oval(x+8*j,y+h-13,4,6,'ffd0eb')}
 star(x,y+2,gold,6)
 }
 if(k==4||k==5){
 box(0,0,W,H,k==4?'498a97':'245b92')
 for(let i=0;i<5400;i++)box(R(0,W),R(0,H),R(2,25),R(1,4),pick(k==4?['508b93','68b2a7','74c5b8']:['1c5083','347ab1','418fc2']))
 if(k==4)for(let i=0;i<55;i++){let x=R(0,W),y=R(0,H);oval(x,y,8,4,'308574');line(x-6,y,x+2,y,'81d599');if(i%4==0)star(x,y,'ff9fcb',3)}
 }else if(k==6){
 for(let y=0;y<H;y+=2)for(let x=0;x<W;x+=2){let a=sin(x*.032+cos(y*.08))+sin(y*.13+x*.018)+rand()*.4;box(x,y,2,2,a>1.9?'ffd156':a>1.23?'ff8f2e':a>.3?'da4824':a>-.56?'9b3335':'51243d')}
 }else{
 box(0,0,W,H,'211942')
 for(let j=0;j<28;j++)ring(345,280,280+j*6,'39265f',2,.72)
 for(let i=0;i<3100;i++)star(R(0,W),R(0,H),pick(['806ce7','5b478d','ffbbfb']),i%15?0:2)
 }
 let sky=Buffer.from(A)
 if(k==4){
 box(0,0,W,H,'aabb83')
 for(let i=0;i<5900;i++)oval(R(0,W),R(0,H),R(2,10),R(1,4),pick(['93ab7e','bdc987','869d73']))
 for(let j=-45;j<46;j+=13)for(let i=0;i<690;i+=23){
 let y=284+80*sin(i*.013)+j;box(i,y,22,12,'caa982');box(i,y,21,10,'edd2a1')
 }
 for(let i=0;i<1100;i++){let x=R(0,W),y=R(0,H);box(x,y,3,2,'f9afbd');dot(x+2,y,'fff1cf')}
 for(let j=0;j<13;j++){box(271,177+j*17,154,16,'935362');box(273,178+j*17,150,13,'d88c66');box(274,178+j*17,149,2,'ffb880')}
 for(let y of [171,397])for(let i=0;i<13;i++){box(265+13*i,y,14,6,ink);box(265+13*i,y,12,3,'ff6d55')}
 }else if(k==5){
 box(0,0,W,H,'784953')
 for(let y=0;y<H;y+=12)for(let x=-R(0,90);x<W;x+=96){
 box(x,y,95,11,pick(['c88862','d19868','c88e63','c1805c']));box(x,y,94,2,'e6b278')
 for(let j=0;j<3;j++)box(x+R(2,69),y+R(3,9),R(6,22),1,'ae7359');dot(x+3,y+5,ink);dot(x+91,y+5,ink)}
 for(let x of [194,486]){box(x,48,15,480,'5c4050');box(x+2,48,11,480,'9b6556');for(let y=51;y<528;y+=28)dot(x+7,y,gold,2)}
 for(let x of [90,565])for(let y of [197,330])for(let i of [0,1,2]){let X=x+(i%2)*32,Y=y+floor(i/2)*30;box(X,Y,30,28,ink);box(X+2,Y+2,26,24,'a05841');for(let t of [0,1])line(X+4,Y+4+t*18,X+25,Y+22-t*18,'e39e55',2)}
 }else if(k==6){
 box(0,0,W,H,'362e46')
 for(let y=0;y<H;y+=48)for(let x=0;x<W;x+=48){box(x,y,46,46,pick(['625264','6b5565','715666']));box(x,y,45,2,'93726d');for(let a of [3,42])for(let b of [3,42])dot(x+a,y+b,'443647',2)}
 for(let y of [156,408]){box(0,y,W,16,ink);for(let i=0;i<W;i+=23)for(let j=0;j<10;j++)box(i+j,y+3+j,11,1,'d68948')}
 for(let x of [192,493]){box(x,0,16,H,ink);box(x+3,0,10,H,'a66b5c');box(x+5,0,3,H,'d79962');for(let y=0;y<H;y+=49)box(x-1,y,18,7,'443346')}
 gear(348,288,90);gear(450,211,34);gear(246,365,34)
 for(let x of [128,565])gear(x,290,49)
 }else{
 box(0,0,W,H,'564686')
 for(let i=0;i<1600;i++)oval(R(0,W),R(0,H),R(4,17),R(2,7),pick(['5c5197','665699','524584']))
 for(let r of [65,77,147,150,181,217,221,277])ring(348,288,r,'9c8bd3',1,.81)
 for(let j=0;j<12;j++){let a=j*PI/6,x=348+cos(a)*210,y=288+sin(a)*170;line(x,y,348-210*sin(a),288+170*cos(a),'9189c9');star(x,y,'ffe5af',5)}
 for(let j=0;j<7;j++){let a=j*T/7;oval(348+48*cos(a),288+36*sin(a),22,14,'795c9d')}
 ring(348,288,34,'ffbadf',2,.81);star(348,288,white,15)
 for(let i=0;i<500;i++)star(R(0,W),R(0,H),'baa0e1',1)
 }
 for(let j=-2;j<22;j++)for(let i=-2;i<27;i++){
 let x=48+i*24,y=48+j*24
 if(wall(i,j,k)){
 for(let a=0;a<24;a++){let b=((y+a)*W+x)*4;sky.copy(A,b,b,b+96)}
 }}
 for(let j=0;j<20;j++)for(let i=0;i<25;i++)if(!wall(i,j,k)){
 let x=48+i*24,y=48+j*24
 for(let [u,v] of [[-1,0],[1,0],[0,1],[0,-1]])if(wall(i+u,j+v,k)){
 let X=x+(u==1?23:0),Y=y+(v==1?23:0)
 line(X,Y,X+23*abs(v),Y+23*abs(u),ink,4);line(X,Y,X+23*abs(v),Y+23*abs(u),['e7a78a','e6be88','ff9754','89e9ef'][k-4],2)
 }}
 if(k==4){landmark(4,(x,y)=>true);gate(348,199);gate(348,457);pit(518,228,24);crystal(518,230,25)}
 if(k==5){boat(114,109);boat(569,501);boat(559,95);ufo(256,356);flag(430,155,1)}
 if(k==6){for(let x of [75,621])for(let y of [115,461])gear(x,y,34);pit(385,122,28);crystal(385,120,26)}
 if(k==7){for(let j=0;j<6;j++){let a=j*T/6;lotus(348+234*cos(a),288+191*sin(a))}for(let x of [218,478]){pit(x,288,23);crystal(x,288,28)}}
 png('land'+k)
}
for(let n=4;n<=7;n++)specialMap(n)
