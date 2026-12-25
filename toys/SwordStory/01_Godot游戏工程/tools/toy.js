window.Sword=(()=>{
  const S=SwordStore, api=()=>window.toy, queue=[]
  let safe=[0,0,0,0], container=null
  function updateArea(next){
    if(next?.safeArea)container=next
    const area=container?.safeArea||{}
    const width=container?.viewport?.width||innerWidth
    const height=container?.viewport?.height||innerHeight
    safe=['left','top','right','bottom'].map((edge,i)=>{
      const value=Math.max(0,Number(area[edge])||0)+8
      document.documentElement.style.setProperty('--s'+edge[0],value+'px')
      return Math.min(.4,value/Math.max(1,i%2?height:width))
    })
  }
  function watchArea(){
    const sdk=api()
    updateArea()
    const read=()=>sdk?.getContainerState?.().then(updateArea).catch(()=>{})
    try{sdk?.onContainerChange?.(updateArea)}catch{}
    if(!container)read()
    addEventListener('resize',()=>{updateArea();read()})
  }
  const sdkTag=document.getElementById('toy-sdk')
  const sdkReady=new Promise(resolve=>{
    if(api()||!sdkTag)return resolve()
    sdkTag.addEventListener('load',resolve,{once:true})
    sdkTag.addEventListener('error',resolve,{once:true})
    setTimeout(resolve,4000)
  }).then(watchArea)
  let entry=null
  let cfg,user,current,slot,cloud,box,notice,view,version=0
  let localKey,saver,book={slots:{},removed:{}},localError=false,conflictSlot=0,localOnly=false
  let initialBase="",timer,flight,grant,dirty,ranked=0,shared='',retry=0,welcomed=false,confirmation=null
  const send=e=>queue.push(JSON.stringify(e))
  function el(tag,parent,text='',cls=''){
    const e=document.createElement(tag)
    e.className=cls
    e.textContent=text
    parent.append(e)
    return e
  }
  const line=(p,text)=>el('div',p,text,'ssLine')
  const row=p=>el('div',p,'','ssRow')
  const message=text=>{ if(notice) notice.textContent=text }
  function button(p,text,fn,primary=false){
    const b=el('button',p,text,primary?'ssGold':'')
    b.onclick=async()=>{
      if(grant || b.disabled) return
      b.disabled=true
      try { await fn() } catch(e){ message(e.message||'请求失败，请稍后重试') }
      finally { b.disabled=false }
    }
    return b
  }
  function confirmAction(text,caption='确认'){
    if(confirmation)return Promise.resolve(false)
    const focus=document.activeElement
    return new Promise(resolve=>{
      const overlay=el('div',box,'','ssConfirm')
      overlay.setAttribute('role','alertdialog')
      overlay.setAttribute('aria-modal','true')
      overlay.setAttribute('aria-label',text)
      const card=el('div',overlay,'','ssConfirmCard')
      line(card,text)
      const actions=row(card)
      const finish=ok=>{
        overlay.remove()
        confirmation=null
        if(focus?.isConnected)focus.focus()
        resolve(ok)
      }
      confirmation=finish
      const cancel=button(actions,'取消',()=>finish(false))
      button(actions,caption,()=>finish(true),true)
      overlay.addEventListener('keydown',e=>{
        if(e.key==='Escape'){e.preventDefault();finish(false)}
        if(e.key==='Tab'){
          e.preventDefault()
          const buttons=[...overlay.querySelectorAll('button')]
          buttons[(buttons.indexOf(document.activeElement)+1)%buttons.length].focus()
        }
      })
      cancel.focus()
    })
  }
  function avatar(p,data){
    const src=data?.avatar||data?.face||''
    if (/^(https:)?\/\//.test(src)){
      const a=el('img',p,'','ssAvatar')
      a.alt='头像'
      a.onerror=()=>a.hidden=true
      a.src=src
    }
    line(p,data?.nickname||'锻造师')
  }
  function finishOpening(){ window.SwordSplash?.finish() }
  function page(name,closable=true){
    confirmation?.(false)
    finishOpening()
    version++
    view=name
    box.replaceChildren()
    box.hidden=false
    const header=row(box)
    el('strong',header,name)
    if(closable) button(header,'关闭',close)
    notice=el('div',box,'','ssNotice')
    const body=el('div',box,'','ssBody')
    if(user) avatar(row(body),user)
    return body
  }
  function close(){
    confirmation?.(false)
    version++
    view=''
    box.hidden=true
    document.getElementById('canvas')?.focus()
  }
  const newer=(snap,base)=>({...snap,base,rev:S.id(),time:Date.now()})
  const same=(a,b)=>!!a&&!!b&&a.rev===b.rev&&a.time===b.time&&a.data===b.data
  function status(){bridge.status='0'+slot+' · '+(dirty?'未同步':'已同步')}
  function persistLocal(){
    if(!localKey)throw Error('尚未确认存档账号')
    const text=JSON.stringify(book)
    localStorage.setItem(localKey,text)
    if(localStorage.getItem(localKey)!==text)throw Error('本地保存未完成')
  }
  function remember(n,data,synced){
    book.slots[n]={...data,synced}
    delete book.removed[n]
    persistLocal()
  }
  function rememberCurrent(){
    book.active=slot
    remember(slot,current,!dirty)
  }
  async function read(request){
    let timeout
    const expired=new Promise((_,reject)=>{
      timeout=setTimeout(()=>reject(Error('平台响应超时，请重试')),12000)
    })
    try{return await Promise.race([request,expired])}
    finally{clearTimeout(timeout)}
  }
  async function check(){
    if(!user || (await read(api().getUserProfile())).toyOpenId!==user.toyOpenId)
      throw Error('账号变化，请重新打开游戏')
  }
  async function fetchCloud(){
    await check()
    const result=await S.decode(await read(api().getCloudStorage()))
    await check()
    cloud=result
  }
  function lastSlot(){
    if(book.slots[book.active])return Number(book.active)
    if(cloud?.slots[cloud.m.active]&&!book.removed[cloud.m.active])return Number(cloud.m.active)
    return Number([...new Set([...Object.keys(book.slots),...Object.keys(cloud?.slots||{})])].find(n=>!book.removed[n])||1)
  }
  function activate(n,data,base){
    if(entry)return
    entry={n,data,base}
    send({action:'enter',slot:n,data:data?.data||''})
  }
  function acceptEntry(){
    const {n,data,base}=entry
    entry=null
    clearTimeout(timer);timer=null
    slot=n
    initialBase=base
    current=data?{...data,base}:null
    dirty=!same(current,cloud?.slots[n])||cloud?.m.active!==n
    if(current&&cloud&&same(current,cloud.slots[n])&&cloud.m.active!==n)current=newer(current,base)
    if(current)rememberCurrent()
    status()
    close()
  }
  function describe(x){
    return [x.summary,x.progress,new Date(x.time).toLocaleString('zh-CN')].filter(Boolean).join(' · ')
  }
  function conflict(n){
    conflictSlot=n
    const p=page('选择要继续的存档',!!slot)
    line(p,'两份记录不一致，请选择。本地版本会上传云端，云端版本会替换本地。')
    const here=book.slots[n],remote=cloud?.slots[n]
    const base=remote?.rev||cloud?.m.removed?.[n]||''
    const localCard=el('section',p)
    el('strong',localCard,'本地存档 0'+n)
    line(localCard,here?describe(here):'本地已删除')
    button(localCard,here?'使用本地存档':'保留本地删除',async()=>{
      conflictSlot=0
      if(here){
        const next=newer({...here,rewards:S.mergeRewards(here,remote)},base)
        remember(n,next,false)
        activate(n,next,base)
      }else{
        book.removed[n]={base,time:Date.now()}
        persistLocal()
        await sync()
        choose()
      }
    },true)
    const remoteCard=el('section',p)
    el('strong',remoteCard,'云端存档 0'+n)
    line(remoteCard,remote?describe(remote):'云端已删除或尚未创建')
    button(remoteCard,'使用云端存档',()=>{
      conflictSlot=0
      if(remote){
        let next={...remote,rewards:S.mergeRewards(here,remote)}
        if(JSON.stringify(next.rewards)!==JSON.stringify(remote.rewards))next=newer(next,base)
        remember(n,next,next.rev===remote.rev)
        activate(n,next,base)
      }else{
        delete book.slots[n]
        delete book.removed[n]
        persistLocal()
        if(n===slot||!slot)resolveSlot(lastSlot())
        else choose()
      }
    })
  }
  function resolveSlot(n){
    const here=book.slots[n],remote=cloud?.slots[n]
    const base=remote?.rev||cloud?.m.removed?.[n]||here?.base||''
    if(cloud&&((here&&remote&&!same(here,remote))||(here&&cloud.m.removed?.[n])||(book.removed[n]&&remote)))return conflict(n)
    if(here)return activate(n,here,cloud?base:(here.base||''))
    if(remote){remember(n,remote,true);return activate(n,remote,base)}
    activate(n,null,base)
  }
  function errorPage(e){
    const p=page('暂时无法读取存档',false)
    line(p,e.message||'请检查网络后重试')
    button(p,'重试连接',home,true)
  }
  async function home(){
    user=cloud=current=null
    slot=0
    ranked=0
    shared=''
    bridge.dot=dirty=false
    bridge.status='未同步'
    clearTimeout(timer);timer=null
    try{
      localOnly=!api()?.getUserProfile&&['localhost','127.0.0.1','[::1]'].includes(location.hostname)
      if(localOnly){
        user={nickname:'本地玩家'}
        localKey='smith-local-standalone-v3'
        book=JSON.parse(localStorage.getItem(localKey)||'{"slots":{},"removed":{}}')
        if(!book?.slots||!book.removed)throw Error('本地存档无法读取，已停止覆盖')
        return resolveSlot(lastSlot())
      }
      if(!api()?.getUserProfile)throw Error('请在 B 站 Toy 中登录后打开游戏')
      user=await read(api().getUserProfile())
      if(!user?.toyOpenId)throw Error('请先登录 B 站账号')
      localKey='smith-local-v3-'+await S.digest(user.toyOpenId)
      book=JSON.parse(localStorage.getItem(localKey)||'{"slots":{},"removed":{}}')
      if(!book||!book.slots||!book.removed)throw Error('本地存档无法读取，已停止覆盖')
      try{await fetchCloud()}
      catch(error){
        cloud=null
        if(!Object.keys(book.slots).length)throw error
      }
      resolveSlot(lastSlot())
    }catch(e){errorPage(e)}
  }
  function choose(){
    const p=page('存档管理')
    line(p,'本地自动保存 · 最多三个存档')
    button(p,'立即同步',async()=>{
      try{await flush();choose()}
      catch(error){
        if(error.code==='save_conflict'){await fetchCloud();return conflict(error.slot||slot)}
        message(error.message||'同步失败，本地存档已保留')
      }
    },true)
    for(let n=1;n<=3;n++){
      const card=el('section',p)
      const data=book.slots[n]||(!book.removed[n]&&cloud?.slots[n])
      el('strong',card,'存档 0'+n+(slot===n?' · 当前':''))
      if(data)line(card,describe(data)+' · '+(data.synced!==false&&same(data,cloud?.slots[n])?'已同步':'未同步'))
      else line(card,book.removed[n]?'已删除 · 未同步':'空存档')
      if(n===slot)continue
      button(card,data?'切换到存档 0'+n:'新增存档 0'+n,()=>{
        if(book.removed[n])throw Error('请先同步删除记录再新建')
        resolveSlot(n)
      },true)
      if(data)button(card,'删除存档 0'+n,async()=>{
        if(!await confirmAction('删除存档 0'+n+'？该档进度和领奖记录将删除。','继续删除')||
           !await confirmAction('确认永久删除存档 0'+n+'？','确认删除'))return
        book.removed[n]={base:cloud?.slots[n]?.rev||data.base||'',time:Date.now()}
        delete book.slots[n]
        persistLocal()
        try{await sync()}catch(error){message(error.message)}
        choose()
      })
    }
  }
  function schedule(delay=15000){
    if(localOnly||timer||!dirty||grant||entry)return
    timer=setTimeout(()=>{timer=null;sync().catch(()=>{})},delay)
  }
  function save(raw){
    if(entry||!slot||!localKey)return false
    const snap=JSON.parse(raw)
    if(!current||snap.data!==current.data||!current.summary){
      current=newer({...snap,rewards:current?.rewards,rankAllowed:current?.rankAllowed},current?.base??initialBase)
      dirty=true
    }
    try{rememberCurrent();localError=false}
    catch(error){localError=true;dirty=true;message('本地保存失败：'+error.message);status();return false}
    status()
    schedule(cloud?.m.active!==slot?0:15000)
    finishOpening()
    return true
  }
  async function sync(){
    if(localOnly)throw Error('当前为本地离线版，云同步需在 B 站 Toy 中使用')
    if(flight)return flight
    if(grant||entry||!current)return
    if(localError)throw Error('请先完成本地保存再同步')
    clearTimeout(timer);timer=null
    flight=(async()=>{
      try{
        await fetchCloud()
        if(dirty){
          const copy=current
          const m=await S.commit(api(),slot,copy,[],check)
          cloud.m=m
          cloud.slots[slot]=copy
          current.base=copy.rev
          current.rewards=S.mergeRewards(current,copy)
          dirty=current.rev!==copy.rev
          rememberCurrent()
        }else if(!same(current,cloud.slots[slot])){
          throw Object.assign(Error('本地与云端不一致，请选择存档'),{code:'save_conflict',slot})
        }
        for(const [n,tomb] of Object.entries(book.removed)){
          const remote=cloud.slots[n]
          if(remote&&remote.rev!==tomb.base)throw Object.assign(Error('待删除的云档有新进度，请选择'),{code:'save_conflict',slot:Number(n)})
          if(remote){cloud.m=await S.remove(api(),Number(n),tomb.base,check,slot);delete cloud.slots[n]}
          delete book.removed[n]
          persistLocal()
        }
        retry=0
        status()
        schedule()
        if(Object.values(cloud.slots).some(x=>x.rankAllowed))submit().catch(()=>{})
      }catch(e){
        dirty=true
        try{rememberCurrent()}catch{localError=true}
        status()
        if(e.code==='save_conflict')conflictSlot=e.slot||slot
        else schedule(Math.min(120000,15000*2**retry++))
        throw e
      }finally{flight=null}
    })()
    return flight
  }
  async function flush(){
    if(flight)await flight
    await sync()
  }
  async function switchSlots(){
    if(grant)return
    if(localOnly)return choose()
    page('存档管理')
    let error
    try{await flush()}catch(e){error=e}
    choose()
    if(error)message(error.message+'；本地进度已保留')
    if(conflictSlot&&cloud)conflict(conflictSlot)
  }
  let cache=null
  async function videos(){
    if(cache && Date.now()-cache.time<600000)return cache.items
    const end=Math.floor(Date.now()/1000), seen=new Map()
    let start=end-365*86400
    while(start<=end){
      const res=await read(api().getAuthorVideoRange({start,end}))
      const batch=res.items.filter(v=>!seen.has(v.bvid))
      if(!batch.length)break
      for(const v of batch)seen.set(v.bvid,v)
      if(!res.hasMore)break
      start=batch.at(-1).publishTime
    }
    const ids=[...seen.keys()].reverse(), items=[]
    while(ids.length){
      const videos=ids.splice(0,50).map(bvid=>({bvid}))
      const res=await read(api().getAuthorVideos({videos}))
      if(res.status && res.status!=='ok')throw Error('视频详情暂不可用')
      const entries=res.data?.items??res.data?.videos??res.data?.list??res.data??res.items??res
      if(!Array.isArray(entries))throw Error('无法读取视频简介')
      for(const entry of entries){
        const v=entry.video??entry.data??entry
        const id=v.bvid??entry.ref?.bvid??entry.bvid
        if(seen.has(id) && (v.desc??v.description??'').includes(cfg.marker))
          items.push(seen.get(id))
      }
    }
    cache={items,time:Date.now()}
    return items
  }
  async function verified(items){
    const done=new Set()
    for(let i=0;i<items.length;i+=50){
      const r=await read(api().getVideoUserActions({videos:items.slice(i,i+50).map(({bvid})=>({bvid}))}))
      for(const x of r.items)if(x.status==='ok' && x.liked && x.coinCount>=1 && x.favorited)done.add(x.bvid)
    }
    return done
  }
  async function eligibility(items){
    const [rel,actions]=await Promise.allSettled([read(api().getAuthorRelation()),verified(items)])
    const d=rel.value?.status==='ok'?rel.value.data:{}
    const ok=actions.value||new Set()
    if(d.isFollowing===true)ok.add('follow')
    let charge=d.isCharging??d.isMonthlyCharging
    if(typeof charge!=='boolean'){
      const r=await read(Promise.resolve(api().getChargeUnlock?.({minPrice:1}))).catch(()=>null)
      if(r?.status==='ok')charge=r.data.unlocked
    }
    if(charge===true)ok.add('charge')
    if(shared===S.day())ok.add('share')
    return {ok,uncertain:typeof charge!=='boolean'||typeof d.isFollowing!=='boolean'||actions.status==='rejected'}
  }
  async function claim(keys,items){
    if(grant || !keys.length)return
    const token=version
    const amount=keys.reduce((n,k)=>n+cfg[k.startsWith('BV')?'video':k],0)
    await flush()
    if(token!==version)return
    if(!await confirmAction('领取 '+amount+' 颗贤者之石到存档 0'+slot+'？该奖励仅记录在当前存档。','确认领取'))return
    if(grant||token!==version)return
    grant={keys,amount,day:S.day()}
    try{
      const {ok}=await eligibility(items)
      if(token!==version || keys.some(k=>!ok.has(k)))throw Error('状态未确认，请刷新')
      message('正在核验并保存奖励…')
      send({action:'grant',amount})
    }catch(e){grant=null;throw e}
  }
  async function stage(raw){
    const {keys,amount,day}=grant
    try{
      if(day!==S.day())throw Error('已跨日，请刷新')
      const next=newer({...JSON.parse(raw),rewards:current.rewards},current.base)
      const m=await S.commit(api(),slot,next,keys,check)
      current=next
      current.base=current.rev
      cloud.m=m
      cloud.slots[slot]=current
      dirty=false
      try{rememberCurrent()}catch{localError=true;dirty=true}
      status()
      send({action:'done',amount})
      grant=null
      await welfare('已到账 · 贤者之石 ×'+amount)
    }catch(e){
      grant=null
      send({action:'cancel'})
      message((e.message||'云端未确认')+'，请重新选档核对奖励')
    }
  }
  async function welfare(tip=''){
    const p=page('星火福利')
    if(!cloud){message('请在 B 站登录后使用云存档领取');return}
    const token=version
    message(tip||'查询中…')
    try{
      if(flight)await flight
      await fetchCloud()
      const [profile,list,support]=await Promise.allSettled([read(api().getAuthorProfile()),videos(),read(Promise.resolve(api().isSupport?.('share')??false))])
      const author=profile.value?.data
      const items=list.value||[]
      const {ok,uncertain}=await eligibility(items)
      if(version!==token)return
      if(author) avatar(row(p),author)
      message(tip || (list.status==='rejected'?'视频任务待核验':uncertain?'部分状态待核验':'每日北京时间零点刷新'))
      const ready=[]
      function task(k,title,action,fn,item){
        const r=row(p)
        if(item?.cover){
          const img=el('img',r,'','ssCover')
          img.src=item.cover
        }
        const amount=cfg[item?'video':k]
        line(r,title+' · '+amount+' 颗')
        if(S.paid({rewards:S.mergeRewards(current,cloud.slots[slot])},k))line(r,'已领取')
        else if(ok.has(k)){
          ready.push(k)
          button(r,'领取',()=>claim([k],items),true)
        }else if(fn)button(r,action,fn)
        else line(r,action)
      }
      const mid=cfg.mid||author?.mid
      task('follow','每日关注','去关注',()=>mid?api().navigate({type:'space',id:String(mid)}):message('请在 B 站视频页关注作者，返回后重新检测'))
      task('share','每日分享','分享',support.value?async()=>{
        await api().share({path:'index.html'})
        shared=S.day()
        await welfare()
      }:null)
      if(!support.value)line(p,'分享任务仅在支持的 B 站 App 内开放。')
      task('charge','每日包月充电','去充电',()=>api().openChargePanel({minPrice:cfg.panelPrice}))
      line(p,'三连奖励 · 每个视频 '+cfg.video+' 颗贤者之石')
      for(const item of items)task(item.bvid,'三连 · '+item.title,'去三连',()=>api().navigate({type:'video',id:item.bvid}),item)
      if(!items.length)line(p,list.status==='rejected'?'三连任务查询失败，请重新检测。':'暂无符合条件的三连视频。')
      bridge.dot=ready.length>0
      button(p,'一键领取全部 · 存档 0'+slot,()=>claim(ready,items),true).disabled=!ready.length
      if(!ready.length)line(p,'暂无可领取奖励；完成任务后请重新检测。')
    }catch(e){message(e.message||'请稍后再试')}
    button(p,'重新检测',()=>{cache=null;return welfare()})
  }
  function best(){
    return [...Object.values(book.slots),...Object.values(cloud?.slots||{}),current].filter(Boolean).sort((a,b)=>b.score-a.score)[0]
  }
  async function submit(){
    const x=best()
    if(!x||x.score<=ranked)return
    if(x.score>16777215)throw Error('战力超出平台上限，暂无法提交')
    await check()
    await api().submitScore({board:1,score:x.score,scoreNote:Array.from(x.note).slice(0,200).join('')})
    ranked=x.score
    if(!current.rankAllowed){
      current=newer({...current,rankAllowed:true},current.base)
      dirty=true
      rememberCurrent()
      status()
      schedule()
    }
  }
  async function ranks(period='all',guest=false){
    const p=page('战力天榜',!guest), token=version
    if(guest)button(p,'返回选档',home)
    const tabs=row(p)
    for(const [key,name] of Object.entries({all:'总榜',month:'月榜',week:'周榜'}))
      button(tabs,name,()=>ranks(key,guest),period===key)
    if(user && current && cloud)button(p,'提交最高战力 · '+best().score,async()=>{
      await submit()
      message('已提交，榜单约 3 至 5 秒后更新')
    },true)
    const opts={board:1,period,withScoreNote:true}
    try{
      if(!api())throw Error('请在 B 站 Toy 内查看天榜')
      const mine=user?await api().getMyRank?.(opts).catch(()=>null):null
      const req={...opts,limit:100}
      let info
      try{info=await api().getRankInfo(req)}
      catch{info={list:await api().getRankList(req)}}
      if(token!==version)return
      line(p,(mine?.ranked?'我的排名 #'+mine.rank+' · '+mine.score:'暂未上榜')+(info.total!=null?'   参与 '+info.total+' 人':''))
      for(const x of info.list){
        const r=row(p)
        const medal=el('b',r,'#'+x.rank)
        medal.style.color=['','#ffca68','#c6d7e5','#de9563'][x.rank]||'#aec3e6'
        avatar(r,x)
        el('strong',r,String(x.score))
        if(x.scoreNote)button(r,'武器',()=>message(x.nickname+' · '+x.scoreNote))
      }
    }catch(e){message(e.message||'暂时无法读取天榜')}
  }
  function depart(){
    if(slot&&!entry&&!grant){
      try{saver?.()}catch{}
      if(current)try{rememberCurrent()}catch{localError=true}
      sync().catch(()=>{})
    }
  }
  const bridge={
    status:'未同步',dot:false,save,switchSlots,stage,acceptEntry,
    setSaver(fn){saver=fn},
    get insets(){return JSON.stringify(safe)},
    get busy(){return !!view||!!entry||!slot},
    take:()=>queue.shift()||'',
    boot(config){
      cfg=JSON.parse(config)
      if(!box){
        box=el('dialog',document.body,'','ssBox')
        box.hidden=true
        box.setAttribute('open','')
        for(const name of ['keydown','keyup','pointerdown','pointerup','touchstart','touchend','wheel','click'])
          box.addEventListener(name,e=>e.stopPropagation())
        document.addEventListener('visibilitychange',()=>{
          if(document.hidden)depart()
          else if(view==='星火福利'&&!grant)welfare()
        })
      }
      addEventListener('pagehide',depart)
      try{api()?.onPageClose?.(depart)}catch{}
      sdkReady.then(()=>home())
    },
    badSave(){entry=null;errorPage(Error('存档内容无法读取，原有记录不会被覆盖'))},
    open(tab){if(tab==='福利')welfare();else if(tab==='天榜')ranks();else switchSlots()},
    welcome(finishedTutorial=false){
      if(cloud && (finishedTutorial || !welcomed)){
        welcomed=true
        welfare()
      }else if(cloud){
        eligibility([]).then(({ok})=>{bridge.dot=[...ok].some(k=>!S.paid(cloud.slots[slot],k))}).catch(()=>{})
      }
    }
  }
  return bridge
})()
