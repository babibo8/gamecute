"""Seasonal companions. Three ages per species share one articulated skeleton."""
import numpy as np
from math import sin, cos, tau
from meadow import flower, CREAM, GOLD
from sculpt import mix, ramp

RIG = [8, 1, 3, 2]
COAT = ['c1e3fb','ffa8af','7ee0d5','db622e']
ACCENT = ['6682cf','b82e58','068e9e','88402a']
SCALE = [3.88,3.96,3.99,4.05]


def dye(actor,x,y,z,c):
    kind=(actor-15)//3
    a=abs(x)
    def patch(color,d):
        return mix(c,color,ramp(z*6)*ramp((1-d)*6))
    if kind==3:
        c=patch('6b3634',((a-.334-.58*y)/.17)**2+((y+.14)/.245)**2)
        c=patch(CREAM,((a-.503+.69*y)/.185)**2+((y-.03)/.417)**2)
        c=patch(CREAM,((a-.285)/.116)**2+((y-.236)/.077)**2)
    if kind==0:
        c=patch(CREAM,((a-.29)/.379)**2+((y+.092)/.42)**2)
    if kind==2:
        c=mix(c,'fff8da',ramp((-y-.285+.22*x*x)*14))
    else:
        c=patch(CREAM,(x/.355)**2+((y+.194)/.222)**2)
    return c


def details(r,actor,coat):
    kind,age=divmod(actor-15,3)
    o=r.oval
    edge=ACCENT[kind]
    if kind==2:
        o('Core',(0,1.17,-.139),(.679,.574,.797),coat,fur=.026)
        o('Core',(0,1.088,.344),(.512,.408,.296),CREAM,fur=.024)
        o('Tail',(.31,.046,-.116),(.57,.307,.299),coat,.327,.023)
        o('Head',(0,.627,-.201),(.147,.246+.052*age,.225),edge,-.35,.016)
    if kind==3:
        for j in range(7):
            t=j/6
            o('Tail',(.286+.79*t,.068+.63*t*t,-.18-.27*t),
              (.232,.254-.09*t**4,.222),('843932' if j%2 else coat) if j<6 else CREAM,-.87,.034)
    for k,s in [(-1,'L'),(1,'R')]:
        ear=s+'Ear'
        if kind in [0,3]:
            o(ear,(.024*k,.107,0),(.241,.262+age*.052,.163),coat,-k*.37,.03,taper=-.49)
            o(ear,(.024*k,.129,.104),(.149,.161+age*.036,.078),'ed9a9e',-k*.37,.013,taper=-.47)
            if kind==0:
                for j in range(3+age):
                    o(s+'Wing',(k*(.27+j*.089),-.114+j*.095,.022),(.321,.134,.115),
                      ['8a9ee1','accaff','b9defa','d9f6ff',CREAM][j],k*(.11+j*.137),.022)
        elif kind==1:
            o(ear,(k*.291,-.149,.019),(.241,.461+.086*age,.209),coat,k*.37,.034)
            o(ear,(k*.332,-.193,.153),(.142,.311+.068*age,.092),'fa7f92',k*.37,.015)
            o('Head',(k*.263,.716,.027),(.064,.16,.058),'78b953',-.87*k,.012)
        else:
            o(s+'Arm',(.115*k,-.198,.14),(.161,.331,.176),edge,.52*k,.018)
            o(ear,(k*.193,.021,-.082),(.29+.046*age,.242,.114),coat,.426*k,.021,taper=.33)
            o(ear,(k*.249,.061,.007),(.182,.075,.048),'e3ffe1',.426*k,.011)
            o('Tail',(.857,.251+.226*k,-.15),(.371,.182,.133),edge,.74*k,.022)
            for j in range(3):
                x=k*(.493-.107*j)
                y=.198+.063*(j%2)
                o('Head',(x,y,r.depth(x,y)+.033),(.032,.032,.021),CREAM)
    # A sprig, a garland and a collar mark successive growth milestones.
    if kind==0:
        for j in range(5):
            a=tau*j/5
            o('Head',(.081*sin(a),.418+.081*cos(a),.703),(.068,.118,.039),GOLD,-a,taper=-.45)
    elif kind==1:
        flower(o,'Head',(-.48,.479,.504),.192,'fff1db')
    elif kind==2:
        for j in range(5):
            a=(j-2)*.38
            o('Head',(.49+.086*sin(a),.392+.101*cos(a),.497),(.061,.13,.038),'ffb495',-a)
        o('Head',(.49,.383,.566),(.075,.075,.065),CREAM)
    else:
        for j in [-1,0,1]:
            o('Head',(.414+.087*j,.495+.038*(1-abs(j)),.479),(.075,.158,.052),'ffbf32',-.72*j,.01,taper=-.33)
    if age:
        y=1.013 if kind==2 else .907
        o('Core',(0,y,0),(.684,.116,.681),edge,fur=.013)
        o('Core',(0,y-.086,.664),(.122,.119,.058),GOLD)
        if age==2:
            for k in [-1,1]:
                o('Core',(.186*k,y-.064,.642),(.169,.135,.069),edge,.379*k,.014)
            flower(o,'Core',(0,y-.072,.733),.119,CREAM)
