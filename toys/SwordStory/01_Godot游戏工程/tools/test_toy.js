const assert=require('node:assert/strict')
const store=require('./toy_store')
const data={}
const api={
  getCloudStorage:async keys=>keys?Object.fromEntries(keys.map(k=>[k,data[k]])):{...data},
  setCloudStorage:async items=>{assert(Object.values(items).every(v=>Buffer.byteLength(v)<=1024));Object.assign(data,items)},
  removeCloudStorage:async keys=>keys.forEach(k=>delete data[k])
}
const snap=base=>({data:'abc'.repeat(1000),summary:'武器',rev:store.id(),base})
async function run(){
  const a=snap('')
  await store.commit(api,1,a,['share','BV123'])
  await store.commit(api,1,a)
  assert.equal((await store.decode(data)).slots[1].data,a.data)
  const b=snap('')
  await assert.rejects(store.commit(api,2,b,['share']))
  await assert.rejects(store.commit(api,2,b,['BV123']))
  await store.commit(api,2,b,['follow'])
  await store.commit(api,3,snap(''),['charge'])
  const before=await store.decode(data)
  assert.equal(before.slots[1].data,a.data)
  assert.equal(store.resolve(snap(a.rev),before.slots[1]),'local')
  await assert.rejects(store.commit(api,1,snap('')))
  await assert.rejects(store.commit(api,1,{...snap(a.rev),data:'x'.repeat(140000)}))
  const dropped={...api,setCloudStorage:async()=>{}}
  await assert.rejects(store.commit(dropped,1,snap(a.rev)))
  assert.deepEqual(await store.decode(data),before)
  const newer=snap(a.rev)
  data['ss_1-orphan_0']='incomplete'
  await store.commit(api,1,newer)
  assert(!('ss_1-orphan_0' in data))
  assert(data['ss_'+a.rev+'_0'])
  const race=snap(newer.rev)
  let calls=0
  const change=async()=>{
    if(++calls===2)data.swordIndex2=JSON.stringify({...JSON.parse(data.swordIndex2),updated:true})
  }
  await assert.rejects(store.commit(api,1,race,[],change))
  assert.equal((await store.decode(data)).slots[1].rev,newer.rev)
  const after=await store.decode(data)
  assert.equal(store.resolve(snap(a.rev),after.slots[1]),'conflict')
  assert.equal(store.resolve(before.slots[1],after.slots[1]),'remote')
  assert(store.paid(after.m,'BV123'))
  assert.equal(after.m.active,1)
  await assert.rejects(store.remove(api,1,newer.rev,async()=>{}))
  const removed=await store.remove(api,2,b.rev,async()=>{})
  assert(!removed.slots[2]&&removed.removed[2]&&store.paid(removed,'follow'))
  await assert.rejects(store.commit(api,2,snap(b.rev)))
  await assert.rejects(store.commit(api,2,snap('')))
  await store.commit(api,2,snap(removed.removed[2]))
  assert.equal((await store.decode(data)).m.active,2)
  data['ss_'+newer.rev+'_0']='damaged'
  await assert.rejects(store.decode(data))
  console.log('PASS cloud slots, account rewards, conflict, capacity, dropped writes, corruption')
}
run().catch(e=>{console.error(e);process.exitCode=1})
