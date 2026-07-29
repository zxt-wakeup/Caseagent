--ODPS Script
--********************************************************************--
--author:侯明辉-杜娅丽组
--create time:2024-12-03 22:08:26
--********************************************************************--
import os
from pyspark.sql import SparkSession

from mc.service.udf.udfs import udf_squared, udf_numpy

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

    # 验证UDF
    # https://docs.databricks.com/spark/latest/spark-sql/udf-python.html#
    spark.udf.register("udf_squared", udf_squared)
    spark.udf.register("udf_numpy", udf_numpy)

    tableName = "test_pyspark1"
    df = spark.sql("""select id,
        udf_squared(age) age1,
        udf_squared(age) age2,
        udf_numpy() udf_numpy
      from %s """ % tableName)
    print("rdf count, %s\n" % df.count())
    df.show()