# -*- coding: UTF-8 -*-
from odps.udf import annotate
from odps.distcache import get_cache_file
import re
import os
import sys
import json

class udf_log(object):
    def __init__(self):
        cache_file = get_cache_file('log_conf.txt')
        kv = {}
        key = []
        for line in cache_file:
            line = line.strip()
            if not line:
                continue
            k,v = line.split('=')
            kv[k] = str(v)
            key.append(k)
        cache_file.close()
        self.kv = kv
        self.key = key
    def evaluate(self, arg):
        try :
            result = ''
            json_log = json.loads(arg)
            for k0 in self.key:
                res1 = ''
                v1 = self.kv.get(k0).split(',')
                for i in range(0,len(v1)):
                    v2 = v1[i].split(':')
                    out = json_log[k0][v2[0]]
                    res0 = v2[1] + " : " + str(out)
                    res1 = res1 + res0 + '\n' 
                if "status" in json_log[k0] and json_log[k0]["status"] == 1:
                    res1 += '入参校验未通过，计算失败！'+ '\n'
                elif "status" in json_log[k0] and json_log[k0]["status"] == 2:
                    res1 += '今日不可开货！'+ '\n'
                elif "status" in json_log[k0] and json_log[k0]["status"] == 0:
                    res1 += '计算完成！'+ '\n'
                else :
                    res1 += '=============='+ '\n'
                result = result + res1 

            return result
        except Exception:
            return arg

