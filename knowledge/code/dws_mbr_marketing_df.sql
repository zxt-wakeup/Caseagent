--odps sql 
--********************************************************************--
--创建时间:2024-06-04 19:33:39
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-----------------标签项---------------------------
WITH tb AS (
    SELECT mbr_id
            ,rank() OVER (PARTITION BY a.ds ORDER BY average_reduce_money DESC) AS average_reduce_money_desc
            ,rank() OVER (PARTITION BY a.ds ORDER BY bill_pre_pro DESC) AS bill_pre_pro_desc 
            ,a.ds
        FROM alg_prd.dwd_mbr_marketing_df AS a
        WHERE a.ds = '${bizdate}'
        AND a.bill_count > 0
  --AND a.mbr_id = 'n-108119673798048'
)
,tb2 AS (
    SELECT mbr_id 
       ,row_number() OVER (PARTITION BY ds ORDER BY ROUND((tb.average_reduce_money_desc + tb.bill_pre_pro_desc)/2,2) ASC) AS rn
    FROM tb 
)
,tb_count AS (
    SELECT COUNT(1) AS tb_ct
    FROM tb2
)
,tb3 AS (
    SELECT mbr_id 
       ,CASE WHEN rn <= (SELECT tb_ct FROM tb_count)/3 THEN 1
             WHEN rn > (SELECT tb_ct FROM tb_count)/3 AND rn <= (SELECT tb_ct FROM tb_count)/3*2 THEN 2
             --WHEN rn < (SELECT tb_ct FROM tb_count) THEN 3
        ELSE 3 END AS zb             
    FROM tb2
)

INSERT OVERWRITE TABLE  alg_prd.dws_mbr_marketing_df PARTITION (ds='${bizdate}')
SELECT a.mbr_id         
      ,mbr_level_name       --会员等级
      ,b.belong_city_name   --归属城市
      ,CASE WHEN a.bill_count = 1 THEN 1
            WHEN a.bill_count = 2 THEN 2
            WHEN a.bill_count >= 3  AND a.bill_count < 5 THEN 3
            WHEN a.bill_count >= 5  AND a.bill_count < 10 THEN 4
            WHEN a.bill_count >= 10 AND a.bill_count < 20 THEN 5
            WHEN a.bill_count >= 20 THEN 6
        ELSE NULL END AS bill_count  --完单量分组 1单	2单	3~5单	5~10单	10~20单	20单及以上
      ,CASE WHEN a.account_money < 200 THEN 1
            WHEN a.account_money >= 200  AND a.account_money < 500 THEN 2
            WHEN a.account_money >= 500  AND a.account_money < 1000 THEN 3
            WHEN a.account_money >= 1000  AND a.account_money < 5000 THEN 4
            WHEN a.account_money >= 5000 AND a.account_money < 10000 THEN 5
            WHEN a.account_money >= 10000 THEN 6
        ELSE NULL END AS account_money  --消费金额 200以内	200~500	500~1000	1000~5000	5000~10000	10000及以上
      ,CASE WHEN a.reg_time < 90 THEN 1
            WHEN a.reg_time >= 90  AND a.reg_time < 180 THEN 2
            WHEN a.reg_time >= 180  AND a.reg_time < 365 THEN 3
            WHEN a.reg_time >= 365  AND a.reg_time < 730 THEN 4
            WHEN a.reg_time >= 730 AND a.reg_time < 1095 THEN 5
            WHEN a.reg_time >= 1095 THEN 6
        ELSE NULL END AS reg_time  --会员时长	3个月以内	3~6个月	6~12个月	1~2年	2~3年	3年及以上
      ,CASE WHEN a.avg_money < 100 THEN 1
            WHEN a.avg_money >= 100  AND a.avg_money < 150 THEN 2
            WHEN a.avg_money >= 150  AND a.avg_money < 200 THEN 3
            WHEN a.avg_money >= 200  AND a.avg_money < 300 THEN 4
            WHEN a.avg_money >= 300 AND a.avg_money < 500 THEN 5
            WHEN a.avg_money >= 500 THEN 6
        ELSE NULL END AS avg_money  --平均单价	100以内	100~150	150~200	200~300	300~500	500及以上
      ,CASE WHEN a.account_money_psd < 100 THEN 1
            WHEN a.account_money_psd >= 100  AND a.account_money_psd < 150 THEN 2
            WHEN a.account_money_psd >= 150  AND a.account_money_psd < 200 THEN 3
            WHEN a.account_money_psd >= 200  AND a.account_money_psd < 300 THEN 4
            WHEN a.account_money_psd >= 300 AND a.account_money_psd < 500 THEN 5
            WHEN a.account_money_psd >= 500 THEN 6
        ELSE NULL END AS account_money_psd  --平均单价标准差	100以内	100~150	150~200	200~300	300~500	500及以上
       ,ROUND((tb.average_reduce_money_desc + tb.bill_pre_pro_desc)/2,2) AS average_pro  --优惠权重
       ,reduce_money_book_pro   --优惠金额占比
       ,tb3.zb AS average_pro_zb  --优惠权重分层 前1/3 为1 中间1/3 为2 后1/3 为3
FROM alg_prd.dwd_mbr_marketing_df AS a
LEFT JOIN edw_prd.dws_mbr_belong_df AS b 
       ON a.mbr_id = b.mbr_id 
      AND b.ds = '${bizdate}'
LEFT JOIN tb
       ON a.mbr_id = tb.mbr_id 
LEFT JOIN tb3
       ON a.mbr_id = tb3.mbr_id 
WHERE a.ds = '${bizdate}'
  AND a.bill_count > 0
  --AND a.mbr_id = 'n-108119673798048'
;