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

export function inspect(save) {
  requireThat(record(save) && save.format === 1)
  const {home:h, planet:p, town:t, world:w, travellers:f, friendship:b} = save
  for (const key of ['home','planet','town','world','travellers','friendship','rooms','lights','needs','routine','payroll','leases']) {
    requireThat(record(save[key]))
  }
  requireThat(integer(h.day,1,1000000) && range(h.hour,0,24) && integer(h.coins,0,1e12))
  requireThat(integer(h.floors,1,3) && integer(h.tenants,1,h.floors) && ints(h.themes,3,0,2))
  requireThat(typeof p.name === 'string' && p.name.trim() && [...p.name].length <= 10 && !/[\p{C}]/u.test(p.name))
  requireThat(integer(p.skin,0,4) && integer(p.bonus,0,75*h.day) && record(p.totals))
  requireThat(Array.isArray(p.daily) && p.daily.length === 3 && p.date === h.day)
  requireThat(ints(t.level,3,0,3) && ints(t.position,3,0,2) && ints(t.decor,3,-1,2))
  for (const key of ['stock','sold','batch','bond','claimed_day','quoted','supplies','served','tips']) {
    requireThat(ints(t[key],3,0,1e9))
  }
  for (const key of ['cooldown','remaining']) requireThat(list(t[key],3,v=>range(v,-1,1e6)))
  requireThat(ints(t.requested,3,-1,6) && list(t.ready,3,v=>typeof v==='boolean') && Array.isArray(t.ledger))
  requireThat(ints(f.location,9,0,2) && ints(f.affection,9,0,h.day+3) && record(b.pairs))
  const pairs = Object.values(b.pairs)
  requireThat(pairs.length<=66 && pairs.every(row=>ints(row,3,0,Math.max(3,h.day)) && row[0]<=h.day))
  requireThat(Array.isArray(w.plots) && range(w.plots.length,4,1260))
  const sides=w.sides===undefined?[1,1,1]:w.sides
  requireThat(ints(sides,3,1,3))
  const stops=[0,0,0]
  const residents=new Set()
  const plots = w.plots.map((row,i) => {
    requireThat(Array.isArray(row) && [3,4].includes(row.length))
    const [kind,zone,xy] = row
    requireThat(integer(kind,0,26) && integer(zone,0,2) && (i===kind || i>=4))
    requireThat(list(xy,2,Number.isFinite) && range(xy[0],0,1440*sides[zone]) && range(xy[1],0,810*sides[zone]))
    if (kind===25) stops[zone]++
    if (kind===26) {
      requireThat(Array.isArray(row[3]) && range(row[3].length,1,3))
      const units=row[3].map((unit,floor)=>{
        requireThat(Array.isArray(unit) && [6,7].includes(unit.length) && ints(unit.slice(0,6),6,-1,1000001))
        if (unit.length===7) {
          requireThat(list(unit[6],11,point=>point===null || ints(point,2,-7000,7000)))
          requireThat(unit[6].slice(0,4).every(Boolean))
        }
        const [style,who,rate,term,left,next]=unit
        requireThat(integer(style,0,2) && integer(who,-1,8))
        if (who===-1) requireThat(unit.slice(2,6).every(n=>n===0))
        else {
          const base=[80,110,150][floor], slot=[3,7,14].indexOf(term)
          requireThat(slot>=0 && rate%5===0 && rate>=base-30 &&
            rate<=base+[[0,5,15],[5,15,0],[20,10,0]][floor][slot]+15)
          requireThat(range(left,0,term) && range(next,1,h.day+1) && !residents.has(who))
          residents.add(who)
        }
        return [style,who,...unit.slice(6)]
      })
      return [kind,zone,...xy,units]
    }
    if (row.length===4) {
      requireThat(i>=4 && kind===0 && integer(row[3],0,8))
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
  const counts = {floor:h.floors-1,lease:h.tenants-1,wish:sum(t.bond),shop:sum(t.level),
    sold:sum(t.sold),friend:sum(pairs.map(row=>row[0])),travel:sum(f.affection)}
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
  return {view,xp,skin:p.skin}
}
