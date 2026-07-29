# -*- coding: UTF-8 -*-
from odps.udf import annotate
from datetime import datetime,timedelta

@annotate("string->string")
class udf_Order(object):
    def __init__(self):
        pass
    
    def sort_time_ranges(self,text):
        sorted_ranges = sorted(text,key=lambda x:datetime.strptime(x.split('-')[0],'%H:%M'))
        
        return sorted_ranges
    
    def evaluate(self,x):
        #将00:00-00:10,12:13-16:13,19:57-23:59变为['00:00-00:10', '12:13-16:13', '19:57-23:59']后排序
        text=x.split(",")
        v = self.sort_time_ranges(text)
            
        
        #找累计时长
        begin = datetime.strptime(v[0].split("-")[0],'%H:%M')
        end = datetime.strptime(v[0].split("-")[1],'%H:%M')
        rslt = timedelta()
        
        if len(v)<2:
            rslt += end - begin
        else:
            for i in range(1,len(v)):
                begin_tmp = datetime.strptime(v[i].split("-")[0],'%H:%M')
                end_tmp = datetime.strptime(v[i].split("-")[1],'%H:%M')
                
                if begin_tmp <= end:
                    end = max(end_tmp,end)
                    
                else:
                    rslt += end - begin
                    begin = begin_tmp
                    end = end_tmp

            rslt += end-begin 

        minutes = rslt.total_seconds() / 60
        
        return str(minutes)