// Run node source_art/wardrobe.cjs from the project root with @napi-rs/canvas.
// One unfiltered sheet. Columns: run cycle, blink, cast, idle tail. Each pair of rows is cat, dog.
const {createCanvas}=require('@napi-rs/canvas'), fs=require('fs')
const atlas=createCanvas(280,560), ink=atlas.getContext('2d')
const trims=[
 ['349881','163f4b','83f2bd','ffe58b'],['d84852','5d293d','ff9069','ffe28c'],
 ['be6943','33314a','ffb648','b0edfb'],['8958ce','342457','d1a5ff','ffe084'],
 ['1979ad','153251','53edfa','fff178'],['47bfb3','1a596a','aaffea','ffda7c'],
 ['358da5','233659','85f4ef','ffcc54']
]
function sprite(role,dog,fr){
 const [b,d,a,j]=trims[role], cat=!dog
 const P={x:'2a1c32',k:'46253a',t:cat?'f89c41':'cc7440',s:cat?'d56031':'944632',
 l:cat?'ffd071':'f4a45c',h:'ffebaa',w:'fff6df',W:'fffefa',c:'efc08f',m:'ffcdbc',p:'ff8387',r:'c73f5d',q:'716181',
 b,d,a,j,g:'ffd260',e:'995633',u:'5b6891',v:'aecad8',z:cat?'317678':'90523f',y:cat?'80e2cb':'ffbc65'}
 const p=Array.from({length:40},()=>Array(40).fill('.'))
 function dot(x,y,c){if(y>=0&&x>=0&&x<40&&y<40&&c!='.')p[y][x]=c}
 function box(x,y,w,h,c){for(let r=y;r<y+h;r++)for(let i=x;i<x+w;i++)dot(i,r,c)}
 function stamp(x,y,arr,fl=false){arr.forEach((r,v)=>[...r].forEach((c,u)=>dot(x+(fl?r.length-1-u:u),y+v,c)))}
 function line(x,y,X,Y,c,w=1){let n=Math.max(Math.abs(X-x),Math.abs(Y-y),1);for(let i=0;i<=n;i++)box(Math.round(x+(X-x)*i/n),Math.round(y+(Y-y)*i/n),w,w,c)}
 const bob=Number(fr===1||fr===3), tilt=fr==5?-1:0, sway=[0,-1,-2,-1,0,1,2][fr], head=bob+tilt
 // Tails are behind the coat. The dog curls its tail up, the tabby flashes a cream tip.
 if(dog) stamp(1,26+sway,['...cc....','..cwwcc..','.cwwwwtc.','cwcttsttc','cws..sttc','cwc..sttt','cwwctttss','.cwtttss.','..ccss...'])
 else stamp(1,23+sway,['.ww...','wwww..','wccw..','.ttt..','.sst..','.ttt..','..tts.','..sttt','...stt'])
 line(6,31+sway,12,32,'s',3);line(5,30+sway,11,31,'t',2)
 const cape=role==1||role==5||role==0
 if(cape){stamp(4,24+bob,['......bbbbb','....baaaaab','..aaabbbbbd','abbbbddddd.','.ddd..dd...']);line(8,29+bob,16,26+bob,'j')}
 for(let side of [0,1]){
  let x=side?21:12, off=fr==1&&!side||fr==3&&side?-2:0
  stamp(x,33+off,['dttttd.','sttttts','scwwwcc','cwwwwww','.cwccw.'],side)
 }
 stamp(10,24+bob,['....dddddddddddd....','..dbbbbbbbbbbbbbbd..','.dbbbbbbbbbbbbbbbbd.','dbbaaaaaaaaaaaaaabbd','dbadbbwwwwwwwwbbdabd','ddbdbaawwwwwwaabdbdd','.dddbbbaaaabbbbbbdd.','...ddbbbbbbbbbbdd...','...dddbbbbbbbbddd...','...dddddddddddddd...','....abddddddddba....'])
 if(role==5){
  stamp(9,26+bob,['.wcwaawwwwwwwwwwaawcw.','cwwwwaawwwwwwwwaawwwwc','cwwwcwaawwwwwwaawcwwwc','cwwcwbbbaawwaabbbw cwwc'.replace(' ',''),'cwccwaabbaaaabb aawccwc'.replace(' ',''),'.ccwwwwaabbbbaawwwwcc.','..cwwwggggjjggggwwwc..','...cwcaawwaawwaacwc...','....caawwwaawwwaac....'])
  stamp(29,25+head,['..ww.....','..aaw...a','...aawwwa','....waaa.'])
 }else if(role==2){
  line(25,27+bob,15,33+bob,'d',3)
  for(let n=0;n<3;n++)line(23-3*n,29+2*n+bob,24-3*n,30+2*n+bob,'g')
  stamp(24,32+bob,['kkkk','kjjk','keek'])
 }else if(role==1){
  for(let x of [9,26])stamp(x,27+bob,['dgggd','ggwgg','duuud','divid'.replaceAll('i','u'),'dgggd','ddddd'])
  box(14,32+bob,12,2,'d');box(18,32+bob,4,2,'g')
 }else if(role==4){
  stamp(14,27+bob,['aaddddddddaa','daaaaddaaaad','dddajjjjaddd','dddgwwgddddd','ddajggajdddd','ddggddggdddd','daaddddddaad'])
 }else if(role==3){
  for(let x of [12,22])stamp(x,27+bob,['aaabba','baabba','dbbbaa','dbbbba','dbbjba','ddbbba','dddbaa'],x==22)
  stamp(17,26+bob,['..jj..','.jwwj.','jwaawj','.jbbj.','..jj..'])
 }else stamp(12,26+bob,['aabbbbbbbbbbbbaa','bbbaaabbbbaaabbb','ddbbbggggggbbbdd','..ddbbgwwgbbdd..','....ddbg gbdd....'.replace(' ',''),'.....ddbbdd.....'])
 for(let side of [0,1]){
  const x=side?26:9, swing=(fr===1&&side||fr===3&&!side)?-1:0
  stamp(x,29+bob+swing+(fr==5?-2:0),['.bbb.','daaad','djjjd','cwwwc','wwwww','.cwc.'],side)
 }
 // Round double-cheek face, a pale muzzle breaks the coloured mask.
 const widths=[5,8,10,11,12,13,13,14,14,14,14,14,15,15,15,14,14,13,11,9,6]
 widths.forEach((r,i)=>{
   let y=i+6+head
   box(20-r,y,2*r,1,i<3?'l':i>17?'c':'t')
   if(i>=3&&i<14) for(let x of [20-r,19+r])dot(x,y,i<10?'l':'s')
   if(i>10) {
     let w=[3,4,5,7,11,13,13,11,9,6][i-11]
     box(20-w,y,w*2,1,i>19?'c':'w')
   }
 })
 if(cat){
  for(let side=0;side<2;side++){
   stamp(side?24:6,2+head,['..ss......','.slls.....','.llltss...','.lhhltts..','llpphltts.','ltppphltts','ltpmpphttl','ltmppttttt','ltpplttttt','ltpltttttt','tttttttttt'],!!side)
   stamp(side?30:5,16+head,['.ssss','..stt','.tttt','ssstt','ttttt','.cwww'],!side)
  }
  stamp(15,8+head,['ss..ss..ss','.s..ss..s.','.s..ss..s.','....ss....','.....s....'])
 }else{
  stamp(17,8+head,['..ll..','..ww..','..ww..','.wwww.','.wwww.','.wwww.','.wwww.','.wwww.','.wwww.','wwwwww','wwwwww'])
  for(let side of [0,1]){
   let y=8+head+(side&&fr==6?1:0)
   stamp(side?30:0,y,['.....sss..','....stttss','...stlltts','..stltttts','..sttttssk','.stttttssk','.stttttsk.','stttttssk.','stttttssk.','stttttssk.','stttttssk.','sttttssk..','sstttssk..','.sssssk...','..sssk....','...kk.....'],!!side)
   box(side?24:12,12+head,4,2,'h')
  }
 }
 for(let side of [0,1]){
  const x=side?23:11,y=14+head
  stamp(x-1,y+6,['.mppppm.','..mppm..'])
  box(side?28:9,y+6,2,1,'m')
  if(fr==4)stamp(x,y+1,['..xx..','.xxxx.','xx..xx','x....x'])
  else{
   stamp(x,y,['.xxxx.','xWWxxx','xWWxxx','xxxxWx','xzzzxx','.zyyx.'])
   if(fr==5){dot(x+(side?0:5),y,'t');box(x+(side?0:4),y+1,2,1,'k')}
  }
 }
 if(cat){
  stamp(16,19+head,['...pp...','...kk...','...kk...','.kk..kk.','..kppk..','...rr...'])
  for(let i of [0,1]){line(4,21+3*i+head,8,21+i+head,'k');line(35,21+3*i+head,31,21+i+head,'k')}
 }else stamp(15,18+head,['...xxxx...','..xqxxxx..','..xxxxxx..','...xxxx...','..k.kk.k..','...krrk...','...rpp r...'.replace(' ',''),'....pp....'])
 // Each headpiece follows the ear silhouette. Only the crown and temples are covered.
 function cap(x,y,rows){stamp(x,y+head,rows)}
 if(role==0){
  cap(8,3,['........bbbbbbb.........','.....bbbaaaaaabb........','...bbbaabbbbbbbbb.......','..bbaabbbbbbbbbbbbb.....','.baabbbbbbbbbbbbbbbb....','.dbbbbbbbbbbbbbbbbbbb...','dbddddddddddddddddddbbb.','daaaaaaaaggggaaaaaaaabd.','dgggggggggwwggggggggggd.','........ddggdd..........'])
  cap(dog?7:5,1,['..ww....','..aww...','...aww..','.aa.aaw.','..aaaaa.','....baaa','.....baj','......gj'])
 }else if(role==1){
  cap(8,7,['....bbbbbbbbbbbb....','..bbaaaaaaaaaaaabb..','bbbaabbbggggbbbaabbb','bbbdbbbgjwwjgbbbdbbb','ddddbbbdgjjgdbbbdddd','........dggd........'])
  cap(4,6,['bb....','aab.bb','.aabbb','..gbb.','.bab..','.bbab.','..bbab','...bb.'])
 }else if(role==2){
  cap(6,2,['.........ddddddddd..........','.......dduuuuuuuudd.........','.......duvvuuuuuuudd........','......duuuduudddddddd.......','......duudddddddddddd.......','.....dbbbbbbbbbbbbbbbd......','.....baaaaaaggggaaaaaab.....','..dddddddddgwwwwgddddddddd..','ddduuuuuuuudgjjgduuuuuuuuddd','.ddddddddddddggdddddddddddd.'])
  cap(8,7,['.jjj.','jddaj','jvvaj','.jjj.'])
 }else if(role==3){
  cap(6,0,['.............ddddd..........','............dbbbaaadd.......','...........dbaaaabbdjd......','..........dbaaabddd.jjj.....','.........dbaabbbbd...j......','........daabbbbbbbd.........','.......dbbbbbbbbbbdd........','......daabbbbbbbbbbbd.......','.....daaaaajjjjjjaaaad......','..ddddddddjjjwwjjjdddddddd..','ddbbbbbbbddajwwjaddbbbbbbbdd','.dddddddddddaajaddddddddddd.'])
 }else if(role==4){
  cap(6,3,['....jjj..............jjj....','....jwj..............jwj....','.....aab............baa.....','.....baa............aab.....','....dddddddddddddddddddd....','..dbbbaaaaabddddbaaaaabbdd..','.dbbadwwwaabd..dbwwwaadbbbd.','dbbbdwwaaabdggddwwaaabdbbbbd','dbbbdaaabbd....daaabbbdbbbbd','....dddddd......dddddd......'])
 }else if(role==5){
  cap(10,0,['.........gg.........','.......gjwwjg.......','.....gggjwwjggg.....','......gaawwaag......','.....dwwaaaawwd.....','...dwwwwgwwgwwwwd...','..wwwccaajjaaaccww..','.wwcccaagwwgaacccww.','wwcaabbddggddbbaacww','wcaab....gg....baacw','abb..............bba'])
  cap(10,8,['.gg....','gwag...','.gg....','..a....','..w....','..g....'])
 }
 if(cat)cap(role===2?24:26,role===2?7:8,['..pp..','.pwwp.','pwjgwp','pwggwp','.pwwp.','..pp..'])
 else cap(role===2?27:28,role===4?10:9,['.gg..','gwjg.','.gg..','..a..','..w..'])
 // Join the silhouette with one ink contour rather than tracing every interior pixel.
 const ox=fr*40,oy=(role*2+dog)*40
 for(let y=0;y<40;y++)for(let x=0;x<40;x++){
  let c=p[y][x];if(c=='.'&&[[0,1],[1,0],[0,-1],[-1,0]].some(([i,j])=>(p[y+j]?.[x+i]||'.')!=='.')) c='x'
  if(c!='.'){if(!P[c])throw new Error(c);ink.fillStyle='#'+P[c];ink.fillRect(ox+x,oy+y,1,1)}
 }
}
for(let r=0;r<7;r++)for(let dog of [0,1])for(let f=0;f<7;f++)sprite(r,dog,f)
fs.writeFileSync('art/wardrobe.png',atlas.toBuffer('image/png'))
