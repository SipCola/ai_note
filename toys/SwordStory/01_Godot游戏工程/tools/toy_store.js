// Immutable chunks are verified before the single account index is switched.
const SwordStore = (() => {
  const id = () => Date.now().toString(36)+'-'+Array.from(crypto.getRandomValues(new Uint32Array(3)), n => n.toString(36)).join('')
  const day = () => new Date(Date.now()+28800000).toISOString().slice(0,10)
  const digest = async s => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(s))),n=>n.toString(16).padStart(2,'0')).join('')
  const indexKey='swordIndex2'
  function index(all) {
    if (!(indexKey in all)) return {slots:{}}
    const m=JSON.parse(all[indexKey])
    if (!m.slots) throw Error('云端目录异常')
    return m
  }
  function paid(snapshot,key) {
    const rewards=snapshot?.rewards
    return key.startsWith('BV') ? !!rewards?.videos?.includes(key) : rewards?.daily?.[key]===day()
  }
  function mergeRewards(a,b){
    const daily={}
    for(const source of [a?.rewards?.daily,b?.rewards?.daily])
      for(const [key,value] of Object.entries(source||{}))daily[key]=daily[key]>value?daily[key]:value
    return {daily,videos:[...new Set([...(a?.rewards?.videos||[]),...(b?.rewards?.videos||[])])]}
  }
  const chunks=(ref)=>Array.from({length:ref.n},(_,i)=>'ss_'+ref.rev+'_'+i)
  // Only reclaim abandoned chunks after a later read sees a stable index.
  function unused(all,m){
    const live=new Set(Object.values(m.slots).flatMap(chunks))
    return Object.keys(all).filter(k=>{
      const match=/^ss_([a-z0-9]+)-[a-z0-9]+_\d+$/.exec(k)
      return match && !live.has(k) && Date.now()-parseInt(match[1],36)>120000
    })
  }
  async function decode(all) {
    const m=index(all), slots={}
    for (const [n,ref] of Object.entries(m.slots)) {
      if (!Number.isInteger(ref.n)||ref.n<1||ref.n>127) throw Error('云存档目录损坏')
      const raw=chunks(ref).map(k=>all[k]).join('')
      if (await digest(raw)!==ref.hash) throw Error('云存档分片不完整，已停止写入')
      const obj=JSON.parse(raw)
      if (!obj.data || obj.rev!==ref.rev) throw Error('云存档版本异常')
      slots[n]=obj
    }
    return {m,slots}
  }
  async function commit(api,n,snapshot,keys=[],check=async()=>{}) {
    await check()
    const all=await api.getCloudStorage()
    const {m,slots}=await decode(all)
    const old=m.slots[n]
    if(old?.rev===snapshot.rev){
      if(keys.length || slots[n].data!==snapshot.data)throw Error('版本重复，请重新选档')
      return m
    }
    if ((old?.rev||m.removed?.[n]||'')!==snapshot.base)
      throw Object.assign(Error('云存档已在其他设备更新，请重新读取云端'),{code:'save_conflict'})
    const rewards=mergeRewards(slots[n],snapshot)
    rewards.daily??={}
    rewards.videos??=[]
    for (const key of keys) {
      if (paid({rewards},key)) throw Error('当前存档已领取，请刷新')
      if (key.startsWith('BV')) rewards.videos.push(key)
      else rewards.daily[key]=day()
    }
    snapshot.rewards=rewards
    snapshot.rankAllowed=!!(snapshot.rankAllowed||slots[n]?.rankAllowed)
    // Old account-wide receipts no longer restrict the independent slots.
    delete m.daily
    delete m.videos
    const raw=JSON.stringify({...snapshot,base:snapshot.rev}).replace(/[^\x20-\x7e]/g,c=>'\\u'+c.charCodeAt(0).toString(16).padStart(4,'0'))
    const stale=unused(all,m)
    const ref={rev:snapshot.rev,n:Math.ceil(raw.length/1024),hash:await digest(raw)}
    m.slots[n]=ref
    m.active=n
    if(m.removed)delete m.removed[n]
    const meta=JSON.stringify(m)
    if (stale.length){
      await check()
      if ((await api.getCloudStorage([indexKey]))[indexKey]!==all[indexKey]) throw Error('其他设备已修改存档')
      await api.removeCloudStorage(stale)
    }
    if (meta.length>1024 || Object.keys(all).length-stale.length+ref.n+(!all[indexKey]?1:0)>128)
      throw Error('云空间不足，当前进度尚未上传，请勿关闭页面')
    const parts=Object.fromEntries(chunks(ref).map((k,i)=>[k,raw.slice(i*1024,i*1024+1024)]))
    await api.setCloudStorage(parts)
    const verify=await api.getCloudStorage([...Object.keys(parts),indexKey])
    if (Object.keys(parts).some(k=>verify[k]!==parts[k]) || verify[indexKey]!==all[indexKey])
      throw Error('上传校验失败或其他设备已修改')
    await check()
    if ((await api.getCloudStorage([indexKey]))[indexKey]!==all[indexKey]) throw Error('云端已变化，请重新选档')
    await api.setCloudStorage({[indexKey]:meta})
    if ((await api.getCloudStorage([indexKey]))[indexKey]!==meta) throw Error('同步未确认，请重新选档')
    return m
  }
  // A tombstone distinguishes intentional deletion from a new, not-yet-uploaded slot.
  async function remove(api,n,revision,check,active){
    await check()
    const all=await api.getCloudStorage()
    const {m}=await decode(all)
    if(!m.slots[n]&&m.removed?.[n])return m
    if(!revision||m.slots[n]?.rev!==revision||n==active||Object.keys(m.slots).length<2)
      throw Error('进度已变更或正在使用，无法删除')
    if(active&&m.slots[active])m.active=active
    if(m.active===n)throw Error('请先同步当前存档再删除')
    delete m.slots[n]
    ;(m.removed??={})[n]=id()
    const meta=JSON.stringify(m)
    await check()
    if((await api.getCloudStorage([indexKey]))[indexKey]!==all[indexKey])throw Error('其他设备已修改存档')
    await api.setCloudStorage({[indexKey]:meta})
    if((await api.getCloudStorage([indexKey]))[indexKey]!==meta)throw Error('未确认删除结果，请重新同步')
    return m
  }
  return {id,day,digest,paid,mergeRewards,decode,commit,remove}
})()
if(typeof module!=='undefined') module.exports=SwordStore
