--odps sql 
--********************************************************************--
--创建时间:2023-01-29 11:03:24
--创建者:孙文润 
--所属主题：菜品推荐
--功能说明：菜品推荐会员常点标签日志表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb AS (SELECT label_code--标签id',
	  ,label_name --标签名称',
      ,version
	  ,adb_time --业务时间',
      ,ds
      ,CAST (COUNT(DISTINCT mbr_id) AS DOUBLE) AS cnt_mbr  --会员数量
      ,CAST (COUNT(DISTINCT dish_code) AS DOUBLE) AS cnt_dish --菜品数量
      ,CAST (SUM(sales_qty) AS DOUBLE) AS cnt_sales_qty  --菜品份数
      ,CAST (SUM(dish_price) AS DOUBLE) AS cnt_dish_price  --菜品价值
FROM alg_prd.ads_dish_recommend_constant_label_log_di
WHERE ds <= '${bizdate}'
  AND ds >= '${yestday}'
GROUP BY label_code,label_name,version,adb_time,ds
)
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_constant_label_verify_di PARTITION (ds= '${bizdate}')
SELECT bz.label_code--标签id',
	  ,bz.label_name --标签名称',
      ,bz.version
	  ,bz.adb_time --业务时间',
      ,bz.cnt_mbr  --会员数量
      ,IF(NVL(yz.cnt_mbr,0) = 0,0,ROUND(bz.cnt_mbr/yz.cnt_mbr - 1,4)) AS cnt_mbr_ftn
      ,bz.cnt_dish --菜品数量
      ,IF(NVL(yz.cnt_dish,0) = 0,0,ROUND(bz.cnt_dish/yz.cnt_dish - 1,4)) AS cnt_dish_ftn
      ,bz.cnt_sales_qty  --菜品份数
      ,IF(NVL(yz.cnt_sales_qty,0) = 0,0,ROUND(bz.cnt_sales_qty/yz.cnt_sales_qty - 1,4)) AS cnt_sales_qty_ftn
      ,bz.cnt_dish_price  --菜品价值
      ,IF(NVL(yz.cnt_dish_price,0) = 0,0,ROUND(bz.cnt_dish_price/yz.cnt_dish_price - 1,4)) AS cnt_dish_price_ftn
	  ,GETDATE() AS etl_time --数据写入时间'
FROM tb AS bz
LEFT JOIN tb AS yz
       ON bz.label_code = yz.label_code
      AND yz.ds = '${yestday}'
WHERE bz.ds= '${bizdate}'
;

