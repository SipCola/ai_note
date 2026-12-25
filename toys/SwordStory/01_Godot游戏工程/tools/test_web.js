// Run against the exported game with Playwright and an isolated in-memory Toy SDK.
const {chromium}=require('playwright')
const path=require('node:path')
const assert=require('node:assert/strict')
const fs=require('node:fs')
async function run(){
 const browser=await chromium.launch({channel:process.env.SWORD_BROWSER||'chrome',headless:true,args:['--enable-unsafe-swiftshader']})
 try{
 const page=await browser.newPage({viewport:{width:420,height:820}})
 page.setDefaultTimeout(15000)
 const errors=[]
 const capture=async name=>{
   if(process.env.SWORD_QA)await page.screenshot({path:path.join(process.env.SWORD_QA,name+'.png')})
 }
 page.on('requestfailed',r=>console.log('request failed',r.url().slice(0,140),r.failure()))
 page.on('pageerror',e=>errors.push(e.message))
 page.on('console',m=>{if(m.type()==='error'){console.log(m.text().slice(0,200),m.location());errors.push(m.text())}})
 const server=require('node:http').createServer((req,res)=>{
   const name=path.basename(req.url.split('?')[0])
   const file=path.resolve('web',name)
   if(!name || name.startsWith('.')||!fs.existsSync(file)){res.writeHead(404);res.end();return}
   res.setHeader('Content-Type',({'.js':'application/javascript','.html':'text/html','.css':'text/css','.wasm':'application/wasm','.png':'image/png'})[path.extname(name)]||'application/octet-stream')
   fs.createReadStream(file).pipe(res)
 })
 await new Promise(r=>server.listen(0,'127.0.0.1',r))
 server.unref()
 await page.route('**/*',r=>{
   const u=new URL(r.request().url())
   if(u.host==='s1.hdslb.com')return r.fulfill({body:'',contentType:'application/javascript'})
   if(u.hostname!=='127.0.0.1')return r.abort()
   return r.continue()
 })
 await page.addInitScript(()=>{
   const data=JSON.parse(sessionStorage.getItem('mockCloud')||'{}')
   window.toy={
    isSupport:async()=>true,
    getUserProfile:async()=>({toyOpenId:'mock',nickname:'锻造师'}),
    onContainerChange:f=>{window.emitArea=f;f({safeArea:{top:56,bottom:20},viewport:{width:420,height:820}})},
    getCloudStorage:async()=>{if(window.offline||sessionStorage.getItem('offline'))throw Error('模拟断线');return {...data}},
    setCloudStorage:async values=>{Object.assign(data,values);sessionStorage.setItem('mockCloud',JSON.stringify(data))},
    removeCloudStorage:async keys=>keys.forEach(k=>delete data[k]),
    getAuthorRelation:async()=>({status:'ok',data:{isFollowing:!!window.follow,isCharging:true}}),
    navigate:async req=>{window.target=req;window.follow=true},
    getAuthorProfile:async()=>({data:{nickname:'主播'}}),
    getAuthorVideoRange:async()=>({items:[{bvid:'BV1',title:'测试视频'},{bvid:'BV2',title:'无关视频'}]}),
    getAuthorVideos:async()=>({status:'ok',data:[{bvid:'BV1',desc:'【SwordStory】'},{bvid:'BV2',desc:''}]}),
    getVideoUserActions:async()=>({items:[{status:'ok',bvid:'BV1',liked:true,coinCount:1,favorited:true}]}),
    share:async()=>{},
    getMyRank:async()=>({ranked:true,rank:1}),
    getRankInfo:async()=>({total:1,list:[{rank:1,nickname:'榜首',score:100}]}),
    submitScore:async()=>100
   }
 })
 let release
 const downloading=new Promise(r=>release=r)
 await page.route('**/*.pck',async r=>{await downloading;await r.continue()})
 await page.goto('http://127.0.0.1:'+server.address().port+'/index.html',{waitUntil:'domcontentloaded'})
 await page.locator('#ss-opening .ss-title').waitFor()
 await capture('opening')
 release()
 const click=t=>page.getByText(t,{exact:true}).first().click()
 const loaded=n=>page.waitForFunction(slot=>window.Sword?.status.startsWith('0'+slot+' · 已同步'),n)
 await loaded(1)
 await capture('portrait')
 assert.equal(await page.locator('#ss-opening').count(),0)
 assert.equal(await page.locator('.ssBox').isVisible(),false)
 assert.deepEqual(await page.evaluate(()=>JSON.parse(Sword.insets)),[8/420,64/820,8/420,28/820])
 await page.setViewportSize({width:820,height:420})
 await page.evaluate(()=>emitArea({safeArea:{top:32,bottom:0,right:16},viewport:{width:820,height:420}}))
 assert.equal(await page.evaluate(()=>JSON.parse(Sword.insets)[1]),40/420)
 await capture('landscape')
 await page.setViewportSize({width:420,height:820})
 await page.evaluate(()=>emitArea({safeArea:{top:56,bottom:20},viewport:{width:420,height:820}}))
 await page.evaluate(()=>Sword.open('福利'))
 await click('去关注')
 assert.deepEqual(await page.evaluate(()=>window.target),{type:'space',id:'317332005'})
 await click('重新检测')
 await page.getByText('一键领取全部 · 存档 01').waitFor()
 await click('分享')
 await page.locator('.ssRow').filter({hasText:'每日分享 · 1 颗'}).getByText('领取',{exact:true}).waitFor()
 page.on('dialog',()=>{throw Error('Game must use embedded confirmations')})
 await click('一键领取全部 · 存档 01')
 await click('确认领取')
 await page.getByText('已到账 · 贤者之石 ×14').waitFor()
 assert.equal(await page.getByText('已领取',{exact:true}).count(),4)
 await click('关闭')
 await page.evaluate(()=>Sword.open('天榜'))
 await page.getByText('榜首').waitFor()
 await click('关闭')
 await page.evaluate(()=>Sword.switchSlots())
 const bounds=await page.locator('.ssBox').boundingBox()
 assert(bounds.y>=64&&bounds.y+bounds.height<=792)
 await capture('slots')
 await click('新增存档 02')
 await loaded(2)
 await page.evaluate(()=>Sword.open('福利'))
 await page.getByText('已领取').first().waitFor()
 assert.equal(await page.getByText('已领取').count(),4)
 await click('关闭')
 await page.reload()
 await loaded(2)
 await page.evaluate(()=>Sword.switchSlots())
 await click('切换到存档 01')
 await loaded(1)
 await page.evaluate(()=>Sword.switchSlots())
 const second=page.locator('.ssBody section').nth(1)
 await second.getByText('管理与备份').click()
 await second.getByText('删除存档 02').click()
 await click('继续删除')
 await click('确认删除')
 await page.getByText('新增存档 02').waitFor()
 await click('新增存档 02')
 await loaded(2)
 // A second device edits 02 after this tab has made a local, unsynced change.
 const conflict=await page.evaluate(async()=>{
   Sword.open('存档')
   const prefix='smith-'+await SwordStore.digest('mock')
   const {slots}=await SwordStore.decode(await toy.getCloudStorage())
   Sword.save(JSON.stringify(slots[1]))
   const local=JSON.parse(localStorage.getItem(prefix+'-2'))[0]
   const remote={...slots[2],base:slots[2].rev,rev:SwordStore.id(),time:Date.now()}
   await SwordStore.commit(toy,2,remote)
   await Sword.switchSlots()
   return {key:prefix+'-2',local:local.rev,remote:remote.rev}
 })
 await page.getByText('使用本地').waitFor()
 await click('使用云端')
 await click('载入该版本')
 await loaded(2)
 const revisions=await page.evaluate(key=>JSON.parse(localStorage.getItem(key)).map(v=>v.rev),conflict.key)
 assert.equal(revisions[0],conflict.remote)
 assert(revisions.includes(conflict.local))
 await page.evaluate(()=>{window.offline=true;Sword.switchSlots()})
 await page.getByText('模拟断线').waitFor()
 await click('返回游戏')
 await page.evaluate(()=>sessionStorage.setItem('offline','1'))
 await page.reload()
 await page.getByText('继续本机备份').waitFor()
 const before=await page.evaluate(()=>sessionStorage.getItem('mockCloud'))
 await click('继续本机备份')
 await page.waitForFunction(()=>Sword.status==='02 · 本地已保存')
 assert.equal(await page.evaluate(()=>sessionStorage.getItem('mockCloud')),before)
 const standalone=await browser.newPage({viewport:{width:390,height:844}})
 standalone.on('pageerror',e=>errors.push(e.message))
 standalone.on('console',m=>{if(m.type()==='error')errors.push(m.text())})
 await standalone.route('**/*',r=>new URL(r.request().url()).hostname==='127.0.0.1'?r.continue():r.abort())
 await standalone.goto(page.url())
 await standalone.waitForFunction(()=>window.Sword?.status==='01 · 本地已保存')
 assert.equal(await standalone.locator('.ssBox').isVisible(),false)
 assert.equal(await standalone.evaluate(()=>localStorage.getItem('smith-guest-active')),'1')
 assert.equal(await page.evaluate(()=>sessionStorage.getItem('mockCloud')),before)
 assert.deepEqual(errors,[])
 console.log('PASS Web loader, insets, auto resume, cloud conflict, switch/delete, offline copy, guest, rewards and ranking')
 }finally{await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
