import { inspect } from './planet.mjs'
import test from 'node:test'
import assert from 'node:assert/strict'
import { mkdtempSync,rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { randomBytes } from 'node:crypto'
import { createGalaxy } from './main.mjs'

const z=[0,0,0]
const save = {
  format:1,home:{day:1,hour:18.5,floors:1,tenants:1,themes:z,coins:1250},
  planet:{name:'奶糖星',daily:['care','wish','travel'],date:1,skin:0,bonus:0,totals:{}},
  town:{level:z,position:z,decor:z,stock:z,sold:z,batch:z,bond:z,claimed_day:z,quoted:z,
    supplies:z,served:z,tips:z,cooldown:z,remaining:z,requested:z,ready:[false,false,false],ledger:[]},
  world:{plots:[0,1,2,3].map(i=>[i,0,[200+i*200,350]])},
  travellers:{location:Array(9).fill(0),affection:Array(9).fill(0)},friendship:{pairs:{}},
  rooms:{0:Array(11).fill([0,0])},lights:{0:true},needs:{0:z},routine:{0:z},payroll:{},leases:{}
}
const patch = (rev,state=save)=>({rev,state,stamp:randomBytes(16).toString('hex')})
test('accounts, CAS, rank, friendship, visits, restart and logout',async t=>{
  const dir=mkdtempSync(join(tmpdir(),'gamecute-'))
  let api, url
  async function launch() {
    api=createGalaxy(join(dir,'test.db'))
    await new Promise(resolve=>api.listen(0,'127.0.0.1',resolve))
    url='http://127.0.0.1:'+api.address().port+'/v1/'
  }
  const close=()=>new Promise(resolve=>api.close(resolve))
  t.after(async()=>{await close(); rmSync(dir,{recursive:true,force:true})})
  await launch()
  async function call(action,data={},token='',status=200) {
    const res=await fetch(url+action,{method:'POST',headers:{'Content-Type':'application/json',
      Authorization:'Bearer '+token},body:JSON.stringify(data)})
    const result=await res.json()
    assert.equal(res.status,status,action+' '+result.error)
    return result
  }
  const account=name=>({name,password:randomBytes(16).toString('hex')})
  const a=account('alba'), b=account('bei')
  const first=await call('register',a)
  const second=await call('register',b)
  await call('register',a,'',409)
  await call('login',account('alba'),'',401)
  await call('board',{},'',401)
  const one=patch(0)
  assert.equal((await call('sync',one,first.token)).rev,1)
  assert.equal((await call('sync',one,first.token)).rev,1)
  await call('sync',patch(0),second.token)
  const tied=await call('board',{},second.token)
  assert.deepEqual(tied.rows.map(x=>x.place),[1,1])
  const other=await call('login',a)
  const next=structuredClone(save)
  next.planet.totals.care=1
  next.planet.bonus=15
  const race=await Promise.all([first,other].map(async user=>{
    const r=await fetch(url+'sync',{method:'POST',headers:{'Content-Type':'application/json',
      Authorization:'Bearer '+user.token},body:JSON.stringify(patch(1,next))})
    return r.status
  }))
  assert.deepEqual(race.sort(),[200,409])
  const invalid=structuredClone(next)
  invalid.planet.totals.sold=1000
  await call('sync',patch(2,invalid),first.token,422)
  const outside=structuredClone(next)
  outside.world.plots.push([0,1,[2300,910],3])
  await call('sync',patch(2,outside),first.token,422)
  const board=await call('board',{},second.token)
  assert.equal(board.place,2)
  assert.equal(board.rows[0].xp,25)
  assert.ok(!('state' in board.rows[0]))
  const alice={name:a.name},bob={name:b.name}
  await call('visit',alice,second.token,403)
  await call('request',alice,second.token)
  await call('accept',alice,second.token,409)
  assert.equal((await call('friends',{},first.token)).pending,1)
  await call('accept',bob,first.token)
  const card=(await call('visit',alice,second.token)).view
  assert.deepEqual(Object.keys(card).sort(),['name','rank','hour','tenants','themes','level','position','decor','location','floors','plots','sides'].sort())
  assert.equal((await call('visit',bob,first.token)).view.name,save.planet.name)
  await close()
  await launch()
  const restored=await call('login',a)
  assert.deepEqual(restored.state,next)
  assert.equal(restored.rev,2)
  await call('remove',alice,second.token)
  await call('visit',alice,second.token,403)
  await call('logout',{},first.token)
  await call('board',{},first.token,401)
})

test('additional apartments preserve independent tenancies and redact payments for visitors', ()=>{
  const state=structuredClone(save)
  const plots=state.world.plots
  plots.push([26,1,[458,540],[[1,3,80,14,14,2],[2,-1,0,0,0,0]]],
             [26,2,[680,460],[[0,6,90,14,13,2]]])
  assert.deepEqual(inspect(state).view.plots.slice(-2),[
    [26,1,458,540,[[1,3],[2,-1]]],[26,2,680,460,[[0,6]]]])
  for (const row of [[1,3,80,14,14,2],[2,7,1000,14,14,2],[1,-1,80,14,12,2],[0,7,80,3,5,2]]) {
    plots.at(-1)[3][0]=row
    assert.throws(()=>inspect(state),/invalid_save/)
  }
})

test('public suites share furniture without exposing private logs or lease terms',()=>{
  const state=structuredClone(save)
  state.household={1:{log:['今天认识了新邻居'],mood:76}}
  const furniture=[[-5130,-917],[-340,-880],[2470,-2030],[2784,720],null,null,null,null,null,null,null]
  state.world.plots.push([26,1,[670,450],[[2,1,80,7,6,2,furniture]]])
  const view=inspect(state).view
  assert.equal(view.household,undefined)
  assert.deepEqual(view.plots.at(-1)[4],[[2,1,furniture]])
  furniture[0]=null
  assert.throws(()=>inspect(state),/invalid_save/)
})
