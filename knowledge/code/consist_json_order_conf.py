import sys,datetime,json
from odps.udf import annotate
import json
# @annotate("string->string")
@annotate("*->string")

class udf_log(object):
    def __init__(self):
        pass   

    def evaluate(self, order_date,col1_new):
        order_date = eval(order_date)
        no_order_date = list(set(col1_new)-set(order_date))
        no_order_date.sort()
        data = {"no_order_date":no_order_date}
        data["order_date_list"] = order_date
        rslt = json.dumps(data)
        return rslt