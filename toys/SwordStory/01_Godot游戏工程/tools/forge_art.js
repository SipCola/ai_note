// Pixel art shared by the animated Web loader and the native boot image.
function forgeArt(ctx){
  const theme={sky:'#252554',spark:'#ffb148'}
  const dark='#17162b',sun='#ffda82',shine='#fff7c3'
  let seed,W,H,t
  function rnd(){seed=seed*16807%2147483647;return seed/2147483647}
  const ri=n=>Math.floor(rnd()*n)
  function px(x,y,w,h,c){ctx.fillStyle=c;ctx.fillRect(Math.round(x),Math.round(y),Math.round(w),Math.round(h))}
  function oval(x,y,w,h,c){
    for(let j=-h;j<=h;j++){
      const r=Math.round(w*Math.sqrt(1-(j/(h+.35))**2))
      px(x-r,y+j,2*r+1,1,c)
    }
  }
  function grad(y,h,stops){
    const g=ctx.createLinearGradient(0,y,0,y+h)
    for(const [n,c] of stops)g.addColorStop(n,c)
    px(0,y,W,h,g)
  }
  function glow(x,y,r,color){
    const g=ctx.createRadialGradient(x,y,0,x,y,r)
    g.addColorStop(0,color);g.addColorStop(1,'transparent')
    px(x-r,y-r,r*2,r*2,g)
  }
  function twinkle(x,y,r,c){px(x-r,y,2*r+1,1,c);px(x,y-r,1,r*2+1,c);px(x,y,1,1,shine)}
  function roof(x,y,w,h,c){
    for(let i=0;i<h;i++){
      const r=1+Math.round(i*w/h)
      px(x-r-1,y+i,2*r+3,2,dark)
      px(x-r,y+i,2*r+1,1,c)
      px(x,y+i,r+1,1,'#642e43')
      px(x-r,y+i,2,1,'#ffb35c')
    }
  }
  function pine(x,y,h,c,l){
    px(x-1,y-h,2,h,c)
    for(let i=0;i<h-2;i++){
      const w=Math.floor(i*.21)+(i%5>2?1:0)
      px(x-w,y-h+i,w*2+1,1,c)
      if(i%5>1)px(x-w,y-h+i,Math.ceil(w*.54),1,l)
    }
  }
  function peaks(hor,height,c,light,phase){
    for(let x=0;x<W;x++){
      const k=(x+phase)/height,dist=Math.abs(k%2.75-1.36)
      const y=hor-(height*Math.max(0,1-dist*.88))+Math.sin(k*6)*1.4+ri(2)
      px(x,y,1,hor-y+4,c)
      if(k%2.75<1.36)px(x,y,1,Math.max(1,(hor-y)*(.58+.31*Math.cos(k*13))),light)
    }
  }
  function cloud(x,y,s,bright,shade){
    px(x-s,y,2*s,2,shade)
    for(let i=0;i<7;i++){
      const a=x-s*.8+i*s*.24,b=2+Math.round(Math.sin(i*.53)*s*.22)+ri(3)
      px(a,y-b,s*.34,b,shade);px(a,y-b,s*.34,1,bright)
    }
    px(x-s-4,y+3,s*.63,1,bright)
  }
  function chain(x,len){
    for(let j=0;j<len;j+=6){
      px(x-2,j,5,5,dark);px(x-1,j+1,3,3,'#53506a');px(x,j+1,1,3,dark);px(x-1,j+4,3,3,dark)
    }
  }
  function lantern(x,y){
    chain(x,y-6)
    px(x-5,y-7,11,15,dark);px(x-7,y-5,15,2,dark)
    px(x-4,y-3,9,8,'#dd4b2a');px(x-3,y-2,7,6,theme.spark);px(x-1,y-2,3,5,shine)
    px(x-5,y+5,11,1,'#a45035');px(x-1,y+8,3,3,'#c6402b')
    glow(x,y,19+Math.sin(t*3)*2,'#ff9a424f')
  }
  function village(mid,base){
    for(let i=0;i<Math.ceil(W/10)+3;i++){
      const x=i*11-8,y=base+ri(6),h=7+ri(11)
      px(x-6,y-h,13,h+4,'#432c4c');px(x-5,y-h,6,h,'#925060')
      px(x-4,y-h+3,2,3,'#ffbf6c');px(x+2,y-h+3,1,3,sun)
      roof(x,y-h-4,8,5,'#ae4e4a')
    }
    const x=mid+30,y=base-22
    px(x-6,y,13,22,'#312443');px(x-5,y,5,22,'#94505b')
    px(x-4,y+3,2,5,sun);px(x+2,y+3,1,5,theme.spark)
    roof(x,y-13,8,14,'#bd5341')
    px(x,y-18,1,6,dark);px(x+1,y-17,5,3,'#ab2b37')
  }
  function smithy(x,y){
    for(let j=0;j<10;j++){
      for(let i=0;i<5;i++){
        const a=x-22+i*11-(j%2)*5,b=y-46+j*6
        if(a>x+16)continue
        px(a,b,11,6,'#21192e');px(a,b,10,5,['#442639','#663443','#482a3b','#573243'][ri(4)])
        px(a,b,10,1,'#884450');px(a,b,1,2,'#c35b42')
      }
    }
    for(let j=0;j<=21;j++){
      const a=Math.min(15,6+Math.round(Math.sqrt(j)*3))
      px(x-a-3,y-20+j,a*2+7,1,'#a54431')
      px(x-a-1,y-19+j,a*2+3,1,'#331829')
      px(x-a,y-17+j,a*2+1,1,'#761d26')
    }
    for(let i=0;i<13;i++){
      const h=5+Math.round((Math.sin(t*5+i*7)+1)*3+(i%4===0?4:0))
      const a=x+i*2-13
      for(let j=0;j<h;j++)px(a+Math.sin(t*4+i+j*.6),y-j,j<h*.7?4:2,1,j<h*.32?shine:j<h*.72?'#ffb430':'#fb452b')
    }
    px(x-26,y+1,54,7,dark);px(x-26,y+1,54,2,'#da5b31');px(x-22,y+1,42,1,sun)
    glow(x,y-6,37+2*Math.sin(5*t),'#ff73186e')
  }
  function anvil(x,y){
    const a=(u,v,w,h,c)=>px(x+u,y+v,w,h,c)
    a(-25,23,50,24,'#27182a');a(-22,24,43,23,'#532937')
    for(let j=0;j<12;j++)a(-20+3.7*j,25,1+ri(2),10+ri(12),j%3===0?'#a44c33':'#331b2a')
    for(const y0 of [26,36]){
      a(-24,y0,48,4,'#1c182b');a(-23,y0,46,1,'#675069')
      for(let j=-18;j<22;j+=12)a(j,y0+1,2,1,'#be7952')
    }
    a(-29,21,58,4,dark);a(-28,21,56,1,'#f49d54');a(-22,22,44,1,'#bc5840')
    for(let j=0;j<14;j++){
      const w=10+Math.round((j-6)**2*.19)
      a(-w-2,j+6,2*w+4,2,dark);a(-w,j+6,2*w,1,'#3b3350');a(-w,j+6,3,1,'#ad5445')
      a(-w+3,j+6,w-5,1,'#6b5667');a(w-3,j+6,3,1,'#65506a')
    }
    a(-23,17,46,5,dark);a(-21,17,42,2,'#7e6070');a(-20,17,18,1,'#ea9060')
    for(let j=0;j<10;j++){
      const left=-39+Math.floor(j*1.5),right=j<7?29:20
      a(left,j,right-left+1,2,dark)
      a(left+2,j,right-left-3,1,j<3?'#ad95a0':j<6?'#615774':'#302f49')
      if(j<7)a(left+2,j,10,1,j===0?shine:'#d77c61')
    }
    a(-20,-2,51,6,dark);a(-19,-2,49,3,'#e6b992');a(-18,0,48,2,'#82748b')
    a(-17,-2,34,1,shine);a(-10,-1,21,1,'#ffab44');a(20,3,2,3,'#d99973')
    a(-3,5,7,5,'#231d32');a(-2,6,5,2,'#de7040');a(0,7,1,3,sun)
    glow(x,y-1,29,'#ff6f2f66')
  }
  function blade(x,y,size){
    const a=(u,v,w,h,c)=>px(x+u,y+v,w,h,c)
    const k=size-28
    a(-6,-k,13,k-2,dark);a(-5,-k,11,k-2,'#5096bc');a(-5,-k,5,k-2,'#bdedee')
    a(-5,-k,2,k-2,'#fffae9');a(0,-k,1,k-2,'#eaffff');a(4,-k,2,k-2,'#234a76')
    for(let i=0;i<k-3;i++){
      const y0=-k+i
      if(i<(k*.48))a(-2,y0,2,1,'#5292b8')
      if(i<7)a(-4,y0,9,1,'#36658a')
      if(i>k-18){
        ctx.globalAlpha=(18-k+i)/16
        a(-5,y0,11,1,'#ff742d');a(-4,y0,5,1,shine);ctx.globalAlpha=1
      }
      const shift=(i+Math.floor(t*16))%(k+32)
      if(shift<6){a(-4,y0,3,1,'#ffffff');a(1,y0-1,3,1,'#a7f7ff')}
    }
    a(-4,-k-23,9,23,dark);a(-2,-k-21,5,21,'#842f36')
    for(let i=0;i<4;i++){a(-2,-k-18+i*4,5,1,theme.spark);a(-2,-k-17+i*4,1,1,'#ffce77')}
    oval(x,y-k-23,5,5,dark);oval(x,y-k-23,4,4,theme.spark);oval(x,y-k-23,2,3,'#af273b')
    a(-1,-k-25,2,2,shine)
    for(let i=0;i<21;i++){
      const dy=-k+Math.round(i<13?0:(i-13)*.55)
      for(const side of [1,-1]){
        const u=i*side
        a(u,dy-3,1,8,dark);a(u,dy-2,1,6,'#a2472d');a(u,dy-2,1,3,sun);a(u,dy-2,1,1,shine)
      }
    }
    for(let j=-8;j<9;j++){
      const w=8-Math.abs(j)
      a(-w,-k+j,2*w+1,1,dark)
      if(w>=1)a(1-w,-k+j,w*2-1,1,j<=0?sun:'#d47b32')
      if(w>=4)a(3-w,-k+j,w*2-5,1,j<0?'#ff6753':'#ca2d3b')
    }
    a(-2,-k-2,2,2,shine)
    twinkle(x-5,y-k+10,Math.sin(t*3)>0?3:1,shine)
  }
  return function opening(width,height,seconds){
    W=width;H=height;t=seconds;seed=14377
    const x=Math.floor(W*.5),y=Math.floor(H*.699), h=y-26, inset=Math.round(W*.1)
    grad(0,H,[[0,'#14152c'],[.23,theme.sky],[.39,'#715082'],[.48,'#dc6a63'],[.58,'#ffbf65'],[.68,'#ffede1'],[1,dark]])
    for(let i=0;i<95;i++){
      const a=ri(W),b=ri(H*.46)
      px(a,b,1,1,'#edc6b1');if(i%13===1&&Math.sin(t*2+i)>.35)twinkle(a,b,1,sun)
    }
    const sy=Math.round(H*.504),sx=Math.round(x+W*.182)
    glow(sx,sy,40,'#ffb062ac');oval(sx,sy,13,13,'#fff6b6')
    for(let i=0;i<8;i++)cloud(ri(W)+2*Math.sin(t*.2+i),Math.round(sy-H*.124)+ri(35),7+ri(14),'#ed9480','#a25a70')
    peaks(h,Math.round(H*.136),'#624566','#b25f72',4)
    peaks(h+4,Math.round(H*.085),'#483657','#80536b',20)
    village(x,h+10)
    for(let i=0;i<25;i++)pine(ri(W),h+19,11+ri(14),'#28243e','#41354c')
    px(0,h+13,W,H,dark)
    for(let j=0;j<8;j++){
      const b=h+14+j*7
      px(0,b,W,6,j%2?'#4c293a':'#442538')
      for(let i=0;i<16;i++)px(ri(W),b+ri(5),ri(14)+1,1,i%2?'#6e3440':'#2d2032')
    }
    for(const side of [0,1]){
      ctx.save()
      if(side){ctx.translate(W,0);ctx.scale(-1,1)}
      px(0,0,inset,H,dark);px(inset-9,0,8,y,'#45263c');px(inset-3,0,2,y,'#8c4d45')
      for(let j=0;j<7;j++){px(inset-10,12+j*26,12,6,dark);px(inset-2,13+j*26,2,1,'#bd7562')}
      for(let i=0;i<40;i++){px(inset+i,0,1,Math.max(0,35-i),dark);px(inset+i,35-i,1,2,'#704052')}
      px(0,0,x,10,dark)
      if(W>230)lantern(inset+19,Math.floor(H*.32))
      else if(side)lantern(inset+8,Math.floor(H*.36))
      else chain(inset+7,Math.floor(H*.33))
      ctx.restore()
    }
    smithy(Math.round(x*.31),y+4)
    const u=W-inset-13
    px(u-12,y-23,38,28,dark);px(u-11,y-22,35,3,'#834440')
    for(let i=0;i<4;i++){
      const b=u-7+i*7
      px(b,y-22,2,17,'#b46a4a');px(b-1,y-18,4,6,'#63617b');px(b-1,y-18,1,5,'#ddab86')
    }
    px(u-15,y+1,44,6,'#924734');px(u-15,y+1,44,2,'#db7a49');px(u-15,y+6,44,30,dark)
    oval(x,y+25,46,5,'#23192d')
    anvil(x,y)
    blade(x,y,Math.max(58,Math.round(H*.379)))
    for(let j=0;j<66;j++){
      const d=(ri(64)+t*(7+ri(8)))%64
      const a=(j%3?x:x*.31)+ri(48)-24+Math.sin(j+t*2)*4
      ctx.globalAlpha=(1-d/64)*.9;px(a,y+3-d,1,j%4===0?2:1,j%2?theme.spark:shine);ctx.globalAlpha=1
    }
    grad(H*.748,H*.26,[[0,'#140f2300'],[.47,'#151226ee'],[1,'#120e20']])

  }
}
if(typeof module!=='undefined')module.exports=forgeArt
