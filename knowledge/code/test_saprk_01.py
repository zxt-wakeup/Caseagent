# -*- coding: utf-8 -*-

import os
from pyspark.sql import SparkSession

if __name__ == '__main__':

    # 本地调试时添加，MaxCompute运行时需要删除，否则会报错
    # .master("local[4]") \
    spark = SparkSession \
        .builder \
        .appName("test_pyspark") \
        .getOrCreate()

    spark.sql("""
    select * from alg_prd.ads_mbr_unblock_df
    where ds='20250511'
    """).show()
                