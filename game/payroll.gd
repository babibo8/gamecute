extends RefCounted

const PEOPLE=preload("res://game/travellers.gd")
const SHIFT=[4,8]
const WAGE=[8,7,9,7,9,8,8,9,7,8,7,9,9,8,7]
const TRADE=[0,1,2,1,2,0,0,2,1,0,1,1,2,0,2]
const MATERIAL=[14,20,27,8,12,38]
# A receipt is recognised when cash is collected. Columns are gross sales,
# tips, supplies, wages, fit-out and units. Setup is separate from operations.
enum { SALES, TIPS, COST, PAY, BUILD, UNITS }
const EMPTY=[0,0,0,0,0,0]
var worker=[-1,-1,-1]
var hours=[0.,0.,0.]
var prep=[0.,0.,0.]
var auto_sell=[false,false,false]
var totals=[EMPTY.duplicate(),EMPTY.duplicate(),EMPTY.duplicate()]
var days={}
var since=0

func write(cfg):
	for key in ["worker","hours","prep","auto_sell","totals","days","since"]:
		cfg.set_value("payroll",key,get(key))

func valid_row(row):
	return row is Array and row.size()==6 and row.all(func(v):return v is int and v>=0)

func valid_table(tab):
	return tab is Array and tab.size()==3 and tab.all(valid_row)

func restore(cfg,levels):
	var seen=[]
	var roster=cfg.get_value("payroll","worker",[])
	if roster is Array and roster.size()==3:
		for i in 3:
			var who=roster[i]
			if not who is int or who<0 or who>=WAGE.size() or who in seen or not levels[i]: continue
			var clock=cfg.get_value("payroll","hours",[])
			if not clock is Array or clock.size()!=3 or not clock[i] is float or not (clock[i]>0. and clock[i]<=8.): continue
			worker[i]=who
			seen.append(who)
			hours[i]=clock[i]
			var timer=cfg.get_value("payroll","prep",[])
			if timer is Array and timer.size()==3 and timer[i] is float and timer[i]>0. and timer[i]<=1.25: prep[i]=timer[i]
			var mode=cfg.get_value("payroll","auto_sell",[])
			if mode is Array and mode.size()==3 and mode[i] is bool: auto_sell[i]=mode[i]
	var table=cfg.get_value("payroll","totals",[])
	if valid_table(table): totals=table.duplicate(true)
	var recent=cfg.get_value("payroll","days",{})
	if recent is Dictionary:
		for d in recent:
			if d is int and valid_table(recent[d]): days[d]=recent[d].duplicate(true)
	var first=cfg.get_value("payroll","since",0)
	if first is int and first>=0: since=first

func record(i,day,key,value):
	if not since: since=day
	if not days.has(day):
		days[day]=[EMPTY.duplicate(),EMPTY.duplicate(),EMPTY.duplicate()]
		for d in days.keys():
			if d<day-6: days.erase(d)
	days[day][i][key]+=value
	totals[i][key]+=value

func report(i,day=0):
	var table=totals if day==0 else days.get(day,[])
	var result=EMPTY.duplicate()
	for j in table.size():
		if i<0 or i==j:
			for k in EMPTY.size(): result[k]+=table[j][k]
	return result

static func profit(row):
	return row[SALES]+row[TIPS]-row[COST]-row[PAY]

func hire(i,who,duration,coins,day,automatic,rate=0):
	if worker[i]>=0 or who<0 or who>=WAGE.size() or who in worker or duration not in SHIFT: return 0
	var wage=duration*(rate if rate else WAGE[who])
	if coins<wage: return 0
	worker[i]=who
	hours[i]=float(duration)
	prep[i]=.25
	auto_sell[i]=automatic
	record(i,day,PAY,wage)
	return wage

func interval(i,grade=0):
	return (.75 if worker[i]>=0 and TRADE[worker[i]]==i else 1.)-.05*grade

func release(i):
	worker[i]=-1
	hours[i]=0.
	prep[i]=0.
	auto_sell[i]=false
