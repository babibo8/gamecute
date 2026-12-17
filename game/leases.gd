extends RefCounted

# The floor index is stable in this apartment. Each payment covers one
# morning. A zero term preserves a pre-contract save's open-ended agreement.
const BASE=[80,110,150]
const TERMS=[3,7,14]
const PREFERRED=[14,7,3]
const PREMIUM=[[0,5,15],[5,15,0],[20,10,0]]
const STEP=5
var rate=BASE.duplicate()
var term=[0,0,0]
var remaining=[-1,-1,-1]
var first_day=[0,0,0]
var last_paid=0

func next_day(day,hour):
	return day+(1 if hour>=6. else 0)

func limit(i,length,bond):
	var slot=TERMS.find(length)
	if slot<0: return 0
	return BASE[i]+PREMIUM[i][slot]+mini(3,maxi(0,bond))*STEP

func acceptable(i,price,length,bond):
	if i<0 or i>=BASE.size() or length not in TERMS: return false
	return price>=BASE[i]-30 and price%STEP==0 and price<=limit(i,length,bond)

func sign(i,price,length,bond,day,hour):
	if not acceptable(i,price,length,bond) or remaining[i]>0: return false
	rate[i]=price
	term[i]=length
	remaining[i]=length
	first_day[i]=maxi(next_day(day,hour),last_paid+1)
	return true

func income(count):
	var amount=0
	for i in count:
		if remaining[i]!=0: amount+=rate[i]
	return amount

func pending(count):
	for i in count:
		if remaining[i]==0: return true
	return false

func collect(day,count):
	if day<=last_paid: return 0
	var paid=0
	for i in count:
		if remaining[i]==0 or day<first_day[i]: continue
		paid+=rate[i]
		if remaining[i]>0: remaining[i]-=1
	last_paid=day
	return paid

func write(cfg):
	cfg.set_value("leases","last_paid",last_paid)
	for i in BASE.size():
		cfg.set_value("leases",str(i),[rate[i],term[i],remaining[i],first_day[i]])

func restore(cfg,count,day,hour):
	var recent=next_day(day,hour)-1
	var stamp=cfg.get_value("leases","last_paid",recent)
	last_paid=clampi(stamp,0,recent) if stamp is int else recent
	for i in count:
		var row=cfg.get_value("leases",str(i),[])
		if not row is Array or row.size()!=4: continue
		if not row.all(func(v): return v is int): continue
		if not acceptable(i,row[0],row[1],3): continue
		if row[2]<0 or row[2]>row[1] or row[3]<1 or row[3]>recent+1: continue
		rate[i]=row[0]
		term[i]=row[1]
		remaining[i]=row[2]
		first_day[i]=row[3]
