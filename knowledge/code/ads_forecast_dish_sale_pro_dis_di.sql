--odps sql 
--********************************************************************--
--创建时间:2022-12-26 15:23:25
--创建者:孙文润 
--所属主题：(例如：算法域)
--功能说明：菜品销量预测概率分布
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



--INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_sale_pro_dis_di PARTITION (ds = '${bizdate}')
SELECT a.store_code         --门店编码
      ,a.dish_unicode       --菜品唯一编码
      ,a.dish_name          --菜品名称
      ,MAX(a.adb_time) AS biz_date        --销售日
      --,forecast_qty
      --,tb.stock_usage
      ,ROUND(stddev(IF(NVL(a.forecast_qty,0)>0,a.forecast_qty,0)),2) --预测量
      ,a.version AS forecast_version --版本
      ,a.source  AS source           --来源
      ,MAX(j.ds)      AS calc_date        --计算日
      ,GETDATE() AS etl_time         --数据时间
FROM alg_prd.dwd_forecast_dish_psd_di a 
WHERE ds = '${bizdate}'
AND EXISTS(SELECT 1
        FROM cmdm.dim_itm_dish AS dim
            WHERE  
                dish_type IN ('1','2')
            AND is_delete = 'N' 
            AND 
                ds = '${bizdate}')

;





CREATE TABLE IF NOT EXISTS alg_prd.ads_forecast_dish_sale_pro_dis_di(
	store_code STRING COMMENT '门店ID',
	dish_unicode STRING COMMENT '菜品唯一编码',
	dish_name STRING COMMENT '菜品名称',
	biz_date STRING COMMENT '销售日',
	forecast_std STRING COMMENT '销量预测标准差',
	forecast_version STRING COMMENT '版本',
	source STRING COMMENT '来源',
	calc_date STRING COMMENT '计算日',
	etl_time STRING COMMENT '数据时间'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品销量预测概率分布_自动开货');

