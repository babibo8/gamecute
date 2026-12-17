// Local launcher owns both processes. Always bind to loopback.
import { createGalaxy } from './main.mjs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { fileURLToPath } from 'node:url'

process.umask(0o077)
const windows=process.platform==='win32'
const dataRoot=windows ? (process.env.LOCALAPPDATA || join(homedir(),'AppData','Local'))
                       : join(homedir(),'Library','Application Support')
const db=join(dataRoot,'gamecute-server','galaxy.sqlite')
const api=createGalaxy(db)
const executable=fileURLToPath(new URL(windows?'../GameCute.exe':'../精灵公寓.app/Contents/MacOS/精灵公寓',import.meta.url))
try {
  api.listen(8791,'127.0.0.1')
  await once(api,'listening')
  console.log('星球服务已经启动。请在游戏里点「我的星球 → 星球广场」。')
  const game=spawn(executable,process.argv.slice(2),{
    stdio:'inherit',env:{...process.env,GAMECUTE_SERVER:'http://127.0.0.1:8791'}
  })
  for (const sig of ['SIGINT','SIGTERM']) process.once(sig,()=>game.kill('SIGTERM'))
  const [code]=await once(game,'exit')
  process.exitCode=code??1
} catch (e) {
  console.error(e.code==='EADDRINUSE'?'8791 端口已使用，请先关闭上一次启动的星球服务。':'启动失败，请检查游戏包是否完整。')
  process.exitCode=1
} finally {
  api.close()
}
