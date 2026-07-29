# -*- coding: UTF-8 -*-
from odps.udf import annotate
from odps.distcache import get_cache_file
import re
import os
import sys

sys.path.insert(0, "work/packaging.21.3.zip" )
sys.path.insert(0, "work/pytz.zip" )
sys.path.insert(0, "work/six.1.16.0.zip" )
sys.path.insert(0, "work/python_dateutil.zip" )
sys.path.insert(0, "work/pandas.1.2.4.zip" )
sys.path.insert(0, "work/scipy.1.3.2.zip" )
sys.path.insert(0, "work/patsy.0.5.2.zip" )
sys.path.insert(0, "work/numpy-1.19.2.zip" )
sys.path.insert(0, "work/statsmodels.0.13.2.zip" )
from statsmodels.tsa.holtwinters import ExponentialSmoothing
import pandas as pd

@annotate("string->string")
class udf_hw(object):
    def __init__(self):
        pass

    def evaluate(self,text):
        v = text.split(",")
        v = [int(i) for i in v]
        if len(v) < 14:
            return "0" 
        c = {"y" : v}
        pred_size = 7
        df = pd.DataFrame(c)
        y = df.interpolate("slinear")
        hw_fit = ExponentialSmoothing(y,seasonal_periods=7,trend='additive',seasonal='additive').fit()
        item_pred = hw_fit.predict(0,df.shape[0]+pred_size)
        #df = pd.concat([df,item_pred],axis=1)
        #df.columns = ["real","pred"]
        return ','.join([str(i) for i in list(item_pred)[-pred_size:]])




