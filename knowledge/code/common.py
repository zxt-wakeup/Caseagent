#!/usr/bin/env python
# coding: utf-8

def conf2classname(s):
        rslt = ""
        flag = 1
        for i in s:
            if flag == 1:
                rslt += i.upper()
                flag = 0
            else:
                if i=="_":
                    flag = 1
                else:
                    rslt += i
        return rslt