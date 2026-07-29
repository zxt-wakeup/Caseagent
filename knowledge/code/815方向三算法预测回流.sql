CREATE TABLE IF NOT EXISTS hzy_forecastv1_return0815(
        mbr_id STRING COMMENT '会员编码',
         coupon_type STRING COMMENT '券分类'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='版本一的预测结果');

drop  table if exists hzy_forecastv2_return0815;
CREATE TABLE IF NOT EXISTS hzy_forecastv2_return0815(
        mbr_id STRING COMMENT '会员编码',
         coupon_type STRING COMMENT '券分类'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='版本二的预测结果');




SELECT COUNT(1)  from hzy_forecastv2_return0815 WHERE ds = MAX_PT("hzy_forecastv2_return0815");