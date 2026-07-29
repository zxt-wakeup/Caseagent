import sys

data = []
last = ""
qty = []

LAG_FEATURE_CNT  = 14
FE_FEATURE_CNT = 11

def fe():
    list_qty = qty
    day_cnt = len(list_qty)
    row_tmp = []
    data_lag = []
    data_lag.append([0]* LAG_FEATURE_CNT )
    data_fe = []
    data_fe.append([0]* FE_FEATURE_CNT )
    for i in range(day_cnt-1):
        if i < LAG_FEATURE_CNT:
            row_tmp = [list_qty[i]] + row_tmp 
        else:
            row_tmp = [list_qty[i]] + row_tmp[:-1] 
            
        row_lag = row_tmp + [0]*(LAG_FEATURE_CNT - i - 1)
        data_lag.append(row_lag)

        row_fe = []
        row_fe = [
                    sum(row_lag[:2]),
                    sum(row_lag[:3]),
                    sum(row_lag[:7]),
                    sum(row_lag[7:9]),
                    sum(row_lag[7:10]),
                    sum(row_lag[7:]),
                 ]
        row_fe.append(1.0 if row_lag[7]==0 else row_lag[0]/row_lag[7])
        row_fe.append(1.0 if row_fe[3]==0 else row_fe[0]/row_fe[3])
        row_fe.append(1.0 if row_fe[4]==0 else row_fe[1]/row_fe[4])
        row_fe.append(1.0 if row_fe[5]==0 else row_fe[2]/row_fe[5])
        row_fe.append(1.0/7 if row_fe[2]==0 else row_lag[6]/row_fe[2])
        data_fe.append(row_fe)
        
    for i in range(len(data)):
        data[i] += data_lag[i]
        data[i] += data_fe[i]
     
def output():
    for v in data:
        print("\t".join([str(i) for i in v]))
    
for line in sys.stdin:
    v = line[:-1].split("\t")
    key = v[0]+"-"+v[5]
    if last != "" and last != key:
        fe()
        output()
        qty = []
        data = []
    qty.append(float(v[18]))
    data.append(v)
    last = key
fe()
output()