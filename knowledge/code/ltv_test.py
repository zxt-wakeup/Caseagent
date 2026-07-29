import sys

#mbr_id,store_code,bill_origin_money,actual_bill_money,date_no,ds

last = ""
last_date_no = 0
pos_cnt = [0]*5
origin_ltv = [0.0]*5
actual_ltv = [0.0]*5
ltv = [0.0]*5
date_diff = 0
window = []
#for v in data:
for line in sys.stdin:
    v = line[:-1].split("\t")
    mbr_id = v[0]
    date_no = int(v[4])
    if last == "" or last != mbr_id:
        last_date_no = date_no
        pos_cnt = [0]*5
        origin_ltv = [0.0]*5
        actual_ltv = [0.0]*5
        date_diff = 0
        window = [0.0]*date_no
        window.append(float(v[3]))
        for i in range(5):
            ltv[i] = float(v[3])
        
    if last == mbr_id:
        while len(window)<date_no+1:
            window.append(window[last_date_no])
        window[date_no]+=float(v[3])
        
        ltv[0] = window[date_no] 
        if date_no > 361:
            ltv[4] = window[date_no] - window[date_no-361] 
            
        if date_no > 181:
            ltv[3] = window[date_no] - window[date_no-181] 
            
        if date_no > 91:
            ltv[2] = window[date_no] - window[date_no-91] 
            
        if date_no > 31:
            ltv[1] = window[date_no] - window[date_no-31] 
        
        if date_no - last_date_no > 360:
            pos_cnt[4] = 0
            origin_ltv[4] = 0
            actual_ltv[4] = 0
        if date_no - last_date_no > 180:
            pos_cnt[3] = 0
            origin_ltv[3] = 0
            actual_ltv[3] = 0
        if date_no - last_date_no > 90:
            pos_cnt[2] = 0
            origin_ltv[2] = 0
            actual_ltv[2] = 0
        if date_no - last_date_no > 30:
            pos_cnt[1] = 0
            origin_ltv[1] = 0
            actual_ltv[1] = 0
        
        
    for i in range(5):
        pos_cnt[i] += 1
        origin_ltv[i] += float(v[2])
        actual_ltv[i] += float(v[3])
        
    
    
        
        
    rslt = [mbr_id,v[5],v[1],date_no-last_date_no]+pos_cnt+origin_ltv+actual_ltv+ltv
    if v[5] >= '20230101':
        print('\t'.join([str(i) for i in rslt]))

    last = mbr_id
    last_date_no = date_no