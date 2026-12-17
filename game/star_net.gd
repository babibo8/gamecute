extends Node

const State=preload("res://game/cloud_save.gd")
const DEFAULT="http://127.0.0.1:8791"
const MESSAGES={
	"bad_name":"账号用 3 到 16 位英文字母、数字或下划线","bad_password":"密码需要 8 到 128 个字符",
	"taken":"这个账号已经有人使用了","credentials":"账号或密码不正确","expired":"登录已过期，请退出后重新登录",
	"offline":"连接失败，请检查星球服务是否启动","slow_down":"操作太快，请稍后再试",
	"unknown":"找不到这位房东，请确认对方已同步","already_sent":"已经申请过了，请刷新好友列表",
	"not_pending":"这条申请已经失效","friends_only":"互为好友后才能参观","invalid_save":"存档校验失败，已保留本机副本",
	"conflict":"其他设备已有新进度，已暂停同步","disk":"无法保存到本机，请检查磁盘空间"}
var base=DEFAULT
var username=""
var token=""
var revision=0
var cache=""
var state
var note=""
var dirty=false
var pushing=false
var frozen=false
var problem=""
var stamp=""
var parent_stamp=""
var retry_in=0.
var uploaded_at=""

func _ready():
	var url=OS.get_environment("GAMECUTE_SERVER").trim_suffix("/")
	if url.begins_with("https://") or (url.begins_with("http://127.0.0.1:") and url.get_slice(":",2).is_valid_int() and url.count(":")==2):
		base=url

func message(code):
	return MESSAGES.get(code,"服务暂时不可用，请稍后再试")

func call_api(action,data={}):
	var http=HTTPRequest.new()
	http.timeout=7.
	http.max_redirects=0
	http.body_size_limit=256*1024
	add_child(http)
	var headers=PackedStringArray(["Content-Type: application/json"])
	if token!="": headers.append("Authorization: Bearer "+token)
	var err=http.request(base+"/v1/"+action,headers,HTTPClient.METHOD_POST,JSON.stringify(data,"",true,true))
	if err!=OK:
		http.queue_free()
		return {"error":"offline"}
	var reply=await http.request_completed
	http.queue_free()
	if reply[0]!=HTTPRequest.RESULT_SUCCESS: return {"error":"offline"}
	var json=JSON.new()
	if json.parse(reply[3].get_string_from_utf8())!=OK or not json.data is Dictionary: return {"error":"offline"}
	if reply[1]!=200 and not json.data.has("error"): return {"error":"internal"}
	return json.data

func authenticate(action,account,password,root):
	var result=await call_api(action,{"name":account,"password":password})
	if result.has("error"): return result.error
	var incoming=result.state
	if incoming!=null and not State.decode(incoming): return "invalid_save"
	cache=root.path_join("cloud_"+(base+"#"+result.identity).sha256_text()+".json")
	token=result.token
	username=result.name
	revision=int(result.rev)
	state=incoming
	frozen=false
	dirty=false
	problem=""
	stamp=""
	parent_stamp=""
	retry_in=0.
	note="欢迎来到你的星球"
	if FileAccess.file_exists(cache):
		var old=JSON.parse_string(FileAccess.get_file_as_string(cache))
		if old is Dictionary and old.get("stamp")!=null and old.stamp==result.stamp:
			clear_cache()
		elif old is Dictionary and (old.get("rev")==revision or (result.stamp!=null and old.get("parent")==result.stamp)) and State.decode(old.get("state")):
			state=old.state
			stamp=old.stamp
			dirty=true
			note="正在补传上次离线保存的进度"
		else:
			if archive()!=OK:
				reset()
				return "disk"
			note="已加载云端新进度，旧副本已另存"
	return ""

func clear_cache():
	if FileAccess.file_exists(cache): DirAccess.remove_absolute(ProjectSettings.globalize_path(cache))

func archive():
	var file=ProjectSettings.globalize_path(cache)
	return DirAccess.rename_absolute(file,file+"."+str(Time.get_unix_time_from_system())+".bak")

func journal():
	var file=FileAccess.open(cache+".tmp",FileAccess.WRITE)
	if not file: return ERR_CANT_CREATE
	file.store_string(JSON.stringify({"rev":revision,"state":state,"stamp":stamp,"parent":parent_stamp},"",true,true))
	file.flush()
	var err=file.get_error()
	file.close()
	if err!=OK: return err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(cache+".tmp"),ProjectSettings.globalize_path(cache))

func store_game(cfg):
	var latest=State.encode(cfg)
	if latest==state and problem!="disk": return OK
	state=latest
	dirty=true
	stamp=Crypto.new().generate_random_bytes(16).hex_encode()
	var err=journal()
	if err!=OK: problem="disk"
	elif problem=="disk": problem=""
	return err

func _process(dt):
	if token=="" or not dirty or pushing or frozen: return
	retry_in-=dt
	if retry_in<=0.: push()

func push():
	if pushing or frozen or not dirty: return
	pushing=true
	var sent=stamp
	parent_stamp=sent
	var res=await call_api("sync",{"rev":revision,"stamp":sent,"state":state})
	pushing=false
	problem=res.get("error","")
	if problem!="":
		retry_in=12.
		frozen=problem in ["conflict","expired"]
		return
	revision=int(res.rev)
	parent_stamp=""
	uploaded_at=Time.get_time_string_from_system()
	dirty=sent!=stamp
	if dirty:
		if journal()!=OK: problem="disk"
	else: clear_cache()
	retry_in=.7

func flush():
	while pushing: await get_tree().process_frame
	if dirty and not frozen: await push()
	return not dirty

func reset():
	token=""
	username=""
	state=null
	uploaded_at=""
	dirty=false
	frozen=false
	problem=""
	cache=""
	note=""

func sign_out():
	while pushing: await get_tree().process_frame
	frozen=true
	await call_api("logout")
	reset()
