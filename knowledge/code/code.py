import sys,json

class rule_conf:
    def __init__(self,v):
        self.rule_text = v[1]
        self.level = v[3]
        self.expire = v[2]
        self.level_name = v[4]
        self.rule_tag = v[5]
        self.valid_prop = int(v[6])

def get_rule_conf():
    dic = {}
    f_in =open('rule_v3.conf', mode='r')
 
    for line in f_in:
        v = line[:-1].split("\t")
        rc = rule_conf(v)
        dic[v[0]] = rc
    return dic


for line in sys.stdin:
    code  = line[:-1]   
    dic_rule = get_rule_conf()
    
    # if code in dic_rule:
    #     reason = dic_rule[code].rule_text
    # else:
    #     reason = "1"
    # print(reason)

    try:
        if code in dic_rule:
            reason = dic_rule[code].rule_text
        else :
            reason = "1"
    except Exception as e :
        reason = "flase"

    print(reason)