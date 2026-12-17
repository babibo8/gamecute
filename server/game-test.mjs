import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {createGalaxy} from './main.mjs'

const api=createGalaxy(':memory:')
api.listen(0,'127.0.0.1')
await once(api,'listening')
const env={...process.env,GAMECUTE_SERVER:'http://127.0.0.1:'+api.address().port}
const game=spawn(env.GODOT || '.tools/Godot.app/Contents/MacOS/Godot',
  ['--position','-1600,60','--quit-after','2200','--','--cloud-test'],{env,stdio:['ignore','pipe','inherit']})
let passed=false
game.stdout.on('data',data=>{
  process.stdout.write(data)
  if (data.toString().includes('CLOUD TEST failures=0')) passed=true
})
try {
  const [code]=await once(game,'exit')
  process.exitCode=(passed && code===0)?0:1
} finally { api.close() }
