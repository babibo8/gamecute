import { createServer } from 'node:http'
import { DatabaseSync } from 'node:sqlite'
import { createHash, randomBytes, scrypt, timingSafeEqual } from 'node:crypto'
import { promisify } from 'node:util'
import { resolve, dirname } from 'node:path'
import { mkdirSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { inspect, Problem, requireThat } from './planet.mjs'

const derive = promisify(scrypt)
const digest = text => createHash('sha256').update(text).digest('hex')
const random = () => randomBytes(32).toString('hex')
const handle = name => {
  requireThat(typeof name==='string' && /^[a-zA-Z0-9_]{3,16}$/.test(name),'bad_name',400)
  return name.toLowerCase()
}
const pageSize = 5
const DAY = 86400000

export function createGalaxy(file) {
  if (file!==':memory:') mkdirSync(dirname(resolve(file)),{recursive:true,mode:0o700})
  const db = new DatabaseSync(file)
  db.exec(`
    PRAGMA foreign_keys=ON;
    PRAGMA journal_mode=WAL;
    PRAGMA busy_timeout=3000;
    CREATE TABLE IF NOT EXISTS users(
      id INTEGER PRIMARY KEY, name TEXT UNIQUE NOT NULL, salt TEXT NOT NULL, hash TEXT NOT NULL,
      rev INTEGER NOT NULL DEFAULT 0, stamp TEXT, state TEXT, card TEXT,
      planet TEXT, xp INTEGER DEFAULT 0, level INTEGER DEFAULT 1, skin INTEGER DEFAULT 0);
    CREATE INDEX IF NOT EXISTS scores ON users(xp DESC,id) WHERE rev>0;
    CREATE TABLE IF NOT EXISTS sessions(
      secret TEXT PRIMARY KEY, uid INTEGER REFERENCES users(id), expires INTEGER NOT NULL);
    CREATE TABLE IF NOT EXISTS links(
      a INTEGER REFERENCES users(id), b INTEGER REFERENCES users(id), sender INTEGER NOT NULL,
      accepted INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(a,b), CHECK(a<b));
  `)
  const sql = text => db.prepare(text)
  const sessions = new Map()
  function throttle(key, limit) {
    const now = Date.now()
    if (sessions.size>5000) {
      for (const [k,v] of sessions) if (v.end<now) sessions.delete(k)
      requireThat(sessions.size<=5000,'slow_down',429)
    }
    let counter = sessions.get(key)
    if (!counter || counter.end<now) {
      counter={end:now+60000,count:0}
      sessions.set(key,counter)
    }
    requireThat(++counter.count<=limit,'slow_down',429)
  }

  async function auth(action,data,ip) {
    throttle('auth:'+ip,30)
    const name=handle(data.name)
    const password=data.password
    requireThat(typeof password==='string' && [...password].length>=8 && [...password].length<=128,'bad_password',400)
    const old=sql('SELECT * FROM users WHERE name=?').get(name)
    const salt=old?.salt || random()
    const key=await derive(password,salt,64,{N:32768,r:8,p:3,maxmem:64*1024*1024})
    if (action==='register') {
      const inserted=sql('INSERT OR IGNORE INTO users(name,salt,hash) VALUES(?,?,?)').run(name,salt,key.toString('hex'))
      requireThat(inserted.changes,'taken',409)
    } else {
      requireThat(old && timingSafeEqual(key,Buffer.from(old.hash,'hex')),'credentials',401)
    }
    const u=sql('SELECT * FROM users WHERE name=?').get(name)
    const token=random()
    sql('DELETE FROM sessions WHERE expires<=?').run(Date.now())
    sql('INSERT INTO sessions VALUES(?,?,?)').run(digest(token),u.id,Date.now()+7*DAY)
    return {name,token,identity:digest(u.salt),rev:u.rev,stamp:u.stamp,state:JSON.parse(u.state)}
  }

  function directory(uid,page,mode) {
    requireThat(integerPage(page),'page',400)
    const filter=mode==='friends' ? 'WHERE l.sender IS NOT NULL' : ''
    const rows=sql(`
      WITH ranked AS (
        SELECT id,name,planet,xp,level,skin,rank() OVER (ORDER BY xp DESC) AS place
        FROM users WHERE rev>0
      )
      SELECT r.name,r.planet,r.xp,r.level,r.skin,r.place,
        CASE WHEN r.id=$me THEN 'self' WHEN l.accepted=1 THEN 'friend'
             WHEN l.sender=$me THEN 'sent' WHEN l.sender IS NOT NULL THEN 'received' ELSE 'none' END AS relation,
        count(*) OVER () AS total
      FROM ranked r LEFT JOIN links l ON l.a=min($me,r.id) AND l.b=max($me,r.id)
      ${filter}
      ORDER BY ${mode==='friends' ? "CASE relation WHEN 'received' THEN 0 WHEN 'friend' THEN 1 ELSE 2 END," : ''}
      r.xp DESC,r.id LIMIT ${pageSize} OFFSET $skip`).all({me:uid,skip:page*pageSize})
    const {place}=sql('SELECT 1+count(*) AS place FROM users WHERE rev>0 AND xp>(SELECT xp FROM users WHERE id=?)').get(uid)
    const {pending}=sql('SELECT count(*) AS pending FROM links WHERE accepted=0 AND sender!=? AND (a=? OR b=?)').get(uid,uid,uid)
    return {rows,place,pending,more:(page+1)*pageSize<(rows[0]?.total||0)}
  }
  function integerPage(n) { return Number.isInteger(n) && n>=0 && n<=1000000 }

  async function route(action,data,header,ip) {
    if (action==='register' || action==='login') return auth(action,data,ip)
    const secret=digest(header?.startsWith('Bearer ')?header.slice(7):'')
    const user=sql('SELECT uid FROM sessions WHERE secret=? AND expires>?').get(secret,Date.now())
    requireThat(user,'expired',401)
    const id=user.uid
    throttle('user:'+id,240)
    if (action==='logout') {
      sql('DELETE FROM sessions WHERE secret=?').run(secret)
      return {}
    }
    if (action==='sync') {
      const {state,rev,stamp}=data
      requireThat(typeof stamp==='string' && /^[0-9a-f]{32}$/.test(stamp) && Number.isSafeInteger(rev) && rev>=0)
      const old=sql('SELECT rev,stamp,xp FROM users WHERE id=?').get(id)
      if (stamp===old.stamp) return {rev:old.rev}
      requireThat(rev===old.rev,'conflict',409)
      const {view,xp,skin}=inspect(state)
      requireThat(xp>=old.xp,'invalid_save')
      const result=sql(`UPDATE users SET rev=rev+1,stamp=?,state=?,card=?,planet=?,xp=?,level=?,skin=?
                        WHERE id=? AND rev=?`).run(stamp,JSON.stringify(state),JSON.stringify(view),
                          view.name,xp,view.rank,skin,id,rev)
      requireThat(result.changes,'conflict',409)
      return {rev:rev+1}
    }
    if (action==='board' || action==='friends') return directory(id,data.page??0,action)
    requireThat(['request','accept','remove','visit'].includes(action),'missing',404)
    const other=sql('SELECT id,card FROM users WHERE name=? AND rev>0').get(handle(data.name))
    requireThat(other && other.id!==id,'unknown',404)
    const pair=[Math.min(other.id,id),Math.max(other.id,id)]
    const link=sql('SELECT * FROM links WHERE a=? AND b=?').get(...pair)
    if (action==='visit') {
      requireThat(link?.accepted,'friends_only',403)
      return {view:JSON.parse(other.card)}
    }
    if (action==='request') {
      requireThat(!link,'already_sent',409)
      sql('INSERT INTO links(a,b,sender) VALUES(?,?,?)').run(...pair,id)
    } else if (action==='accept') {
      requireThat(link && !link.accepted && link.sender!==id,'not_pending',409)
      sql('UPDATE links SET accepted=1 WHERE a=? AND b=?').run(...pair)
    } else sql('DELETE FROM links WHERE a=? AND b=?').run(...pair)
    return {}
  }

  const api=createServer({requestTimeout:15000,headersTimeout:10000},async (req,res) => {
    function reply(status,data) {
      res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store'})
      res.end(JSON.stringify(data))
    }
    try {
      if (req.method==='GET' && req.url==='/health') return reply(200,{ok:true})
      requireThat(req.method==='POST' && /^\/v1\/[a-z]+$/.test(req.url),'missing',404)
      requireThat(req.headers['content-type']?.split(';')[0]==='application/json','json',415)
      const parts=[]
      let size=0
      for await (const part of req) {
        size+=part.length
        requireThat(size<=1048576,'large',413)
        parts.push(part)
      }
      let data
      try { data=JSON.parse(Buffer.concat(parts).toString()) } catch { throw new Problem(400,'json') }
      requireThat(data && typeof data==='object' && !Array.isArray(data),'json',400)
      const ip=req.socket.remoteAddress
      reply(200,await route(req.url.slice(4),data,req.headers.authorization,ip))
    } catch (e) {
      if (e instanceof Problem) reply(e.status,{error:e.message})
      else { console.error('Request failed',e.code||e.name); reply(500,{error:'internal'}) }
    }
  })
  api.on('close',()=>db.close())
  return api
}

if (process.argv[1] && resolve(process.argv[1])===fileURLToPath(import.meta.url)) {
  process.umask(0o077)
  const host=process.env.HOST || '127.0.0.1'
  const api=createGalaxy(process.env.GALAXY_DB || 'data/galaxy.sqlite')
  api.listen(Number(process.env.PORT || 8791),host,()=>console.log('Galaxy ready',host,api.address().port))
  for (const sig of ['SIGTERM','SIGINT']) process.on(sig,()=>api.close())
}
