#!/usr/bin/env python
#-*-coding:utf-8-*-
import sys,json

last_key = ""
last_key1 = ""

dic = {}
data = []
result = []

time_series = [["10:00","10:30","11:00","11:30","12:00","12:30","13:00","13:30","14:00","14:30","15:00"]
               ,["15:30","16:00","16:30","17:00","17:30","18:00","18:30","19:00","19:30","20:00","20:30","21:00","21:30","22:00","22:30"]
               ,["00:00","00:30","01:00","01:30","02:00","02:30","03:00","03:30","04:00","04:30","05:00","05:30","06:00","06:30","07:00","07:30","23:00","23:30"]]


def save(k,data):
    v = k.split("\t")
    k1 = '\t'.join(v[0:4])
    #print(data)
    k2 = ':'.join([i if len(i)==2 else "0"+i for i in v[4:]])
    pred_speed = (sum(data) - max(data) - min(data))/(len(data)-2) if len(data)>2 else sum(data)/len(data)
    dic[k2] = pred_speed

def output(k,dic):
    v = k.split("\t")
    rslt = {}
    rslt["stat"] = {}
    market_type = int(v[1])-1
    for ts in dic:
        itm = dic[ts] 
        rslt["stat"][ts] = itm
    #print(dic)
    #result.append(k.split("\t")+[json.dumps(rslt)])
    print(k+"\t"+json.dumps(rslt))

n = 0


for line in sys.stdin:
    v = line[:-1].split("\t")
    key = '\t'.join([str(i) for i in v[0:6]])
    key1 = '\t'.join([str(i) for i in v[0:4]])
    
    if last_key != "" and key != last_key:
        save(last_key,data)
        data = []
        n = 0
    if last_key1 != "" and key1 != last_key1:
        output(last_key1,dic)
        dic = {}
    if n<8 :
        data.append(float(v[7]))
    n+=1
    
    
    last_key = key
    last_key1 = key1
save(last_key,data)
output(last_key1,dic)