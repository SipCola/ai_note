// Regression coverage for Toy's iframe without allow-modals, using the real bridge and CSS.
const {chromium}=require('playwright')
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const http=require('node:http')

async function run(){
  const server=http.createServer((req,res)=>{
    if(req.url==='/'){
      res.setHeader('Content-Type','text/html')
      res.end('<iframe name="game" sandbox="allow-scripts allow-same-origin" src="/app" style="position:fixed;inset:0;width:100%;height:100%;border:0"></iframe>')
    }else if(req.url==='/app'){
      res.setHeader('Content-Type','text/html')
      res.end('<meta charset="utf-8"><link rel="stylesheet" href="/toy.css"><canvas id="canvas"></canvas><script src="/toy_store.js"></script><script src="/toy.js"></script>')
    }else{
      const name=path.basename(req.url)
      if(!['toy.js','toy_store.js','toy.css'].includes(name)){res.writeHead(404);res.end();return}
      res.setHeader('Content-Type',name.endsWith('.css')?'text/css':'application/javascript')
      res.end(fs.readFileSync(path.join(process.env.SWORD_TEST_SOURCE||'tools',name)))
    }
  })
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve))
  let browser
  try{
    browser=await chromium.launch({channel:process.env.SWORD_BROWSER||'chrome',headless:true})
    const page=await browser.newPage({viewport:{width:390,height:740}})
    page.setDefaultTimeout(10000)
    const errors=[]
    page.on('pageerror',error=>errors.push(error.message))
    page.on('dialog',()=>errors.push('Unexpected native dialog'))
    await page.addInitScript(()=>{
      const data={}
      window.failVideos=false
      window.noVideos=false
      window.failActions=false
      window.failWrites=false
      window.actionChecks=0
      window.rangePages=0
      window.toy={
        isSupport:async()=>true,
        getUserProfile:async()=>({toyOpenId:'embedded-test',nickname:'锻造师'}),
        getCloudStorage:async()=>({...data}),
        setCloudStorage:async values=>{if(window.failWrites)throw Error('模拟上传失败');Object.assign(data,values)},
        removeCloudStorage:async keys=>keys.forEach(key=>delete data[key]),
        getAuthorProfile:async()=>({status:'ok',data:{nickname:'作者'}}),
        getAuthorRelation:async()=>({status:'ok',data:{isFollowing:true,isCharging:true}}),
        getAuthorVideoRange:async({start,end})=>{
          if(window.failVideos)throw Error('模拟视频查询失败')
          if(window.noVideos)return {items:[],hasMore:false}
          window.rangePages++
          const all=Array.from({length:9},(_,i)=>({bvid:'BV'+i,title:'非常长的视频标题'.repeat(10)+i,publishTime:end-8+i}))
          return {items:all.filter(item=>item.publishTime>=start).slice(0,5),hasMore:start<end-4}
        },
        getAuthorVideos:async({videos})=>({items:videos.map(ref=>({ref,status:'ok',data:{bvid:ref.bvid,desc:'【SwordStory】'}}))}),
        getVideoUserActions:async({videos})=>{
          window.actionChecks++
          if(window.failActions)throw Error('模拟三连核验失败')
          return {items:videos.map(ref=>({...ref,status:'ok',liked:true,coinCount:1,favorited:true}))}
        },
        share:async()=>{},
        navigate:async()=>{}
      }
    })
    await page.goto('http://127.0.0.1:'+server.address().port+'/')
    const frame=page.frame({name:'game'})
    await frame.waitForFunction(()=>window.Sword)
    await frame.evaluate(()=>{
      window.reward=0
      window.snapshot={data:'initial',summary:'初级 · 战力 1',score:1,note:'铁刃'}
      Sword.boot(JSON.stringify({follow:1,share:3,charge:5,video:5,marker:'【SwordStory】'}),'')
      window.pump=setInterval(()=>{
        const raw=Sword.take()
        if(!raw)return
        const event=JSON.parse(raw)
        if(event.action==='enter'){
          Sword.acceptEntry()
          Sword.save(JSON.stringify(snapshot))
          Sword.switchSlots()
        }else if(event.action==='grant'){
          Sword.stage(JSON.stringify({...snapshot,data:'reward-'+event.amount}))
        }else if(event.action==='done')window.reward+=event.amount
      },10)
    })
    const click=text=>frame.getByText(text,{exact:true}).first().click()
    try{await frame.getByText('新增存档 02',{exact:true}).waitFor()}
    catch(error){console.error(await frame.locator('body').innerText(),errors);throw error}
    await click('新增存档 02')
    await frame.getByText('切换到存档 01',{exact:true}).waitFor()
    await frame.locator('.ssBody section').first().getByText('管理与备份').click()
    await click('删除存档 01')
    await click('取消')
    await frame.getByText('切换到存档 01',{exact:true}).waitFor()
    await click('删除存档 01')
    await click('继续删除')
    await click('取消')
    assert(await frame.evaluate(async()=>!!(await SwordStore.decode(await toy.getCloudStorage())).slots[1]))
    await click('删除存档 01')
    await click('继续删除')
    await click('确认删除')
    await frame.getByText('新增存档 01',{exact:true}).waitFor()
    assert.equal(await frame.evaluate(async()=>!!(await SwordStore.decode(await toy.getCloudStorage())).slots[1]),false)
    await click('关闭')
    await frame.evaluate(()=>Sword.open('福利'))
    await frame.getByText('一键领取全部 · 存档 02',{exact:true}).waitFor()
    assert.equal(await frame.getByText('三连 · ',{exact:false}).count(),9)
    assert.equal(await frame.evaluate(()=>rangePages),2)
    const fits=()=>frame.evaluate(()=>{
      const body=document.querySelector('.ssBody'),box=document.querySelector('.ssBox')
      const rows=[...body.querySelectorAll('.ssRow')].filter(row=>row.querySelector('button'))
      return body.scrollHeight>body.clientHeight&&body.getBoundingClientRect().bottom<=box.getBoundingClientRect().bottom&&rows.every(row=>row.getBoundingClientRect().height>=43)
    })
    assert(await fits(),'Portrait tasks must retain their height and scroll inside the panel')
    await page.setViewportSize({width:820,height:390})
    assert(await fits(),'Landscape tasks must remain scrollable')
    await page.setViewportSize({width:390,height:740})
    await click('一键领取全部 · 存档 02')
    await click('取消')
    assert.equal(await frame.evaluate(()=>reward),0)
    await frame.evaluate(()=>{window.failWrites=true})
    await click('一键领取全部 · 存档 02')
    await click('确认领取')
    await frame.getByText('模拟上传失败，请重新选档核对奖励',{exact:true}).waitFor()
    assert.equal(await frame.evaluate(()=>reward),0)
    assert.equal(await frame.evaluate(async()=>SwordStore.paid((await SwordStore.decode(await toy.getCloudStorage())).m,'follow')),false)
    await frame.evaluate(()=>{window.failWrites=false;window.failActions=true})
    await click('一键领取全部 · 存档 02')
    await click('确认领取')
    await frame.getByText('状态未确认，请刷新',{exact:true}).waitFor()
    assert.equal(await frame.evaluate(()=>reward),0)
    await frame.evaluate(()=>{window.failActions=false})
    await click('一键领取全部 · 存档 02')
    await click('确认领取')
    await frame.getByText('已到账 · 贤者之石 ×51',{exact:true}).waitFor()
    await frame.waitForFunction(()=>reward===51)
    assert.equal(await frame.evaluate(()=>reward),51)
    assert.equal(await frame.getByText('已领取',{exact:true}).count(),11)
    assert(await frame.getByText('一键领取全部 · 存档 02',{exact:true}).isDisabled())
    // Failed video discovery still leaves daily tasks and an explicit retry state.
    await frame.evaluate(()=>{window.failVideos=true})
    await click('重新检测')
    await frame.getByText('三连任务查询失败，请重新检测。',{exact:true}).waitFor()
    await frame.evaluate(()=>{window.failVideos=false;window.failActions=true})
    await click('重新检测')
    await frame.getByText('部分状态待核验',{exact:true}).waitFor()
    assert.equal(await frame.getByText('三连 · ',{exact:false}).count(),9)
    await frame.evaluate(()=>{window.noVideos=true;window.failActions=false})
    await click('重新检测')
    await frame.getByText('暂无符合条件的三连视频。',{exact:true}).waitFor()
    await frame.getByText('三连奖励 · 每个视频 5 颗贤者之石',{exact:true}).waitFor()
    assert(await frame.getByText('一键领取全部 · 存档 02',{exact:true}).isDisabled())
    assert.deepEqual(errors,[])
    console.log('PASS sandbox confirmations, delete cancellation, cloud deletion, paginated videos, long titles, portrait/landscape scrolling, batch rewards, failed writes and eligibility checks')
  }finally{
    await browser?.close()
    await new Promise(resolve=>server.close(resolve))
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
