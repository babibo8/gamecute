"""Six plush travellers. The rig numbers select shoulder, stride and camera geometry."""
import numpy as np
from math import cos, sin, tau, pi
from sculpt import vec, mix, ramp

RIG = [0,1,3,4,7,8]
COAT = ['fff5df','d78346','fff1c7','9d97eb','56adc8','ffc1cc']
CREAM, INK, GOLD = 'fff4d9','353043','ffc251'


def flower(o, node, center, size, color):
    x,y,z=center
    for j in range(5):
        a=j*tau/5
        o(node,(x+.58*size*sin(a),y+.58*size*cos(a),z),(.355*size,.518*size,.24*size),color,-a,fur=.004)
    o(node,(x,y,z+.2*size),(.339*size,.339*size,.218*size),GOLD)


def markings(i,x,y,z,c):
    front=ramp(z*5)
    def patch(color,d):
        return mix(c,color,front*ramp((1-d)*6))
    a=abs(x)
    if i==9:
        c=patch('514655',((a-.326+.42*(y+.025))/.191)**2+((y+.024)/.217)**2)
    elif i==10:
        c=patch('ffe0aa',(x/.37)**2+((y+.19)/.215)**2)
        for ox,oy,rx in [(.08,.366,.057),(.24,.309,.041),(.39,.283,.031)]:
            c=patch(CREAM,((a-ox)/rx)**2+((y-oy)/(.87*rx))**2)
    elif i==11:
        c=patch('fa5233',((x+.22)/.41)**2+((y-.61)/.342)**2)
        c=patch('ff9c26',((x-.74)/.277)**2+((y-.236)/.34)**2)
    elif i==12:
        c=mix(c,'e9d9ff',ramp((-y-.19+.16*x*x)*11))
    elif i==13:
        c=patch('fff6df',((a-.28)/.515)**2+((y+.19)/.452)**2)
        c=patch('ff9776',((a-.55)/.141)**2+((y+.14)/.086)**2)
    elif i==14:
        c=patch('fff2cd',((a-.23)/.445)**2+((y+.12)/.436)**2)
    return c


def land(r,i):
    o=r.oval
    if i==9:
        for k,s in [(-1,'L'),(1,'R')]:
            o(s+'Ear',(0,.081,0),(.23,.214,.145),INK,fur=.024)
            o(s+'Ear',(0,.093,.114),(.126,.115,.046),'836075',fur=.009)
        for j in range(2):
            o('Core',(0,.912+.098*j,0),(.629,.113,.626),'278572' if j else '55ad85',fur=.012)
        for k in [-1,1]:
            o('Head',(-.494+.069*k,.528+.059*k,.452),(.069,.174,.047),'5ca356',-.92*k,fur=.008,taper=-.35)
        flower(o,'Head',(-.509,.467,.512),.115,CREAM)
        o('Core',(.327,.754,.555),(.103,.245,.058),'278572',-.25,.01)
        o('Core',(.287,.816,.605),(.075,.078,.03),GOLD)
    else:
        for k,s in [(-1,'L'),(1,'R')]:
            o(s+'Ear',(.175*k,.092,0),(.169,.342,.128),'a35631',-.98*k,.026,taper=-.23)
            o(s+'Ear',(.181*k,.096,.093),(.104,.247,.063),'ffc0ac',-.98*k,.013,taper=-.24)
            t=np.linspace(0,1,19)
            for x,y in [(.34+.11*t,.59+.506*t),(.401+.176*t,.847+.109*t)]:
                r.tube('Head',vec(k*x,y,-.071),.074-.02*t,'894126',14,.011)
                o('Head',(k*x[-1],y[-1],-.071),(.055,.055,.055),'894126',fur=.011)
            o('Core',(.136*k,.849,.586),(.185,.132,.081),'a92843',.38*k,.009)
            o('Core',(.113*k,.699,.552),(.07,.148,.048),'cb3941',.4*k)
            for j in range(2):
                o('Core',(.211*k,.485+j*.085,.59),(.024,.024,.012),GOLD)
        o('Core',(0,.835,.665),(.089,.089,.059),GOLD)
        flower(o,'Head',(.55,.399,.455),.149,'ffbf31')
        flower(o,'Head',(.422,.513,.438),.094,CREAM)


def water(r,i,color):
    o=r.oval
    koi=i==11
    accent='fc613c' if koi else '7974c8'
    o('Core',(0,1.189,-.123),(.711,.574,.807),color,fur=.026,n=48,m=32)
    o('Core',(0,1.047,.302),(.548,.428,.325),CREAM,fur=.02)
    o('Tail',(.305,.036,-.102),(.575,.313,.386),accent if koi else color,.246,.025)
    for k,s in [(-1,'L'),(1,'R')]:
        o(s+'Arm',(.12*k,-.203,.13),(.161,.369,.167),accent,.52*k,.022,taper=.18)
        if koi:
            # Pleated cheek fins and a forked, gold-tipped ribbon tail.
            for j in range(3):
                a=(j-1)*.49
                o(s+'Ear',(k*(.166+.064*cos(a)),.245*sin(a),-.078),(.26,.128,.074),
                  ['f77732','ffb442','fd6233'][j],a*k,.013)
            o('Tail',(.87,.215+.266*k,-.17),(.44,.193,.129),accent,.589*k,.019,taper=.33*k)
            o('Tail',(1.069,.246+.358*k,-.122),(.252,.12,.077),'ffb43d',.517*k,.01)
        else:
            o('Tail',(.91+.152*k,.912,-.186),(.163,.321,.112),accent,-.81*k,.018)
    if koi:
        flower(o,'Head',(.45,.425,.552),.153,'db3451')
        o('Core',(0,1.008,0),(.701,.095,.697),'dd3531',fur=.012)
        o('Core',(0,.98,.704),(.119,.114,.054),GOLD)
        o('Core',(0,.988,.752),(.052,.051,.024),'b92c2a')
    else:
        o('Tail',(.662,.375,-.173),(.248,.52,.199),color,-.433,.019)
        # Pearl spiral, progressively smaller at the tip.
        t=np.linspace(0,1,80)
        r.tube('Head',vec(.074*t,.592+.565*t,.214+.072*t),.145-.125*t,'ffe4ad',24)
        a=t*tau*3.5
        r.tube('Head',vec(.074*t+(.143-.122*t)*np.sin(a),.592+.561*t,
                          .214+.072*t+(.143-.122*t)*np.cos(a)),.024-.013*t,GOLD,12)
        for j in range(11):
            a=(j-5)*.276
            o('Core',(.67*sin(a),.957+.11*a*a,.667*cos(a)),(.087,.085,.078),'ffddaf' if j==5 else 'a7eee7')
        for k in [-1,1]:
            for j in range(3):
                x=k*(.48+.084*j)
                y=.196+.065*(j%2)
                o('Head',(x,y,r.depth(x,y)+.037),(.032,.032,.021),'f8f4ff')


def sky(r,i,color):
    o=r.oval
    for k,s in [(-1,'L'),(1,'R')]:
        w=s+'Wing'
        if i==13:
            o(w,(k*.302,-.017,0),(.417,.273,.211),'287dba',k*.34,.021)
            for j in range(4):
                o(w,(k*(.356+j*.106),-.193+.103*j,.05),(.275,.115,.159),
                  ['185591','206ca5','2d93c3','8bdfde'][j],k*(-.84+.39*j),.019)
            o('Head',(0,-.14,.816),(.118,.072,.095),'ffa12a',fur=.005)
            o('Head',(.134*k,.686,-.054),(.096,.257,.138),'338abd',-.52*k,.02)
            o('Core',(.146*k,.783,.578),(.09,.112,.036),'ffac46',k*.438)
        else:
            # Silk moth with four hinged eyespot panels and curved feelers.
            for j in range(2):
                a=k*(.755 if j else -.484)
                x,y=(.505,.317) if j else (.455,-.135)
                for depth,f,c in [(0,1.,'985493'),(.052,.88,'ed7da4'),(.099,.68,'ffbbba')]:
                    o(w,(k*x,y,depth),(.546*f,.279*f,.078),c,a,.01)
                o(w,(k*(x+.179),y+.13*(1 if j else -1),.161),(.114,.101,.038),'fff5cd',a)
                o(w,(k*(x+.179),y+.13*(1 if j else -1),.194),(.072,.062,.021),'cc6298',a)
            t=np.linspace(0,1,28)
            r.tube(s+'Ear',vec(k*(-.252+.286*t*t),.069+.398*t,.082),.029,'7d395f',12)
            o(s+'Ear',(.036*k,.472,.082),(.083,.088,.088),GOLD,fur=.013)
    if i==13:
        o('Head',(0,.771,-.025),(.091,.206,.117),'3075ad',fur=.02)
        o('Core',(0,.986,0),(.642,.118,.625),'ff8a2f',fur=.011)
        o('Core',(.357,.812,.526),(.124,.261,.063),'ffc349',.492,.01)
    else:
        for j in range(12):
            a=tau*j/12
            o('Core',(.544*sin(a),.956,.519*cos(a)),(.171,.169,.171),CREAM,fur=.021)
        flower(o,'Core',(0,.882,.676),.172,'de477d')
