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
test('daily invitations remain private and accept legacy planets',()=>{
  const state=structuredClone(save)
  const before=inspect(state)
  for(const moment of [[],[1,15,6],[1,1,2]]){
    state.daybook={moment,opened:0}
    assert.deepEqual(inspect(state),before)
  }
  for(const moment of [[2,0,6],[1,16,0],[1,1,-1],[1,3,8],['1',0,5],null]){
    state.daybook={moment,opened:0}
    assert.throws(()=>inspect(state),/invalid_save/)
  }
})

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

test('branch receipts affect rankings but remain private, employees work one shift',()=>{
  const state=structuredClone(save)
  state.world.plots.push([1,2,[420,440],7])
  state.payroll.worker=[0,-1,-1]
  const branch={id:7,trade:0,level:1,daily:true,local_units:1,local_sales:48,worker:3,hours:4,prep:.25,auto_sell:true,stock:4,
    prepaid:4,batch:0,sold:2,served:0,supplies:0,remaining:0,quoted:0,tips:0,
    totals:[96,0,56,28,160,2],days:[],since:1}
  const zeros=Array(9).fill(0)
  state.commerce={earned:[32,64,0,28,0,0,0,0,0],spent:[0,48,0,0,0,0,0,0,0],last_day:zeros,
    daily:[false,false,false],local_units:z,local_sales:z,
    recent:[[1,3,'branch payroll',28]],prepaid:z,branches:[branch]}
  state.planet.totals={shop:1,sold:2}
  const {view,xp}=inspect(state)
  assert.equal(xp,48)
  assert.deepEqual(view.plots.at(-1),[1,2,420,440,7])
  assert.doesNotMatch(JSON.stringify(view),/commerce|worker|earned|payroll|spent|prepaid/)
  for (const patch of [{worker:0},{id:6},{local_sales:0},{sold:4},{prepaid:5},{trade:1}]) {
    state.commerce.branches=[{...branch,...patch}]
    assert.throws(()=>inspect(state),/invalid_save/)
  }
  state.commerce.branches=[branch]
  state.world.plots.push([2,1,[550,570],7])
  assert.throws(()=>inspect(state),/invalid_save/)
})


test('new stores and private career records survive a visit without leaking finances or routes',()=>{
  const state=structuredClone(save)
  const zeros=Array(9).fill(0)
  state.world.plots.push([27,2,[420,440],7])
  const jobs=state.careers={
    training:Array.from({length:9},()=>Array(6).fill(0)),
    rent_paid:[12,...zeros.slice(1)],aid:[28,...zeros.slice(1)],
    chairs:zeros,last_item:Array(9).fill(-1),walks:[[2,-1,7,0,410,410,.3]],routes:[[0,[7,0],false,.5]]
  }
  jobs.training[0][3]=8.5
  assert.throws(()=>inspect(state),/invalid_save/)
  state.payroll.worker=[-1,-1,-1]
  state.commerce={earned:[32,...zeros.slice(1)],spent:zeros,last_day:zeros,daily:[false,false,false],
    local_units:z,local_sales:z,recent:[],prepaid:z,branches:[]}
  const {view}=inspect(state)
  assert.deepEqual(view.plots.at(-1),[27,2,420,440,7])
  assert.doesNotMatch(JSON.stringify(view),/careers|training|walks|routes|rent_paid|aid|chairs|last_item/)
  for(const patch of [{rent_paid:[33,...zeros.slice(1)]},{training:[[]]},
    {walks:[[0,-1,7,0,410,410,.3]]},{walks:[[1,1,7,0,410,410,.3]]},{routes:[[0,[7,1],false,.4]]},{routes:[[0,[7,0],true,1]]},{routes:[...jobs.routes,...jobs.routes]}]) {
    state.careers={...jobs,...patch}
    assert.throws(()=>inspect(state),/invalid_save/)
  }
})

test('private village records enforce unique contracts and bounded farm and guest state',()=>{
  const state=structuredClone(save)
  const desk={price:1,rep:60,traffic:.4,visits:2,missed:2,extra:0,contract:1,
    shift:1,rest:2,decor:[[0,177,625]],delivered:0,tourist:0}
  const stats=state.village={sites:{'0-0':desk},fields:[[-1,0],[1,26.5],[2,28.5]],
    pantry:[3,0,0],morale:Array(9).fill(75),last_date:0,last_guest:1,meet:{},
    guest:{origin:'星星',who:5,zone:1,shop:'',paid:false,fare:0},contact:'牛奶星',journal:['约饭啦']}
  assert.doesNotMatch(JSON.stringify(inspect(state).view),/village|guest|morale|pantry|contract|牛奶星/)
  for (const patch of [{sites:{'0-0':desk,'0-1':desk}},{fields:[]},{pantry:[-1,0,0]},
    {guest:{...stats.guest,fare:25}},{sites:{'0-0':{...desk,decor:[[6,40,100]]}}}]) {
    state.village={...stats,...patch}
    assert.throws(()=>inspect(state),/invalid_save/)
  }
})

test('visits show apartment grades without private accounts, memories or planting times',()=>{
  const s=structuredClone(save)
  s.world.plots.push([26,0,[480,380],[[1,-1,0,0,0,0]]],[30,0,[720,400],[[1,28],[-1,0],[-1,0]]],[31,1,[750,350]])
  s.world.grades=[[0,2],[4,1]]
  s.estate={investment:1800,receipts:0,expenses:0,last_day:0,last_outing:1,daily_fish:0,
    days:[[1,0,0,0,1800]],celebrated:Array(9).fill(0),memories:[[1,0,2,'野餐']]}
  const {view}=inspect(s)
  assert.deepEqual(view.grades,s.world.grades)
  assert.deepEqual(view.plots[5],[30,0,720,400])
  assert.equal(view.estate,undefined)
  for (const bad of [[4,2],[5,1],[1,1],[6,2],[7,2],[4,3]]) {
    s.world.grades.push(bad)
    assert.throws(()=>inspect(s),/invalid_save/)
    s.world.grades.pop()
  }
  s.world.plots[5][3][0][0]=4
  assert.throws(()=>inspect(s),/invalid_save/)
})

test('hotel grades are public, guest lists, staff, invitations and receipts remain private',()=>{
  const state=structuredClone(save)
  const hotel={level:1,price:42,rep:82,staff:[1,-1,-1],pals:[0],book:[[1,42,24,360,1]],favorite:-1,review:'窗外风景很美',
    guests:[{origin:'牛奶星',who:2,zone:0,kind:0,cost:42,paid:false,fare:0,shop:''}]}
  state.world.plots.push([0,0,[440,420],hotel])
  const {view}=inspect(state)
  assert.deepEqual(view.plots[4],[0,0,440,420,{level:1}])
  assert.doesNotMatch(JSON.stringify(view),/牛奶星|guest|staff|pals|review|price|book|rep/)
  for (const invalid of [{level:0},{price:120},{staff:[1,2,1]},{pals:[2,2]},{guests:[{...hotel.guests[0],fare:71}]},{book:[[1,45,-9,0,1]]}]) {
    state.world.plots[4][3]={...hotel,...invalid}
    assert.throws(()=>inspect(state),/invalid_save/)
  }
  state.world.plots[4][3]=hotel
  state.world.plots.push([0,1,[940,430],{...hotel,guests:[],pals:[]}])
  assert.throws(()=>inspect(state),/invalid_save/)
})

test('hotel room and arrival survive overnight in private saves only',()=>{
  const state=structuredClone(save)
  state.home.day=state.planet.date=2
  state.home.hour=6.5
  const guest={origin:'薄荷星',who:4,zone:0,kind:0,cost:36,paid:false,fare:0,shop:'',room:201,arrival:660,span:42,day:1}
  state.village={sites:{},fields:[[-1,0],[-1,0],[-1,0]],pantry:z,morale:Array(9).fill(70),
    last_date:0,last_guest:1,meet:{},guest,contact:'',journal:[]}
  const hotel={level:1,price:36,rep:74,staff:[-1,-1,-1],pals:[],book:[[1,36,0,0,1]],favorite:-1,
    review:'',guests:[guest],service:3}
  state.world.plots.push([0,0,[440,420],hotel])
  assert.deepEqual(inspect(state).view.plots[4],[0,0,440,420,{level:1}])
  for (const patch of [{room:204},{room:202},{kind:2},{span:0},{day:3},{arrival:-2}]) {
    hotel.guests=[{...guest,...patch}]
    assert.throws(()=>inspect(state),/invalid_save/)
  }
  hotel.guests=[guest]
  state.home.hour=9
  assert.throws(()=>inspect(state),/invalid_save/)
})

test('hotel layouts, companion trips, prices and paid upgrades are private and bounded',()=>{
  const state=structuredClone(save)
  const guest={origin:'薄荷星',who:4,zone:0,kind:0,cost:36,paid:false,fare:0,shop:'',room:201,arrival:660,span:42,day:1,
    orders:{'0':[2,13],'3':[4,12]}}
  const hotel={level:2,price:36,rep:74,staff:[2,-1,-1],pals:[0,1],book:[[1,36,24,0,1]],favorite:-1,
    review:'',guests:[guest],trip_day:1,trip:[0,1,1010],prices:[10,16,13,0,12,18],menu:7,bath:1,
    extras:[[1,13,12,9,12,1,1]],served:2,stays:1,interiors:{201:[1,0,0,100,[[0,100,400,180,0]]]}}
  state.world.plots.push([0,0,[440,420],hotel])
  assert.deepEqual(inspect(state).view.plots[4],[0,0,440,420,{level:2}])
  for (const invalid of [{menu:-1},{served:1.5},{bath:3},{trip:[0,0,600]},{trip:[0,2,600]},
    {prices:[10,6,13,0,12,18]},{extras:[[1,0,1,-1,0,1,0]]},{interiors:{501:[0,0,0,100,[]]}},
    {interiors:{201:[0,0,0,100,[[10,100,400,200,0]]]}},{guests:[{...guest,orders:{'0':[4,12]}}]}]) {
    state.world.plots[4][3]={...hotel,...invalid}
    assert.throws(()=>inspect(state),/invalid_save/)
  }
})

test('resort visits show only the chosen exterior and grade, while the household and festival stay private',()=>{
  const state=structuredClone(save)
  state.home.day=state.planet.date=3
  state.friendship.pairs={1:[3,3,3],2:[1,1,3],14:[1,2,3]}
  state.planet.totals.friend=5
  state.friendship.bonds=[[0,1,2,3]]
  state.friendship.weddings=[[0,1,3]]
  const guests=[0,1,2].map(who=>({origin:'房东招待',hosted:true,who,zone:0,kind:2,cost:0,paid:false,fare:0,shop:'',room:201,arrival:600,span:42,day:3}))
  const hotel={level:1,price:36,rep:74,staff:[-1,-1,-1],pals:[],book:[[3,0,0,0,3]],favorite:-1,
    review:'',guests,skin:2,styles:[1,2],rides:[0,1],tickets:[[2,36,24]],events:[[3,-1,0,2],[2,50,3,1]]}
  state.world.plots.push([0,0,[440,420],hotel])
  const {view}=inspect(state)
  assert.deepEqual(view.plots[4],[0,0,440,420,{level:1,skin:2}])
  assert.doesNotMatch(JSON.stringify(view),/styles|events|bonds|hosted|rides|tickets|weddings|房东招待/)
  for (const patch of [{rides:[0]},{tickets:[[2,5,16]]},{skin:4},{styles:[2,2]},{events:[[3,160,1,2]]},{staff:[2,-1,-1]},
    {guests:[guests[0],guests[1],{...guests[2],hosted:false}]}]) {
    state.world.plots[4][3]={...hotel,...patch}
    assert.throws(()=>inspect(state),/invalid_save/)
  }
  state.world.plots[4][3]=hotel
  for (const invalid of [[[0,2,3]],[[1,0,4]],[[0,1,3],[1,0,3]]]) {
    state.friendship.weddings=invalid
    assert.throws(()=>inspect(state),/invalid_save/)
  }
  state.friendship.weddings=[]
  for (const bonds of [[[1,2,0,3]],[[1,0,2,4]],[[0,1,2,3],[1,0,-1,3]]]) {
    state.friendship.bonds=bonds
    assert.throws(()=>inspect(state),/invalid_save/)
  }
})

test('annex rooms follow the upgrade, share the tenant pool and expose no lease terms',()=>{
  const s=structuredClone(save)
  const vacant=()=>[0,-1,0,0,0,0]
  const west=Array.from({length:6},vacant)
  west[5]=[2,7,150,3,3,2]
  s.world.plots[0].push(west)
  const units=Array.from({length:9},vacant)
  units[8]=[1,8,150,7,7,2]
  s.world.plots.push([26,2,[500,490],units])
  s.world.grades=[[0,2],[4,2]]
  const {view}=inspect(s)
  assert.deepEqual(view.plots[0][4][5],[2,7])
  assert.deepEqual(view.plots[4][4][8],[1,8])
  for (const row of s.world.grades) {
    row[1]=1
    assert.throws(()=>inspect(s),/invalid_save/)
    row[1]=2
  }
  units[8][1]=7
  assert.throws(()=>inspect(s),/invalid_save/)
})

test('expanded passports, residents and pair matrix use a single roster size',()=>{
  const state=structuredClone(save)
  state.home.day=state.planet.date=3
  state.travellers={location:Array(15).fill(0),affection:Array(15).fill(0)}
  state.friendship={width:18,pairs:{[13*18+14]:[3,3,3],[15*18+16]:[1,2,3]},
    bonds:[[13,14,-1,3]],weddings:[[13,14,3]]}
  state.planet.totals.friend=4
  state.world.plots.push([26,0,[741,584],[[0,14,80,7,7,2]]])
  const {view}=inspect(state)
  assert.deepEqual(view.plots.at(-1)[4],[[0,14]])
  assert.equal(view.location.length,15)
  assert.ok(!view.friendship)
  state.friendship.width=12
  assert.throws(()=>inspect(state))
  state.friendship.width=18
  state.world.plots.at(-1)[3][0][1]=15
  assert.throws(()=>inspect(state))
  state.world.plots.at(-1)[3][0][1]=14
  state.travellers.affection.length=9
  assert.throws(()=>inspect(state))
})

test('neighborhood and applications remain private and reference unique, valid IDs',()=>{
  const state=structuredClone(save)
  state.world.plots.push([26,0,[741,584],[[0,-1,0,0,0,0]]])
  state.lettings={story:-1,notices:[[4,0,80,7,-1,1080,1120,[0,2],[1]]]}
  state.ecology={found:[1,0,0,0],guardian:[0,-1,-1,-1],care:[1,0,0,0],last:[1,0,0,0],
    gifts:[0,0,0,0,2],expedition:[1,1],caller:1,called:1,received:1,party_day:1,group:[0,1],history:['雪地茶会']}
  const {view}=inspect(state)
  assert.ok(!view.ecology && !view.lettings)
  for (const change of [
    d=>{d.lettings.notices[0][1]=1},
    d=>{d.lettings.notices[0][7]=[1]},
    d=>{d.ecology.care[0]=5},
    d=>{d.ecology.found[1]=1},
    d=>{d.ecology.group=[1,1]},
    d=>{d.ecology.gifts[4]=4}
  ]) {
    const copy=structuredClone(state)
    change(copy)
    assert.throws(()=>inspect(copy))
  }
})

test('lantern progress is private and follows the household',()=>{
  const state=structuredClone(save)
  state.beacon={shared:false,shade:0,stars:0,traveler:-1,replies:[-1,-1,-1],lit_day:0,folded:true}
  assert.ok(!inspect(state).view.beacon)
  for (const patch of [{stars:5},{lit_day:1},{shared:true},{traveler:99},{traveler:2,replies:[-1,2,-1]},{folded:"yes"}]) {
    assert.throws(()=>inspect({...state,beacon:{...state.beacon,...patch}}))
  }
})

function railwaySave() {
  const s=structuredClone(save)
  s.home.tenants=s.home.floors=3
  s.planet.totals={floor:2,lease:2}
  for (const k of ['rooms','lights','needs','routine']) s[k][1]=s[k][2]=s[k][0]
  s.beacon={shared:true,shade:1,stars:5,traveler:1,replies:[1,-1,-1],lit_day:1,folded:false}
  s.railway={stage:11,clues:7,echo:4,cargo:7,answers:[1,1,2,2,1],incidents:[1,5],melody:[2,0,1,0],
    turns:[0,0,0,0,0,0,0,0,0],ending:3,album:4,paid:1,folded:false}
  return s
}

test('railway saves stay private and validate progress, route and collected tickets',()=>{
  const s=railwaySave()
  assert.ok(!inspect(s).view.railway)
  assert.throws(()=>inspect({...s,beacon:undefined}))
  const vertical={...s.railway,answers:[1,2,2,2,1],pattern:1,pearl:true,turns:[0,0,0,2,0,2,0,0,0]}
  assert.ok(!inspect({...s,railway:vertical}).view.railway)
  for (const patch of [{pearl:false},{pearl:1},{pattern:2},{turns:[2,0,0,0,0,0,0,0,0]}]) {
    assert.throws(()=>inspect({...s,railway:{...vertical,...patch}}))
  }
  for (const patch of [{stage:0},{clues:6},{turns:Array(9).fill(1)},{ending:2},{answers:[2,2,2,2,2]},
    {incidents:[1,1]},{melody:[1,1,1,0]},{paid:2},{echo:0},{album:0},{cargo:3},{stage:12}]) {
    assert.throws(()=>inspect({...s,railway:{...s.railway,...patch}}))
  }
})

test('rail service balances travel spending and maintains a private, exclusive roster',()=>{
  const s=railwaySave(), zeros=Array(9).fill(0)
  s.payroll.worker=[-1,-1,-1]
  s.commerce={earned:[80,5,...zeros.slice(2)],spent:[16,...zeros.slice(1)],last_day:zeros,
    daily:[false,false,false],local_units:z,local_sales:z,recent:[],prepaid:z,branches:[]}
  const idle={level:0,reverse:false,freight:false,frequency:2,fare:2,extra:0,last:0,
    runs:0,riders:0,goods:0,income:0,wages:0,materials:0}
  const line={...idle,level:1,runs:1,wages:5,riders:1,income:6,extra:1}
  const trip={origin:0,to:1,start:1030,riders:[0],driver:1,arrived:true,visits:['蜜团点了莓果松饼'],cargo:[]}
  s.transit={lines:[line,idle,idle],trips:[trip,{},{}],bought:[1,...zeros.slice(1)],
    built:1,tickets:6,meals:10,history:[[1,1090,0,'珍珠站']]}
  assert.doesNotMatch(JSON.stringify(inspect(s).view),/transit|riders|driver|tickets|meals/)
  for (const patch of [{driver:0},{origin:1},{arrived:false},{start:900},{cargo:[4,-1,2,2]},{visits:[]}]) {
    assert.throws(()=>inspect({...s,transit:{...s.transit,trips:[{...trip,...patch},{},{}]}}),/invalid_save/)
  }
  for (const patch of [{bought:zeros},{tickets:8},{meals:9},{lines:[{...line,wages:2},idle,idle]}]) {
    assert.throws(()=>inspect({...s,transit:{...s.transit,...patch}}),/invalid_save/)
  }
  assert.throws(()=>inspect({...s,commerce:undefined}),/invalid_save/)
  assert.throws(()=>inspect({...s,payroll:{worker:[1,-1,-1]}}),/invalid_save/)
})

test('city gates respect their habitat and keep receipts and passport stamps private',()=>{
  const s=structuredClone(save)
  const zeros=Array(9).fill(0)
  s.payroll.worker=[-1,-1,-1]
  s.commerce={earned:zeros,spent:zeros,last_day:zeros,daily:[false,false,false],
    local_units:z,local_sales:z,recent:[],prepaid:z,branches:[]}
  const row=[4,0,16,0,0,0,2,0], empty=Array(8).fill(0)
  s.city={level:[1,0,0],tariff:[1,1,1],stamp:[1,0,0],turn:[34,0,0],
    totals:[row,empty,empty],book:[[[1,row]],[],[]]}
  s.world.plots.push([37,0,[1080,440]],[38,1,[860,450]],[39,2,[720,500]])
  const card=inspect(s).view
  assert.deepEqual(card.plots.at(-1),[39,2,720,500])
  assert.doesNotMatch(JSON.stringify(card),/city|stamp|tariff|book/)
  for (const patch of [{level:[3,0,0]},{stamp:[2,0,0]},{turn:[44,0,0]},{tariff:[1,4,0]},
    {totals:[empty,empty,empty]},{book:[[[1,row],[1,row]],[],[]]}]) {
    assert.throws(()=>inspect({...s,city:{...s.city,...patch}}),/invalid_save/)
  }
  s.world.plots.at(-1)[1]=0
  assert.throws(()=>inspect(s),/invalid_save/)
})

test('private travel albums reconcile shopping with unique gifts and completed trips',()=>{
  const s=railwaySave(), zero=Array(9).fill(0)
  s.payroll.worker=[-1,-1,-1]
  s.commerce={earned:[20,20,5,...zero.slice(3)],spent:[20,20,...zero.slice(2)],last_day:zero,
    daily:[false,false,false],local_units:z,local_sales:z,recent:[],prepaid:z,branches:[]}
  const idle={level:0,reverse:false,freight:false,frequency:2,fare:2,extra:0,last:0,
    runs:0,riders:0,goods:0,income:0,wages:0,materials:0}
  s.transit={lines:[{...idle,level:1,runs:1,wages:5,riders:2,income:12},idle,idle],
    trips:[{},{},{}],bought:[1,1,...zero.slice(2)],built:1,tickets:12,meals:0,history:[]}
  const totals=[2,2,8,8,20,0,0,0], empty=Array(8).fill(0)
  s.city={level:[0,1,0],tariff:[1,1,1],stamp:z,turn:z,totals:[empty,totals,empty],book:[[],[[1,totals]],[]]}
  s.world.plots.push([38,1,[760,400]])
  const card=[1,540,1,0,1,2,3,false]
  s.journey={plans:[[],[],[]],rides:[[],[],[]],shelves:[2,2,...zero.slice(2)],cards:[card]}
  assert.doesNotMatch(JSON.stringify(inspect(s).view),/journey|shelves|cards|rides/)
  for (const patch of [{shelves:zero},{cards:[card,card]},{cards:[[1,1140,1,0,1,0,3,false]]},
    {plans:[[1140,1,0,1],[],[]]},{rides:[[0,1,1,3,2,3],[],[]]}]) {
    assert.throws(()=>inspect({...s,journey:{...s.journey,...patch}}),/invalid_save/)
  }
  assert.throws(()=>inspect({...s,journey:undefined}),/invalid_save/)
})

test('social posts and letters stay private, one joint household requires one active leaseholder',()=>{
  const s=structuredClone(save)
  const zero=Array(15).fill(0)
  s.home.day=s.planet.date=4
  s.travellers={location:zero,affection:zero}
  s.friendship={width:18,pairs:{1:[4,4,3]},bonds:[[0,1,-1,3]]}
  s.planet.totals.friend=4
  s.world.plots.push([26,0,[741,584],[[0,0,80,7,7,5]]])
  const post=[4,930,4,0,1,0,0,1,2,1,2]
  const story=[0,1,3,2,4,4,0]
  s.circle={posts:[post],unseen:0,plans:[[4,1,1]],letters:[[2,0,1,3,1]],stories:[story],
    visits:zero,keeps:zero,given:zero,parties:zero,photos:zero,milestones:zero}
  assert.doesNotMatch(JSON.stringify(inspect(s).view),/circle|posts|plans|letters|stories|milestones/)
  for (const patch of [{posts:Array(49).fill(post)},{posts:[[...post.slice(0,10),4]]},{plans:[[5,1,1]]},
    {letters:[[2,0,1,0,1]]},{stories:[[0,1,3,1,3,3,0]]},{stories:[story,story]},
    {stories:[[0,1,3,2,4,4,1]]},{stories:[[0,1,3,2,4,0,0]]},{milestones:[3,...zero.slice(1)]}]) {
    assert.throws(()=>inspect({...s,circle:{...s.circle,...patch}}),/invalid_save/)
  }
  s.world.plots.at(-1)[3].push([1,1,110,7,7,5])
  assert.throws(()=>inspect(s),/invalid_save/)
})

test('home upgrades, unfinished activities and deposits survive privately with a real lease and wallet',()=>{
  const s=structuredClone(save)
  const zero=Array(15).fill(0), needs=Array(18).fill(90)
  s.home.day=s.planet.date=4
  s.travellers={location:zero,affection:zero}
  s.friendship={width:18,pairs:{1:[4,4,3]},bonds:[[0,1,-1,3]],weddings:[[0,1,4]]}
  s.planet.totals.friend=4
  s.world.plots.push([26,0,[741,584],[[0,0,80,7,7,5]]])
  s.payroll.worker=[-1,-1,-1]
  const deposits=[5,5,...zero.slice(2)]
  s.commerce={earned:deposits,spent:deposits,last_day:zero,daily:[false,false,false],
    local_units:z,local_sales:z,recent:[],prepaid:z,branches:[]}
  const tasks=Array.from({length:18},()=>[])
  tasks[0]=[6,5420,5445]
  s.living={units:[[4,0,1],[-1,0,4]],clean:needs,company:needs,health:needs,outfit:Array(18).fill(0),
    deposits,tasks,hearts:[[0,1,3,0,0,10,4,0]]}
  assert.doesNotMatch(JSON.stringify(inspect(s).view),/living|units|tasks|deposits|hearts|clean/)
  for (const patch of [{units:[]},{units:[[4,0,2],[4,0,1]]},{units:[[4,1,1]]},{units:[[-1,2,4]]},
    {tasks:[[6,5400,5425],...tasks.slice(1)]},{tasks:[[7,5420,5445],...tasks.slice(1)]},
    {deposits:zero},{clean:zero},{hearts:[[0,1,3,0,0,15,4,0]]}]) {
    assert.throws(()=>inspect({...s,living:{...s.living,...patch}}),/invalid_save/)
  }
})

test('community receipts match each wallet, duplicate guests and malformed chats are rejected',()=>{
  const s=structuredClone(save)
  const zero=Array(15).fill(0), needs=Array(18).fill(80)
  s.home.day=s.planet.date=4
  s.travellers={location:zero,affection:zero}
  s.friendship.width=18
  s.payroll.worker=[-1,-1,-1]
  const costs=[48+6+240,...zero.slice(1)]
  s.commerce={earned:costs,spent:costs,last_day:zero,daily:[false,false,false],
    local_units:z,local_sales:z,recent:[],prepaid:z,branches:[]}
  s.living={units:[],clean:needs,company:needs,health:needs,outfit:Array(18).fill(0),
    deposits:zero,tasks:Array.from({length:18},()=>[]),hearts:[]}
  const message=[4,18,0,6,0,1,1]
  s.community={owned:[1,...zero.slice(1)],moves:[2,...zero.slice(1)],bought:[3,...zero.slice(1)],
    last:90,snacks:[[1,0,0],...zero.slice(1).map(()=>z)],messages:[message],scene:[3,5400,5452,0,2]}
  assert.doesNotMatch(JSON.stringify(inspect(s).view),/community|owned|moves|snacks|messages|scene/)
  for(const patch of [{owned:zero},{moves:zero},{bought:zero},{snacks:[]},{last:91},{scene:[3,5400,5452,1,1]},
    {scene:[3,5339,5391,1]},{messages:[[4,19,0,6,0,0,0]]},{messages:[[4,18,0,6,2,0,0]]}]) {
    assert.throws(()=>inspect({...s,community:{...s.community,...patch}}),/invalid_save/)
  }
})

test('life chapters verify professional hours, reserved pay and dated family milestones privately',()=>{
  const s=structuredClone(save)
  const row=v=>[v,...Array(14).fill(0)], zero=row(0), needs=Array(18).fill(90)
  s.home.day=s.planet.date=12
  s.travellers={location:zero,affection:zero}
  s.friendship={width:18,pairs:{1:[4,4,3]},bonds:[[0,1,-1,3]],weddings:[[0,1,4]]}
  s.planet.totals.friend=4
  s.payroll.worker=[-1,-1,-1]
  const deposits=[20,20,...zero.slice(2)]
  s.commerce={earned:[50,20,...zero.slice(2)],spent:deposits,last_day:zero,daily:[false,false,false],
    local_units:z,local_sales:z,recent:[],prepaid:z,branches:[]}
  const skills=x=>Array.from({length:15},(_,i)=>[i?0:x,0,0,0,0,0])
  s.careers={training:skills(48),chairs:zero,last_item:zero,rent_paid:zero,aid:zero,routes:[]}
  s.living={units:[],clean:needs,company:needs,health:needs,outfit:Array(18).fill(0),
    deposits,tasks:Array.from({length:18},()=>[]),hearts:[[0,1,3,0,0,0,12,0]]}
  const family=[0,1,5,6,12,9]
  s.chapters={titles:skills(3),reserve:row(30),saving:row(8),retired:row(12),families:[family],last:12}
  assert.doesNotMatch(JSON.stringify(inspect(s).view),/chapters|families|saving|reserve|retired|titles/)
  for(const patch of [{families:[family,family]},{families:[[0,1,3,0,0,0]]},{families:[[0,1,11,3,12,9]]},
    {families:[[0,1,0,0,0,2]]},{families:[[1,0,5,2,6,0]]},{reserve:row(31)},{saving:row(11)},
    {retired:row(9)},{last:13},{titles:skills(4)}]) {
    assert.throws(()=>inspect({...s,chapters:{...s.chapters,...patch}}),/invalid_save/)
  }
  assert.throws(()=>inspect({...s,careers:{...s.careers,training:skills(47)}}),/invalid_save/)
  assert.throws(()=>inspect({...s,payroll:{worker:[0,-1,-1]}}),/invalid_save/)
  assert.throws(()=>inspect({...s,living:{...s.living,hearts:[[0,1,3,0,0,5,12,0]]}}),/invalid_save/)
})

test('garden beds round-trip while rent relief stays private and requires three prior collections',()=>{
  const s=structuredClone(save)
  const row=v=>[v,...Array(14).fill(0)], zero=row(0)
  s.home.day=s.planet.date=5
  s.travellers={location:zero,affection:zero}
  s.friendship.width=18
  s.payroll.worker=[-1,-1,-1]
  s.commerce={earned:zero,spent:zero,last_day:zero,daily:[false,false,false],
    local_units:z,local_sales:z,recent:[],prepaid:z,branches:[]}
  s.careers={training:Array.from({length:15},()=>[0,0,0,0,0,0]),chairs:zero,last_item:zero,
    rent_paid:zero,aid:zero,routes:[],rent_days:row(4),relief:row(56)}
  for(const kind of [40,41,42,43,44,45]) s.world.plots.push([kind,(kind-40)%3,[500,550]])
  const card=inspect(s).view
  assert.doesNotMatch(JSON.stringify(card),/relief|rent_days/)
  for(const patch of [{rent_days:row(3)},{rent_days:row(6)},{relief:row(-1)},{relief:[]}]) {
    assert.throws(()=>inspect({...s,careers:{...s.careers,...patch}}),/invalid_save/)
  }
  assert.deepEqual(card.plots.slice(-3).map(p=>p[0]),[43,44,45])
  s.world.plots.at(-1)[0]=46
  assert.throws(()=>inspect(s),/invalid_save/)
})
