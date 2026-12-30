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
init(480,270,730)
function mix(a,b,t){return [0,2,4].map(i=>round(parseInt(a.slice(i,i+2),16)*(1-t)+parseInt(b.slice(i,i+2),16)*t).toString(16).padStart(2,'0')).join('')}
for(let y=0;y<H;y+=2)box(0,y,W,2,y<94?mix('161739','9561a4',y/94):mix('9561a4','ffac66',min(1,(y-94)/64)))
for(let i=0;i<220;i++){let x=R(0,479),y=R(0,103);if(i%15)dot(x,y,pick(['fbc4bc','e285bc','959beb']));else star(x,y,white,2)}
for(let r=57;r>=47;r-=5)oval(362,87,r,r,['ffdb89','e995a1','bd75a1'][(r-47)/5])
for(let j=0;j<20;j++)oval(R(331,391),R(60,110),R(1,4),R(1,3),'ffca81')
for(let i=0;i<27;i++){
 let x=R(0,480),y=R(47,145)
 for(let j=0;j<5;j++){let w=R(8,29),a=x+R(-31,31);oval(a,y,w,3,'bd6ba2');oval(a,y+1,w,2,'ed8d9f');box(a-w,y+3,2*w,1,'ffb487')}}
for(let k=0;k<3;k++)for(let x=0;x<480;x+=2){
 let y=149+12*k+sin(x/33+k)*13+sin(x/13)*5+sin(x/7)*4
 box(x,y,2,95,['945886','6e487c','433366'][k])}
function fort(x,y,col){
 for(let i=0;i<6;i++){
 let a=x+i*11,b=y-R(1,13)
 box(a,b,10,47,'382c55');box(a+1,b,3,46,'614067')
 for(let l=0;l<11;l++)box(a+5-l*.58,b-10+l,1+l*1.2,1,col)
 for(let j=1;j<4;j++)box(a+5,b+7*j,2,3,pick([gold,'744660']))}
 box(x+39,y-42,1,34,ink);box(x+40,y-42,15,7,col)
}
fort(192,145,'ff7979');fort(425,135,'6bcccd')
for(let i=0;i<900;i++){let x=R(0,W),y=R(177,225);box(x,y,R(2,16),2,pick(['533e77','815580','cc777e','f59d80']))}
for(let x=0;x<W;x+=8){
 let y=178+34*sin((x-214)*.012)
 for(let j=0;j<7;j++)box(x-j,y+j*4,2*j+2,17,'27264d')}
for(let x=0;x<W;x++){
 let y=214+6*sin(x*.032)+2*cos(x*.1)
 box(x,y,1,66,'201c3b');box(x,y,1,9,'40376a');box(x,y,1,3,'756194')}
for(let i=0;i<800;i++){let x=R(0,480),y=R(222,269);box(x,y,R(1,5),1,pick(['2d2648','393055','4b335c']))}
for(let j=0;j<220;j++){
 let x=R(0,480),y=R(219,269)
 if(x>239&&x<428&&y<243)continue
 line(x,y,x-2,y-4,'327177');line(x,y,x+2,y-3,'549792')
 if(j%3==0)star(x,y-5,pick([white,pink,gold]),1)}
for(let x of [244,434]){
 box(x-2,178,5,42,ink);box(x-1,178,1,42,'c37767')
 box(x-3,174,16,4,ink);line(x+10,176,x+10,184,ink)
 oval(x+10,190,6,8,ink);oval(x+10,190,5,7,'ff864a');oval(x+10,190,3,5,white)}
for(let i=0;i<96;i++)box(350+R(-31,31),225+R(-5,7),R(2,10),2,pick(['744461','905263','633f5a']))
for(let d of [-1,1]){line(349-10*d,226,349+10*d,221,ink,3);line(349-10*d,225,349+10*d,220,'c9774b',2)}
png('camp')
