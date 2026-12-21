// Private saves and public visits deliberately have different schemas.
export class Problem extends Error {
  constructor(status, code) { super(code); this.status = status }
}
export function requireThat(ok, code = 'invalid_save', status = 422) {
  if (!ok) throw new Problem(status, code)
}
const range = (v, lo, hi) => Number.isFinite(v) && v >= lo && v <= hi
const integer = (v, lo = 0, hi = 100000000) => Number.isInteger(v) && range(v, lo, hi)
const list = (a, n, test) => Array.isArray(a) && a.length === n && a.every(v => test(v))
const ints = (a, n, min, max) => list(a, n, v => integer(v, min, max))
const record = v => v && typeof v === 'object' && !Array.isArray(v)
const sum = a => a.reduce((x,y) => x+y, 0)
const points = {floor:50, lease:45, wish:25, shop:40, sold:4, friend:12, travel:8, lift:40, design:20, care:10}

// Return only the non-store portion of wallet spending. Neither passenger
// manifests nor the operator's ledger belong to the public planet view.
function validateTransit(save,count,working) {
  const t=save.transit
  if (t===undefined) return 0
  const {day,hour}=save.home, now=Math.floor(hour*60)
  requireThat(save.railway?.album>0 && record(t) && list(t.lines,3,record) && list(t.trips,3,record))
  requireThat(ints(t.bought,count,0,day) && Array.isArray(t.history) && t.history.length<=36)
  const note=v=>typeof v==='string' && v.length<=80
  for (const r of t.history) {
    requireThat(Array.isArray(r) && r.length===4 && integer(r[0],1,day) &&
      integer(r[1],0,1439) && integer(r[2],0,2) && note(r[3]))
  }
  for (const row of [...(save.careers?.routes??[]),...(save.careers?.walks??[])]) working.add(row[0])
  for (const p of save.world.plots) {
    if (p[0]!==0 || !record(p[3])) continue
    for (const a of p[3].guests) if (a.hosted) working.add(a.who)
    for (const who of p[3].trip?.slice(0,2)??[]) working.add(who)
  }
  let built=0, income=0, riders=0
  for (const [i,l] of t.lines.entries()) {
    requireThat(typeof l.reverse==='boolean' && typeof l.freight==='boolean' && integer(l.level,0,3) &&
      integer(l.frequency,0,3) && integer(l.fare,0,3) && integer(l.extra,0,day) && integer(l.last,0,day*1440+now))
    const seats=l.level*2
    requireThat(integer(l.runs,0,l.level?day*4:0) && integer(l.riders,0,seats*l.runs) &&
      l.wages===5*l.runs && integer(l.goods,0,seats*l.runs) && integer(l.materials,0,1e12) &&
      integer(l.income,0,10*l.riders))
    if (l.level) built++
    income+=l.income
    riders+=l.riders
    const trip=t.trips[i]
    if (!Object.keys(trip).length) continue
    const next=(i+1)%3
    requireThat(l.runs && trip.origin===(l.reverse?next:i) && trip.to===(l.reverse?i:next))
    requireThat(integer(trip.start,360,1259) && range(now-trip.start,0,179) && trip.arrived===(now-trip.start>=60))
    const ids=trip.riders
    requireThat(Array.isArray(ids) && ids.length<=Math.min(seats,l.riders) &&
      ids.every(id=>t.bought[id]===day) && list(trip.visits,trip.arrived?ids.length:0,note))
    for (const id of [...ids,trip.driver]) {
      requireThat(integer(id,0,count-1) && !working.has(id))
      working.add(id)
    }
    const cargo=trip.cargo
    requireThat(Array.isArray(cargo) && (ids.length || cargo.length))
    if (cargo.length) {
      const [job,from,to,n]=cargo
      requireThat(cargo.length===4 && integer(job,0,5) && integer(from,-1) && integer(to) &&
        integer(n,1,seats) && (from>=0 || [0,0,2,2,1,1][job]===trip.origin))
    }
  }
  requireThat(t.built===built && t.tickets===income && integer(t.meals,0,riders*30))
  return t.tickets+t.meals
}

// An attraction may have several gates on a map. Only the district register
// is authoritative. Room and store sales are already in their own ledgers.
function validateCity(save) {
  const c=save.city
  if (c===undefined) return 0
  const {day,hour}=save.home
  requireThat(record(c) && ints(c.level,3,0,3) && ints(c.tariff,3,0,3) && ints(c.stamp,3,0,day))
  requireThat(ints(c.turn,3,0,24*day+Math.floor(hour)) && list(c.totals,3,Array.isArray) && list(c.book,3,Array.isArray))
  function entry(row,days) {
    requireThat(ints(row,8,0,1e12))
    const [visits,rail,gate,local,shop,rooms,cost,beds]=row
    requireThat(rail<=visits && rail<=15*days && visits-rail<=27*days &&
      local<=rail*12 && gate>=local && gate-local<=(visits-rail)*12 && gate%4===0 && local%4===0)
    requireThat(shop<=visits*196+rail*12 && cost<=12*days && beds<=Math.min(3*days,visits-rail) && range(rooms,24*beds,84*beds))
  }
  let spent=0, riders=0
  for (const [z,total] of c.totals.entries()) {
    entry(total,day)
    const rows=c.book[z]
    requireThat(rows.length<=7 && (!c.turn[z] || (c.turn[z]>=34 && [10,15,20].includes(c.turn[z]%24))))
    if (!c.level[z]) requireThat(!c.turn[z] && !c.stamp[z] && !sum(total) && !rows.length)
    else requireThat(total[0]>=[0,6,18][c.level[z]-1])
    let previous=day+1
    const accounted=Array(8).fill(0)
    for (const row of rows) {
      requireThat(Array.isArray(row) && row.length===2 && integer(row[0],1,previous-1))
      previous=row[0]
      entry(row[1],1)
      row[1].forEach((n,k)=>accounted[k]+=n)
    }
    requireThat(accounted.every((n,k)=>rows.length===7?n<=total[k]:n===total[k]))
    spent+=total[3]
    riders+=total[1]
  }
  requireThat(riders<=(save.transit?.lines.reduce((n,line)=>n+line.riders,0)??0))
  return spent
}

// Once-only purchases move from the bag to the shelf on return. Count
// both places exactly once, independently of the rolling postcard archive.
function validateJourney(save,count,working) {
  const j=save.journey
  if (j===undefined) return 0
  const t=save.transit, city=save.city
  requireThat(t && city && record(j) && list(j.plans,3,Array.isArray) && list(j.rides,3,Array.isArray))
  requireThat(ints(j.shelves,count,0,7) && Array.isArray(j.cards) && j.cards.length<=36)
  const {day,hour}=save.home, now=Math.floor(hour*60)
  const inventory=[...j.shelves], photos=[0,0,0], seen=new Set()
  for (const [i,q] of j.plans.entries()) {
    const l=t.lines[i], ride=j.rides[i], trip=t.trips[i]
    if (q.length) {
      const [due,z,a,b]=q
      requireThat(ints(q,4,0,1440) && [540,840,1140].slice(0,l.frequency).includes(due) &&
        range(due-now,1,40) && l.level && !Object.keys(trip).length && z===(l.reverse?i:(i+1)%3) &&
        city.level[z] && save.railway.ending && save.world.plots.some(p=>p[0]===37+z))
      for (const who of [a,b]) {
        requireThat(integer(who,0,count-1) && !working.has(who) && t.bought[who]<day)
        working.add(who)
      }
    }
    if (ride.length) {
      const [a,b,z,entered,pose,gifts]=ride
      const age=now-trip.start
      requireThat(ints(ride,6,-1,count-1) && trip.riders?.length>=2 && a===trip.riders[0] &&
        b===trip.riders[1] && z===trip.to && entered===(trip.arrived?3:0))
      requireThat((age<78?pose===-1:integer(pose,0,2)) && (age<100?gifts===-1:integer(gifts,0,3)))
      if (pose>=0) photos[z]++
      if (gifts>0) for (const [n,id] of [a,b].entries()) {
        if (!(gifts&(1<<n))) continue
        requireThat(!(inventory[id]&(1<<z)))
        inventory[id]|=1<<z
      }
    }
  }
  for (const card of j.cards) {
    requireThat(Array.isArray(card) && card.length===8 && typeof card[7]==='boolean')
    const [date,start,z,a,b,pose,gifts]=card
    requireThat(integer(date,1,day) && integer(start,360,1259) && (date<day || start+180<=now) &&
      integer(z,0,2) && integer(a,0,count-1) && integer(b,0,count-1) && a!==b &&
      integer(pose,0,2) && integer(gifts,0,3))
    photos[z]++
    for (const [n,id] of [a,b].entries()) {
      requireThat(!seen.has(date+'-'+id) && (!(gifts&(1<<n)) || j.shelves[id]&(1<<z)))
      seen.add(date+'-'+id)
    }
  }
  let spending=0
  for (const [z,price] of [8,10,12].entries()) {
    const purchases=inventory.filter(mask=>mask&(1<<z)).length
    requireThat(Math.max(purchases,2*photos[z])<=city.totals[z][1] && purchases*price<=city.totals[z][4])
    spending+=purchases*price
  }
  return spending
}

// Store IDs belong to the map. Shift details, wallets and receipts stay private.
// Recompute all off-register costs from purchases. The friend view never includes chats.
function communityCosts(save,count) {
  const c=save.community
  if (c===undefined) return 0
  const {day,hour}=save.home
  const now=(day-1)*1440+Math.floor(hour*60+.00001)
  requireThat(record(c) && count===15 && record(save.living))
  requireThat(ints(c.owned,count,0,7) && ints(c.moves,count,0,5) && ints(c.bought,count,0,day))
  requireThat(integer(c.last,0,Math.floor(now/60)) && list(c.snacks,count,r=>ints(r,3,0,day) && sum(r)<=day))
  let spent=0
  for(let i=0;i<count;i++) {
    const mask=c.owned[i]
    requireThat(!!mask===!!c.bought[i])
    const bill=(mask&1?48:0)+(mask&2?24:0)+(mask&4?36:0)+[0,60,240,380,540,780][c.moves[i]]+
      c.snacks[i][0]*6+c.snacks[i][1]*8+c.snacks[i][2]*12
    requireThat(bill+(save.living.deposits?.[i]??0)<=save.commerce.spent[i])
    spent+=bill
  }
  requireThat(Array.isArray(c.messages) && c.messages.length<=48)
  let previous=now
  for(const r of c.messages) {
    requireThat(ints(r,7,0,Math.max(day,23)))
    const [d,h,who,kind,detail,answer,read]=r
    const when=(d-1)*1440+h*60
    requireThat(d>=1 && h<24 && when<=previous && who<count && kind<=11)
    requireThat(detail<=[3,2,0,4,14,0,2,0,2,5,5,14][kind] && answer<=2 && read<=1 && (!answer || read))
    if(kind===1) requireThat(c.owned[who] & (1<<detail))
    if(kind===2 && answer===1) requireThat(c.moves[who]>0)
    if(kind===3) requireThat(c.moves[who]>0 && detail>0)
    if(kind===4 || kind===11) requireThat(who!==detail)
    if(kind===6) requireThat(c.snacks[who][detail]>0)
    previous=when
  }
  requireThat(Array.isArray(c.scene))
  if(c.scene.length) {
    const [k,start,end,...ids]=c.scene
    requireThat(integer(k,1,3) && integer(start,0,now) && integer(end,now+1,now+52) && end-start===(k===1?48:52))
    requireThat(ids.length>=1 && ids.length<=3 && (k!==1 || ids.length===2))
    requireThat(ints(ids,ids.length,0,count-1) && new Set(ids).size===ids.length)
  }
  return spent
}

function commerce(save,sites,count) {
  const c=save.commerce
  if (c===undefined) {
    requireThat(save.community===undefined && save.careers===undefined && save.transit===undefined && save.city===undefined && save.journey===undefined)
    return [0,0]
  }
  requireThat(record(c) && Array.isArray(c.branches) && c.branches.length<=sites.size)
  requireThat(ints(c.prepaid,3,0,12) && c.prepaid.every((n,i)=>n<=save.town.stock[i]))
  requireThat(ints(c.earned,count,0,1e12) && ints(c.spent,count,0,1e12) && ints(c.last_day,count,0,save.home.day))
  requireThat(c.spent.every((n,i)=>n<=c.earned[i]) && Array.isArray(c.recent) && c.recent.length<=12)
  for (const row of c.recent) {
    requireThat(Array.isArray(row) && row.length===4 && integer(row[0],1,save.home.day) &&
      integer(row[1],0,count-1) && typeof row[2]==='string' && row[2].length<30 && integer(row[3],-1e6,1e6))
  }
  requireThat(list(c.daily,3,v=>typeof v==='boolean') && ints(c.local_units,3,0,1e9) && ints(c.local_sales,3,0,1e12))
  requireThat(c.local_units.every((n,i)=>n<=save.town.sold[i]))
  let purchases=sum(c.local_sales)
  if (save.careers!==undefined) {
    const jobs=save.careers
    if(jobs?.rent_days!==undefined || jobs?.relief!==undefined) {
      requireThat(ints(jobs.rent_days,count,0,save.home.day) && ints(jobs.relief,count,0,1e12))
      requireThat(jobs.relief.every((n,i)=>!n || jobs.rent_days[i]>3))
    }
    requireThat(record(jobs) && list(jobs.training,count,skills=>list(skills,6,v=>range(v,0,1e8))))
    requireThat(ints(jobs.chairs,count,0,3) && ints(jobs.last_item,count,-1,5))
    requireThat(ints(jobs.rent_paid,count,0,1e12) && ints(jobs.aid,count,0,1e12))
    requireThat(jobs.rent_paid.every((n,i)=>n+c.spent[i]<=c.earned[i]))
    requireThat(Array.isArray(jobs.routes) && jobs.routes.length<=count)
    const seen=new Set()
    const walks=jobs.walks??[]
    requireThat(Array.isArray(walks) && walks.length<=count)
    for (const row of walks) {
      requireThat(Array.isArray(row) && row.length===7)
      const [who,peer,kind,z,x,y,t]=row
      requireThat(integer(who,0,count-1) && !seen.has(who) && integer(peer,-1,count-1) && peer!==who &&
        integer(kind,0,39) && integer(z,0,2) && range(x,0,5760) && range(y,0,3240) && range(t,0,1) && t<1)
      seen.add(who)
    }
    for (const row of jobs.routes) {
      requireThat(Array.isArray(row) && row.length===4 && integer(row[0],0,count-1) && !seen.has(row[0]))
      seen.add(row[0])
      const leg=row[1]
      requireThat(Array.isArray(leg) && [2,3].includes(leg.length) && integer(leg[0]) && integer(leg[1],0,2))
      requireThat(leg[0]===0 || sites.get(leg[0])%3===leg[1])
      requireThat(leg.length===2 || integer(leg[2],-1,5))
      requireThat(typeof row[2]==='boolean' && range(row[3],0,1) && row[3]<1)
    }
  }
  const working=new Set()
  for (const p of save.world.plots) {
    if (p[0]===0 && record(p[3])) for (const who of p[3].staff) if (who!==-1) working.add(who)
  }
  function assign(id) {
    requireThat(integer(id,-1,count-1) && !working.has(id))
    if (id!==-1) working.add(id)
  }
  requireThat(ints(save.payroll.worker,3,-1,count-1))
  save.payroll.worker.forEach(assign)
  let levels=0, units=0
  for (const s of c.branches) {
    requireThat(record(s) && sites.has(s.id) && sites.get(s.id)===s.trade)
    sites.delete(s.id)
    requireThat(integer(s.level,1,3) && integer(s.stock,0,12) && integer(s.prepaid,0,s.stock))
    requireThat(integer(s.sold,0,1e9) && integer(s.batch,0,s.level+1) && integer(s.served,0,s.batch))
    requireThat(integer(s.tips,0,96) && integer(s.quoted,0,784) && integer(s.supplies,0,152) &&
      range(s.remaining,0,1.75) && integer(s.since,0,save.home.day))
    requireThat(typeof s.daily==='boolean' && integer(s.local_units,0,s.sold) && integer(s.local_sales,0,1e12))
    purchases+=s.local_sales
    assign(s.worker)
    requireThat(range(s.hours,0,8) && (s.hours>0)===(s.worker>=0) && range(s.prep,0,1) && typeof s.auto_sell==='boolean')
    requireThat(ints(s.totals,6,0,1e12) && s.totals[5]===s.sold && Array.isArray(s.days) && s.days.length<=7)
    for (const item of s.days) {
      requireThat(Array.isArray(item) && item.length===2 && integer(item[0],1,save.home.day) && ints(item[1],6,0,1e12))
    }
    levels+=s.level
    units+=s.sold
  }
  if(save.living!==undefined) {
    requireThat(ints(save.living?.deposits,count,0,save.home.day*5))
    purchases+=sum(save.living.deposits)
  }
  requireThat(purchases+communityCosts(save,count)+validateTransit(save,count,working)+validateCity(save)+validateJourney(save,count,working)===sum(c.spent))
  return [levels,units]
}

// Only the private save contains contracts, farm contents, visits and meals.
function validateBonds(b,day,count) {
  const vows=b.weddings??[]
  requireThat(Array.isArray(vows) && vows.length<=Math.floor(count/2))
  const married=new Set()
  for (const r of vows) {
    requireThat(ints(r,3,0,Math.max(day,count-1)) && Array.isArray(b.bonds))
    const [a,c,date]=r
    requireThat(date<=day && !married.has(a) && b.bonds.some(p=>Array.isArray(p) && p[3]<=date &&
      ((a===p[0] && c===p[1]) || (a===p[1] && c===p[0]))))
    married.add(a)
    married.add(c)
  }
  if (b.bonds===undefined) return
  requireThat(Array.isArray(b.bonds) && b.bonds.length<=Math.floor(count/2))
  const linked=new Set()
  const days=(a,c)=>b.pairs[Math.min(a,c)*(count+3)+Math.max(a,c)]?.[0]??0
  for (const row of b.bonds) {
    requireThat(ints(row,4,-1,Math.max(day,count-1)))
    const [a,c,third,since]=row
    requireThat(integer(a,0,count-1) && integer(c,0,count-1) && integer(third,-1,count-1) &&
      integer(since,1,day) && days(a,c)>=3)
    if (third>=0) requireThat(days(a,third)>0 && days(c,third)>0)
    for (const who of [a,c,third]) {
      if (who<0) continue
      requireThat(!linked.has(who))
      linked.add(who)
    }
  }
}

function hotelServices(inn,day,occupied) {
  const rides=inn.rides??[]
  requireThat(Array.isArray(rides) && rides.length<=2 && rides.every(k=>integer(k,0,1)) &&
    rides.length===new Set(rides).size)
  const tickets=inn.tickets??[]
  requireThat(Array.isArray(tickets) && tickets.length<=7)
  for (const r of tickets) {
    requireThat(ints(r,3,0,1000000) && integer(r[0],1,day))
    for (const [i,fee] of [12,8].entries()) {
      requireThat(!r[i+1] || (rides.includes(i) && r[i+1]<=12*fee && r[i+1]%fee===0))
    }
  }
  const styles=inn.styles===undefined?[]:inn.styles
  requireThat(Array.isArray(styles) && styles.length<=4 && styles.every(x=>integer(x,1,4)) &&
    new Set(styles).size===styles.length && (inn.skin===undefined || inn.skin===0 || styles.includes(inn.skin)))
  if (inn.events!==undefined) {
    requireThat(Array.isArray(inn.events) && inn.events.length<=7)
    for (const row of inn.events) {
      requireThat(ints(row,4,-1,1000000))
      const [date,income,count,lights]=row
      requireThat(integer(date,1,day) && integer(count,0,12) && integer(lights,0,3) &&
        (income===count*14+lights*8 || (date===day && income===-1)))
    }
  }
  for (const key of ['served','stays','trip_day']) requireThat(inn[key]===undefined || integer(inn[key],0,key==='trip_day'?day:100000000))
  const menu=inn.menu===undefined?0:inn.menu
  const bath=inn.bath===undefined?0:inn.bath
  requireThat(integer(menu,0,7) && integer(bath,0,inn.level>=2?2:0))
  const costs=[3,6,5,0,4,7]
  if (inn.prices!==undefined)
    requireThat(Array.isArray(inn.prices) && inn.prices.length===6 && inn.prices.every((x,i)=>i===3?x===0:integer(x,costs[i]+1,30)))
  if (inn.extras!==undefined) requireThat(Array.isArray(inn.extras) && inn.extras.length<=7 &&
    inn.extras.every(r=>ints(r,7,0,100000000) && integer(r[0],1,day)))
  if (inn.interiors!==undefined) {
    requireThat(record(inn.interiors))
    const keys=Array.from({length:[1,3,6,12][inn.level]},(_,i)=>String(201+100*Math.floor(i/3)+i%3))
    for (const [room,d] of Object.entries(inn.interiors)) {
      requireThat(keys.includes(room) && Array.isArray(d) && d.length===5 &&
        integer(d[0],0,2) && integer(d[1],-250,250) && integer(d[2],-115,20) && integer(d[3],65,100))
      requireThat(Array.isArray(d[4]) && d[4].length<=10 && d[4].every(o=>
        Array.isArray(o) && o.length===5 && integer(o[0],0,8) && integer(o[1],0,1440) &&
        integer(o[2],90,712) && integer(o[3],80,340) && integer(o[4],0,1)))
    }
  }
  if (inn.trip!==undefined) {
    requireThat(inn.trip_day===day && ints(inn.trip,3,0,1200) && inn.trip[2]>=480)
    for (const who of inn.trip.slice(0,2)) {
      requireThat(inn.pals.includes(who) && !occupied.has(who))
      occupied.add(who)
    }
  }
  for (const a of inn.guests) {
    if (!record(a) || a.orders===undefined) continue
    requireThat(record(a.orders))
    for (const [slot,o] of Object.entries(a.orders)) {
      requireThat(['0','1','2','3'].includes(slot) && ints(o,2,-1,30))
      if (o[0]===-1 && o[1]===0) continue
      requireThat((slot==='3'?[4,5]:[0,1,2]).includes(o[0]) && o[1]>costs[o[0]])
    }
  }
}

function village(save,count) {
  const v=save.village
  if (v===undefined) return
  const day=save.home.day
  const short=(s,n)=>typeof s==='string' && [...s].length<=n && !/[\p{C}]/u.test(s)
  requireThat(record(v) && record(v.sites) && record(v.meet) && record(v.guest))
  requireThat(ints(v.pantry,3,0,99) && ints(v.morale,count,0,100))
  requireThat(list(v.fields,3,row=>Array.isArray(row) && row.length===2 &&
    integer(row[0],-1,2) && range(row[1],0,day*24+10)))
  requireThat(integer(v.last_date,0,day) && integer(v.last_guest,0,day) && short(v.contact,10))
  requireThat(Array.isArray(v.journal) && v.journal.length<=8 && v.journal.every(row=>short(row,100)))
  const outlets=new Map(save.town.sold.map((n,i)=>['0-'+i,n]))
  for (const shop of save.commerce?.branches||[]) outlets.set(shop.id+'-'+shop.trade%3,shop.sold)
  const employees=new Set()
  for (const [k,s] of Object.entries(v.sites)) {
    requireThat(outlets.has(k) && record(s) && integer(s.price,0,2) && integer(s.rep,20,100))
    requireThat(range(s.traffic,0,1) && integer(s.visits,0,1e9) && integer(s.missed,0,s.visits))
    requireThat(integer(s.extra,0,outlets.get(k)) && integer(s.tourist,0,day*(save.city?24:15)) && s.extra===s.visits-s.missed+s.tourist)
    requireThat(integer(s.contract,-1,count-1) && integer(s.shift,0,1) && integer(s.rest,0,day+1))
    if (s.contract>=0) {
      requireThat(!employees.has(s.contract))
      employees.add(s.contract)
    }
    requireThat(integer(s.delivered,0,1e9) && Array.isArray(s.decor) && s.decor.length<=12)
    for (const a of s.decor) requireThat(ints(a,3,0,975) && a[0]<=5 && a[2]<=766)
  }
  const m=v.meet
  if (Object.keys(m).length) {
    requireThat(v.last_date===day && integer(m.id) && integer(m.slot,0,2) && outlets.has(m.id+'-'+m.slot))
    requireThat(ints(m.ids,2,0,count-1) && m.ids[0]!==m.ids[1] && range(m.start,(day-1)*24,day*24))
    requireThat(integer(m.price,0,196) && typeof m.treat==='boolean' && typeof m.gift==='boolean' && typeof m.sat==='boolean')
  }
  const g=v.guest
  if (Object.keys(g).length) {
    requireThat((v.last_guest===day || (v.last_guest===day-1 && save.home.hour<9)) && short(g.origin,10) && integer(g.who,0,count-1) && integer(g.zone,0,2))
    requireThat(typeof g.paid==='boolean' && short(g.shop,40) && integer(g.fare,0,196) && g.paid===(g.fare>0))
  }
}

// Notices and family records are private. Resolve room indices against the
// submitted world, never against the reduced public postcard.
function validateNeighborhood(save,count) {
  const {home:h,lettings:r,ecology:e}=save
  if (r!==undefined) {
    requireThat(record(r) && Array.isArray(r.notices) && r.notices.length<=save.world.plots.length*9)
    requireThat(r.story===-1 || (r.story===h.tenants && h.tenants<h.floors))
    const seen=new Set()
    const now=Math.floor(((h.day-1)*24+h.hour)*60+1e-5)
    for (const row of r.notices) {
      requireThat(Array.isArray(row) && row.length===9)
      const [plot,floor,price,term,region,posted,next,ids,declined]=row
      requireThat(integer(plot,0,save.world.plots.length-1) && integer(floor,0,8))
      const building=save.world.plots[plot]
      requireThat([0,26].includes(building[0]) && building[3]?.[floor]?.[1]===-1)
      const id=9*plot+floor
      requireThat(!seen.has(id))
      seen.add(id)
      const base=[80,110,150][floor%3]
      requireThat(integer(price,base-30,base+60) && price%5===0 && [3,7,14].includes(term) && integer(region,-1,2))
      requireThat(integer(posted,0,now) && integer(next,posted,now+30))
      requireThat(Array.isArray(ids) && ids.length<=4 && Array.isArray(declined) && declined.length<=count)
      const all=ids.concat(declined)
      requireThat(all.every(i=>integer(i,0,count-1)) && new Set(all).size===all.length)
    }
  }
  if (e===undefined) return
  requireThat(record(e) && ints(e.found,4,0,h.day) && ints(e.guardian,4,-1,count-1))
  const hosts=e.guardian.filter(i=>i>=0)
  requireThat(new Set(hosts).size===hosts.length && ints(e.care,4,0,5) && ints(e.last,4,0,h.day))
  requireThat(e.found.every((d,i)=>d ? Math.floor((d-1)/7)%4===i && e.care[i]<=h.day-d+1 :
    e.guardian[i]===-1 && !e.care[i] && !e.last[i]))
  requireThat(ints(e.expedition,2,0,h.day) && ints(e.gifts,5,0,h.day*3) && sum(e.gifts)<=h.day*3)
  requireThat(integer(e.called,0,h.day) && integer(e.received,0,e.called) && integer(e.caller,-1,count-1))
  requireThat(integer(e.party_day,0,h.day) && Array.isArray(e.group) && e.group.length<=4 &&
    e.group.every(n=>integer(n,0,count-1)) && new Set(e.group).size===e.group.length)
  requireThat(Array.isArray(e.history) && e.history.length<=6 && e.history.every(s=>typeof s==='string' && s.length<80))
}

// v0.30 saves use the horizontal route. A half-turn preserves straight pieces.
function validateRailway(r,day,lit) {
  requireThat(lit>0 && record(r) && integer(r.stage,0,11) && typeof r.folded==='boolean')
  const k=r.stage
  requireThat(integer(r.album,0,7) && integer(r.paid,0,day) && (!r.paid || r.album))
  requireThat(ints(r.answers,5,0,2) && r.answers.every((a,i)=>(a>0)===(k>[2,4,6,7,9][i])))
  requireThat(ints(r.incidents,k?2:0,0,5) && (!k || r.incidents[0]!==r.incidents[1]))
  requireThat(ints(r.melody,k?4:0,0,2))
  if (k) requireThat(new Set(r.melody.slice(0,3)).size===3 && r.melody[2]!==r.melody[3])
  for (const [key,step,max] of [['clues',1,7],['echo',3,4],['cargo',5,7]]) {
    requireThat(integer(r[key],k>step?max:0,k<step?0:max))
  }
  requireThat(ints(r.turns,9,0,3))
  requireThat(r.pattern===undefined || integer(r.pattern,0,1))
  requireThat(r.pearl===undefined || (typeof r.pearl==='boolean' && (!r.pearl || r.cargo>0)))
  const bends=r.pattern===1?[0,1,2,6,7,8]:[2,3,5,6]
  if (k>8) requireThat(r.turns.every((v,i)=>v%(bends.includes(i)?4:2)===0))
  if (k===11) {
    requireThat(integer(r.ending,1,3) && (r.album & (1<<(r.ending-1))))
    if (r.ending===3) requireThat(r.answers.filter(a=>a===1).length+(r.pearl?1:0)>=3)
  } else requireThat(r.ending===0)
}

// Personal stories never enter the public visit projection or add ranking points.
function validateCircle(save,count,residents) {
  const s=save.circle
  if (s===undefined) return
  const {day}=save.home
  const who=i=>integer(i,0,count-1)
  const rows=(a,n,width)=>Array.isArray(a) && a.length<=n && a.every(r=>list(r,width,Number.isInteger))
  requireThat(count===15 && record(s) && rows(s.posts,48,11) && integer(s.unseen,0,s.posts.length))
  for (const key of ['visits','given','parties']) requireThat(ints(s[key],count,0,day*2+7))
  requireThat(ints(s.keeps,count,0,(1<<count)-1) && ints(s.photos,count,0,7) && ints(s.milestones,count,0,2))
  for (const [d,m,k,a,b,subject,pose,like,comment,heart,reply] of s.posts) {
    requireThat(integer(d,1,day) && integer(m,0,1439) && integer(k,0,5) && who(a) && who(b) && a!==b)
    requireThat(integer(subject,0,2) && integer(pose,0,2) && (like===-1 || like===b) &&
      (comment===-1 || (who(comment) && comment!==a && comment!==b)) && integer(heart,0,1) && integer(reply,0,3))
    if (k===0) requireThat([a,b].every(i=>s.photos[i]&(1<<subject)))
  }
  requireThat(rows(s.plans,8,3) && new Set(s.plans.map(r=>r[0])).size===s.plans.length)
  for (const [d,a,mode] of s.plans) {
    requireThat(integer(d,day,day+7) && who(a) && (d-1)%28===a*3%28 && integer(mode,1,2))
  }
  requireThat(rows(s.letters,24,5))
  for (const [d,a,k,sent,read] of s.letters) {
    requireThat(integer(d,1,day) && who(a) && integer(k,0,3) && integer(read,0,1))
    requireThat(k===3 ? sent===d : (sent===0 && !read) || (integer(sent,d,day) && (!read || sent<day)))
  }
  const b=save.friendship
  requireThat(rows(s.stories,7,7) && new Set(s.stories.map(r=>r[0])).size===s.stories.length)
  for (const [a,c,start,dates,last,engaged,tenant] of s.stories) {
    requireThat(b.bonds?.some(r=>r[0]===a && r[1]===c && r[3]===start))
    requireThat(dates===0 ? last===0 : integer(last,start,day) && integer(dates,1,last-start+1))
    requireThat(!engaged || (dates>=2 && integer(engaged,start+1,last)))
    if (tenant===-1) continue
    requireThat(engaged || b.weddings?.some(([x,y])=>(x===a && y===c) || (x===c && y===a)))
    requireThat([a,c].includes(tenant) && residents.has(tenant) && !residents.has(tenant===a ? c : a))
  }
}

// Daily schedules are private, keyed by 15 passport holders then three main residents.
function validateLiving(save,count,residents) {
  const s=save.living
  if (s===undefined) return
  const {day,hour,floors,tenants}=save.home
  const n=count+3, now=(day-1)*1440+Math.floor(hour*60+.00001)
  requireThat(count===15 && record(s) && record(save.commerce))
  for(const key of ['clean','company','health']) requireThat(ints(s[key],n,0,100))
  requireThat(ints(s.outfit,n,0,2) && ints(s.deposits,count,0,day*5))
  requireThat(s.deposits.every((v,i)=>v%5===0 && v<=save.commerce.spent[i]))
  requireThat(Array.isArray(s.hearts) && s.hearts.length<=7)
  const paired=new Set()
  let funds=0
  for(const row of s.hearts) {
    requireThat(ints(row,8,0,day*10+15))
    const [a,b,since,fight,peace,balance,date,decor]=row
    requireThat(!paired.has(a) && save.friendship.bonds?.some(r=>r[0]===a && r[1]===b && r[3]===since))
    paired.add(a)
    requireThat(fight<=day && peace<=day && date<=day && decor<=2 && balance%5===0)
    requireThat(balance<=s.deposits[a]+s.deposits[b])
    if (balance || date || decor) requireThat(save.friendship.weddings?.some(([x,y])=>(x===a && y===b)||(x===b && y===a)))
    funds+=balance
  }
  requireThat(funds<=sum(s.deposits))
  requireThat(Array.isArray(s.units) && s.units.length<=save.world.plots.length*9+3)
  const units=new Set(), grades=new Map()
  for (const row of s.units) {
    requireThat(ints(row,3,-1,1260))
    const [idx,level,tier]=row
    const key=idx*10+level
    requireThat(integer(level,0,8) && integer(tier,1,4) && !units.has(key))
    units.add(key)
    if (idx===-1) {
      requireThat(level<floors)
      grades.set(count+level,tier)
    } else {
      const plot=save.world.plots[idx]
      requireThat(plot && [0,26].includes(plot[0]) && Array.isArray(plot[3]?.[level]))
      const tenant=plot[3][level][1]
      if (tenant>=0) grades.set(tenant,tier)
    }
  }
  const housed=new Set(residents)
  for(const [a,b,,,,,tenant] of save.circle?.stories??[]) {
    if(tenant<0) continue
    const mate=a===tenant?b:a
    housed.add(mate)
    grades.set(mate,grades.get(tenant)??0)
  }
  const duration=[0,50,24,18,36,16,25,12,28,27,20,35,55,13,36]
  const needs=[0,0,0,0,1,1,1,1,2,3,4,4,0,0,0]
  requireThat(list(s.tasks,n,Array.isArray))
  for (const [i,r] of s.tasks.entries()) {
    if (!r.length) continue
    requireThat(i>=count ? i<count+tenants : housed.has(i))
    requireThat(ints(r,3,0,now+60))
    const [k,start,end]=r
    requireThat(integer(k,1,duration.length-1) && start<=now && end>now && end-start===duration[k])
    requireThat((grades.get(i)??0)>=needs[k])
  }
}

// A retirement reserve is earmarked pay, never a second source of income.
// Keep family history even if a lease expires before the next move.
function validateChapters(save,count) {
  const s=save.chapters
  if (s===undefined) return
  const day=save.home.day
  requireThat(record(s) && count===15 && save.careers && save.living && save.commerce)
  requireThat(ints(s.reserve,count,0,120) && ints(s.saving,count,0,day) && ints(s.retired,count,0,day))
  requireThat(integer(s.last,0,day) && list(s.titles,count,r=>ints(r,6,0,3)))
  const employed=new Set(save.payroll.worker)
  for(const branch of save.commerce.branches) employed.add(branch.worker)
  for(const plot of save.world.plots) if(plot[0]===0 && record(plot[3])) {
    for(const id of plot[3].staff) employed.add(id)
  }
  for(const trip of save.transit?.trips??[]) employed.add(trip.driver)
  for(const site of Object.values(save.village?.sites??{})) employed.add(site.contract)
  for(let i=0;i<count;i++) {
    const hours=save.careers.training[i]
    requireThat(s.titles[i].every((rank,j)=>hours[j]+1e-6>=[0,8,24,48][rank]))
    requireThat(s.reserve[i]+save.commerce.spent[i]+save.careers.rent_paid[i]<=save.commerce.earned[i])
    const start=s.saving[i], end=s.retired[i]
    if(!start) requireThat(!s.reserve[i] && !end)
    else requireThat(s.reserve[i]<=10*((end||day)-start+1))
    if(end) requireThat(end>=start+2 && sum(hours)+1e-6>=48 && !employed.has(i))
  }
  requireThat(Array.isArray(s.families) && s.families.length<=7)
  const seen=new Set()
  for(const row of s.families) {
    requireThat(ints(row,6,0,Math.max(day,count-1)))
    const [a,b,born,care,tended,moved]=row
    requireThat(!seen.has(a) && save.friendship.bonds?.some(r=>r[0]===a && r[1]===b))
    seen.add(a)
    const wedding=save.friendship.weddings?.find(([x,y])=>(a===x && b===y)||(a===y && b===x))
    requireThat(wedding && (born||moved) && born<=day && moved<=day && tended<=day)
    if(moved) {
      const h=save.living.hearts.find(r=>r[0]===a && r[1]===b)
      requireThat(moved>=wedding[2] && h && h[5]+40<=save.living.deposits[a]+save.living.deposits[b])
    }
    if(born) requireThat(born>=wedding[2] && (care?tended>=born+care-1:!tended))
    else requireThat(!care && !tended)
  }
}

export function inspect(save) {
  requireThat(record(save) && save.format === 1)
  const {home:h, planet:p, town:t, world:w, travellers:f, friendship:b} = save
  for (const key of ['home','planet','town','world','travellers','friendship','rooms','lights','needs','routine','payroll','leases']) {
    requireThat(record(save[key]))
  }
  requireThat(integer(h.day,1,1000000) && range(h.hour,0,24) && integer(h.coins,0,1e12))
  requireThat(integer(h.floors,1,3) && integer(h.tenants,1,h.floors) && ints(h.themes,3,0,2))
  if (save.daybook !== undefined) {
    const d=save.daybook
    requireThat(record(d) && integer(d.opened,0,h.day) && Array.isArray(d.moment))
    const [date,who,activity]=d.moment
    requireThat(d.moment.length===0 || (d.moment.length===3 && integer(date,1,h.day) &&
      integer(who,0,14+h.tenants) && integer(activity,0,7)))
  }
  requireThat(typeof p.name === 'string' && p.name.trim() && [...p.name].length <= 10 && !/[\p{C}]/u.test(p.name))
  requireThat(integer(p.skin,0,4) && integer(p.bonus,0,75*h.day) && record(p.totals))
  requireThat(Array.isArray(p.daily) && p.daily.length === 3 && p.date === h.day)
  requireThat(ints(t.level,3,0,3) && ints(t.position,3,0,2) && ints(t.decor,3,-1,2))
  for (const key of ['stock','sold','batch','bond','claimed_day','quoted','supplies','served','tips']) {
    requireThat(ints(t[key],3,0,1e9))
  }
  for (const key of ['cooldown','remaining']) requireThat(list(t[key],3,v=>range(v,-1,1e6)))
  requireThat(ints(t.requested,3,-1,6) && list(t.ready,3,v=>typeof v==='boolean') && Array.isArray(t.ledger))
  // v0.25.1 has nine passports and three permanent residents. The client
  // migrates their pair keys before uploading an expanded roster.
  const count=f.location?.length
  if (save.beacon!==undefined) {
    const s=save.beacon
    requireThat(record(s) && typeof s.shared==='boolean' && typeof s.folded==='boolean')
    requireThat(integer(s.shade,0,2) && integer(s.stars,0,5) && integer(s.traveler,-1,count-1) && integer(s.lit_day,0,h.day))
    requireThat((!s.shared || h.tenants>=2) && (!s.shade || s.shared) && (!s.stars || (s.shade && h.tenants===3)))
    requireThat(!s.lit_day || (s.stars===5 && s.traveler>=0))
    const habitat=[0,0,0,1,1,1,2,2,2,0,0,1,1,2,2]
    requireThat(ints(s.replies,3,-1,count-1) && s.replies.every((id,z)=>id===-1 || habitat[id]===z))
    requireThat(s.traveler<0 ? s.replies.every(id=>id===-1) : s.replies.includes(s.traveler))
  }
  if (save.railway!==undefined) validateRailway(save.railway,h.day,save.beacon?.lit_day)
  const width=count+3
  requireThat([9,15].includes(count) && (b.width??12)===width)
  requireThat(ints(f.location,count,0,2) && ints(f.affection,count,0,h.day+3) && record(b.pairs))
  for (const id of Object.keys(b.pairs)) {
    const n=Number(id)
    requireThat(integer(n,0,width*width-1) && String(n)===id && Math.floor(n/width)<n%width)
  }
  const pairs = Object.values(b.pairs)
  requireThat(pairs.length<=width*(width-1)/2 && pairs.every(row=>ints(row,3,0,Math.max(3,h.day)) && row[0]<=h.day))
  requireThat(Array.isArray(w.plots) && range(w.plots.length,4,1260))
  const sides=w.sides===undefined?[1,1,1]:w.sides
  requireThat(ints(sides,3,1,4))
  const stops=[0,0,0]
  const residents=new Set()
  const sites=new Map()
  validateBonds(b,h.day,count)
  const hospitality=new Set()
  const plots = w.plots.map((row,i) => {
    requireThat(Array.isArray(row) && [3,4].includes(row.length))
    const [kind,zone,xy] = row
    requireThat(integer(kind,0,45) && integer(zone,0,2) && (i===kind || i>=4))
    requireThat(list(xy,2,Number.isFinite) && range(xy[0],0,1440*sides[zone]) && range(xy[1],0,810*sides[zone]))
    if (kind>=37) requireThat((kind>=40 || zone===kind-37) && row.length===3)
    if (kind===25) stops[zone]++
    if (kind===26 || (i===0 && row.length===4)) {
      requireThat(Array.isArray(row[3]) && range(row[3].length,1,9))
      const units=row[3].map((unit,floor)=>{
        requireThat(Array.isArray(unit) && [6,7].includes(unit.length) && ints(unit.slice(0,6),6,-1,1000001))
        if (unit.length===7) {
          requireThat(list(unit[6],11,point=>point===null || ints(point,2,-7000,7000)))
          requireThat(unit[6].slice(0,4).every(Boolean))
        }
        const [style,who,rate,term,left,next]=unit
        requireThat(integer(style,0,2) && integer(who,-1,count-1))
        if (who===-1) requireThat(unit.slice(2,6).every(n=>n===0))
        else {
          const base=[80,110,150][floor%3], slot=[3,7,14].indexOf(term)
          requireThat(slot>=0 && rate%5===0 && rate>=base-30 &&
            rate<=base+[[0,5,15],[5,15,0],[20,10,0]][floor%3][slot]+15)
          requireThat(range(left,0,term) && range(next,1,h.day+1) && !residents.has(who))
          residents.add(who)
        }
        return [style,who,...unit.slice(6)]
      })
      return [kind,zone,...xy,units]
    }
    if (i>=4 && kind===0 && record(row[3])) {
      const inn=row[3]
      requireThat(integer(inn.level,0,3) && integer(inn.price,24,84) && integer(inn.rep,0,100))
      requireThat(integer(inn.favorite,-1,count-1) && typeof inn.review==='string' && [...inn.review].length<=80)
      requireThat(ints(inn.staff,3,-1,count-1))
      for (const who of inn.staff) {
        if (who<0) continue
        requireThat(!hospitality.has(who))
        hospitality.add(who)
      }
      requireThat(Array.isArray(inn.book) && inn.book.length<=7 &&
        inn.book.every(r=>ints(r,5,0,1000000) && integer(r[0],1,h.day) && r[4]<=[1,3,6,12][inn.level]))
      requireThat(Array.isArray(inn.pals) && inn.pals.length<=count && inn.pals.every(n=>integer(n,0,count-1)) &&
        new Set(inn.pals).size===inn.pals.length)
      requireThat(Array.isArray(inn.guests) && inn.guests.length+inn.pals.length<=[1,3,6,12][inn.level])
      requireThat(integer(inn.service??0,0,3))
      hotelServices(inn,h.day,hospitality)
      for (const a of inn.guests) {
        if (record(a) && a.room!==undefined) {
          requireThat(integer(a.room,201,503) && [1,2,3].includes(a.room%100) &&
            integer(a.day,Math.max(1,h.day-(h.hour<9?1:0)),h.day) &&
            integer(a.arrival,0,1404) && integer(a.span,1,42))
        }
        requireThat(record(a) && integer(a.who,0,count-1) && a.zone===zone && integer(a.kind,0,3) &&
          integer(a.cost,0,99) && typeof a.origin==='string' && [...a.origin].length<=10 &&
          typeof a.shop==='string' && [...a.shop].length<=40 && integer(a.fare,0,196) && a.paid===(a.fare>0))
      }
      for (const a of inn.guests) {
        requireThat(a.hosted===undefined || typeof a.hosted==='boolean')
        if (!a.hosted) continue
        requireThat([1,2].includes(a.kind) && a.room!==undefined && a.cost===0 &&
          !inn.pals.includes(a.who) && !hospitality.has(a.who))
        hospitality.add(a.who)
      }
      const numbered=inn.guests[0]?.room!==undefined
      for (let i=0,group=0;i<inn.guests.length;group++) {
        const lead=inn.guests[i]
        const size=[1,2,3,2][lead.kind]
        requireThat(i+size<=inn.guests.length)
        for (const member of inn.guests.slice(i,i+size)) {
          requireThat(!!member.hosted===!!lead.hosted && member.kind===lead.kind && (member.room!==undefined)===numbered)
          if (numbered) requireThat(member.room===(2+Math.floor(group/3))*100+group%3+1 &&
            member.day===inn.guests[0].day && member.arrival===lead.arrival && member.span===lead.span)
        }
        i+=size
      }
      return [kind,zone,...xy,inn.skin?{level:inn.level,skin:inn.skin}:{level:inn.level}]
    }
    if (kind===30) {
      requireThat(row.length===4 && list(row[3],3,bed=>Array.isArray(bed) && bed.length===2 &&
        integer(bed[0],-1,2) && range(bed[1],0,h.day*24+10)))
      return [kind,zone,...xy]
    }
    if (kind>=27 && kind<=29) requireThat(row.length===4)
    if (i>=4 && ((kind>=1 && kind<=3) || (kind>=27 && kind<=29)) && row.length===4) {
      requireThat(integer(row[3],1) && !sites.has(row[3]))
      sites.set(row[3],kind>=27?kind-24:kind-1)
      return [kind,zone,...xy,row[3]]
    }
    if (row.length===4) {
      requireThat(i>=4 && kind===0 && integer(row[3],0,count-1))
      return [kind,zone,...xy,row[3]]
    }
    return [kind,zone,...xy]
  })
  requireThat(stops.every(n=>n===stops[0]))
  const floors = []
  for (let i=0;i<h.floors;i++) {
    const room = save.rooms[i]
    requireThat(list(room,11,pos=>pos===null || list(pos,2,x=>range(x,-7,7))))
    requireThat(room.slice(0,4).every(Boolean) && typeof save.lights[i]==='boolean')
    floors.push([save.lights[i],room])
    if (i<h.tenants) {
      requireThat(list(save.needs[i],3,Number.isFinite) && list(save.routine[i],3,Number.isFinite))
      requireThat(integer(save.routine[i][1],0,6))
    }
  }
  // Recompute scores from durable counters, never an XP or rank argument.
  const [levels,units]=commerce(save,sites,count)
  village(save,count)
  validateNeighborhood(save,count)
  validateCircle(save,count,residents)
  validateLiving(save,count,residents)
  validateChapters(save,count)
  const grades=w.grades ?? []
  requireThat(Array.isArray(grades) && grades.length<=plots.length)
  const upgraded=new Set()
  for (const row of grades) {
    requireThat(Array.isArray(row) && row.length===2 && integer(row[0],0,plots.length-1) &&
      (row[0]===0 || plots[row[0]][0]===26) && integer(row[1],1,2) && !upgraded.has(row[0]))
    upgraded.add(row[0])
  }
  // Legacy grades have no annex rooms until their first client load.
  const tiers=new Map(grades)
  for (const [index,plot] of plots.entries()) {
    if (index!==0 && plot[0]!==26) continue
    const extra=(tiers.get(index)??0)*3
    const count=plot[4]?.length??0
    if (index===0) requireThat(count===0 || count===extra)
    else requireThat(count<=3 || (count>extra && count<=extra+3))
  }
  const estate=save.estate
  if (estate!==undefined) {
    requireThat(record(estate) && ints(estate.celebrated,count,0,h.day))
    for (const key of ['investment','receipts','expenses']) requireThat(integer(estate[key],0,1e12))
    for (const key of ['last_day','last_outing','daily_fish']) requireThat(integer(estate[key],0,h.day))
    if (estate.lodging!==undefined) requireThat(Array.isArray(estate.lodging) && estate.lodging.length<=7 &&
      estate.lodging.every(row=>ints(row,3,0,1e12) && integer(row[0],1,h.day)))
    requireThat(Array.isArray(estate.days) && estate.days.length<=7 &&
      estate.days.every(row=>ints(row,5,0,1e12) && integer(row[0],1,h.day)))
    requireThat(Array.isArray(estate.memories) && estate.memories.length<=24 &&
      estate.memories.every(row=>Array.isArray(row) && row.length===4 && integer(row[0],1,h.day) &&
        integer(row[1],0,count-1) && integer(row[2],0,count-1) && typeof row[3]==='string' && row[3].length<=100))
  }
  const counts = {floor:h.floors-1,lease:h.tenants-1,wish:sum(t.bond),shop:sum(t.level)+levels,
    sold:sum(t.sold)+units,friend:sum(pairs.map(row=>row[0])),travel:sum(f.affection)}
  let xp = p.bonus
  for (const [key,weight] of Object.entries(points)) {
    const count = p.totals[key] ?? 0
    requireThat(key in counts ? count===counts[key] : integer(count,0,1))
    xp += count*weight
  }
  requireThat(counts.wish <= h.day*3 && counts.sold <= h.day*1000)
  let rank = 1
  while (rank<100 && xp>=rank*60+4*rank*(rank-1)) rank++
  requireThat(rank >= [1,2,3,5,10][p.skin])
  const view = {name:p.name,rank,hour:h.hour,tenants:h.tenants,themes:h.themes,
    level:t.level,position:t.position,decor:t.decor,location:f.location,floors,plots,sides}
  if (grades.length) view.grades=grades
  return {view,xp,skin:p.skin}
}
