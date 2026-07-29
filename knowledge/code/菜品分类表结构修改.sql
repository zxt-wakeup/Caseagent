--odps sql 
--********************************************************************--
--创建时间:2022-09-06 10:28:09
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--hw 菜品分类
select * from alg_prd.dwd_forecast_dish_calssify_model_di where ds = 20220904 limit 10;


--hw 桌数预测
select * from alg_prd.dwd_forecast_table_model_di where ds = 20220904 limit 10;

--lgbm 菜品分类
select * from alg_prd.dwd_forecast_dish_classify_model_di where ds = 20220905  AND store_code = '100644';

--hw dws
SELECT * FROM alg_prd.dws_forecast_dish_calssify_result_di where ds = 20220905 AND store_code = '100644';

--hw lgbm 合并表
SELECT * FROM alg_prd.dwd_forecast_dish_calss_model_di where ds = 20220905 AND store_code = '100644';


--1.修改菜品分类表结构及任务输出
--1.先从菜品分类hw下手
drop table alg_prd_dev.dwd_forecast_dish_calss_model_di;
drop table alg_prd.dwd_forecast_dish_calss_model_di;

CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_forecast_dish_calss_model_di
(
    store_code    				STRING COMMENT '门店ID',
    dish_type_children_code     STRING COMMENT '菜品小类',
    forecast_date STRING COMMENT '预测日',
    forecast_qty  STRING COMMENT '预测销量',
    calc_log      STRING COMMENT '预测日志',
    version       STRING COMMENT '版本号'
) 
COMMENT '菜品分类销量预测模型表'
PARTITIONED BY
(
    ds            STRING,
    source        STRING COMMENT '类型：hw/lgbm等'
);




 

hw下线
dwd_forecast_dish_calssify_model_di  --已下线
dws_forecast_dish_calssify_result_di --已下线
hw修改
ads_forecast_dish_calssify_evaluation_di --hw已更新0905
重构新增
    hw新增
    dwd_forecast_dish_calss_model_di --hw已更新0905分区

lgbm新增
    dwd_forecast_dish_calss_model_di
lgbm修改
ads_forecast_dish_calssify_evaluation_di  --已改完需要验证

新增dws优化表
dws_forecast_dish_calss_result_di



--比对
--原来
SELECT pred_date,sum(pred_qty) FROM alg_prd.dws_forecast_dish_calssify_result_di where ds = 20220904
group by pred_date;
--现在
SELECT forecast_date,sum(forecast_qty) FROM alg_prd.dwd_forecast_dish_calss_model_di where ds = 20220904
group by forecast_date;



SELECT adb_time,SUM(pred_qty),SUM(real_qty) FROM alg_prd.ads_forecast_dish_calssify_evaluation_di where ds >= 20220905 AND source = 'hw'
group by adb_time


drop table alg_prd_dev.dws_forecast_dish_calss_result_di;
drop table alg_prd.dws_forecast_dish_calss_result_di;
CREATE TABLE IF NOT EXISTS alg_prd_dev.dws_forecast_dish_calss_result_di
(
    store_code              STRING COMMENT '门店ID',
    dish_type_children_code STRING COMMENT '菜品小类编码',
    forecast_date           STRING COMMENT '预测日',
    forecast_qty            STRING COMMENT '预测销量',
    calc_log                STRING COMMENT '预测日志',
    version                 STRING COMMENT '版本号',
    source        STRING COMMENT '来源'
) 
COMMENT '菜品分类销量模型预测最终优化表'
PARTITIONED BY
(
    ds                      STRING
);


SELECT priority,
source,
type FROM alg_prd.ods_forecast_model_priority WHERE type is not null;

INSERT INTO TABLE alg_prd.ods_forecast_model_priority PARTITION (type = 'forecast_dish_calss')
SELECT '50' AS priority,'holiday' AS source ;


SELECT forecast_date,COUNT(1),sum(forecast_qty)
FROM alg_prd.dwd_forecast_dish_calss_model_di
WHERE ds='20220906'
AND source='lgbm'
GROUP BY forecast_date;


SELECT adb_time,COUNT(1),sum(qty)
FROM alg_prd.dwd_forecast_dish_classify_model_di
WHERE ds='20220906' 
GROUP BY adb_time;

