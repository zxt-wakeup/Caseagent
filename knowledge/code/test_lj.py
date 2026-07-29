##@resource_reference{"log_conf.ini"}

# -*- coding: UTF-8 -*-
from odps.udf import annotate
from odps.distcache import get_cache_file
import re
import os
import sys
import configparser
import json

#引入资源至工作空间。
sys.path.append(os.path.dirname(os.path.abspath('log_conf.txt'))) 

class udf_log(object):
    def __init__(self):
        cache_file = get_cache_file('log_conf.txt')
        kv = {}
        for line in cache_file:
            line = line.strip()
            if not line:
                continue
            k, v = line.split()
            kv[k] = v
        cache_file.close()
        self.kv = kv
    def evaluate(self, arg):
        a = self.kv[k]
        return a 
arg = ''
test_udf = udf_log()
a = test_udf.evaluate(arg)
print(a)