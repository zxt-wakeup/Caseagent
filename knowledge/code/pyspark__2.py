# -*- coding: utf-8 -*-

import os
from pyspark.sql import SparkSession

def noop(x):
    import socket
    import sys
    host = socket.gethostname() + ' '.join(sys.path) + ' '.join(os.environ)
    print('host: ' + host)
    print('PYTHONPATH: ' + os.environ['PYTHONPATH'])
    print('PWD: ' + os.environ['PWD'])
    print(os.listdir('.'))
    return host

if __name__ == '__main__':

    # 本地调试时添加，MaxCompute运行时需要删除，否则会报错
    # .master("local[4]") \
    spark = SparkSession \
        .builder \
        .appName("test_pyspark") \
        .getOrCreate()

    sc = spark.sparkContext
    # 验证系统当前环境变量
    rdd = sc.parallelize(range(10), 2)
    hosts = rdd.map(noop).distinct().collect()
    print(hosts)
                