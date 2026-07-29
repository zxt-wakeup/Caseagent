--odps sql 
--********************************************************************--
--创建时间:2023-12-26 16:51:43
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（二、历史12小时POS结账后未完成扣减告警）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_scm_monitor_pos_order_occupied_df PARTITION (ds = '${bizdate}',type = '2')
SELECT UUID() AS id
      ,st.store_name AS storename
      ,t1.dish_name AS dishname
      ,t1.dish_code AS dishcode
      ,MAX(tb.id) AS orderid
      ,a.table_bill_id AS billno
      ,a.cook_id AS unicode
      ,CASE 
          WHEN a.dish_type = '1' THEN '菜品'
          WHEN a.dish_type = '2' THEN '锅底'
          WHEN a.dish_type = '3' THEN '锅底底料'
          WHEN a.dish_type = '4' THEN '套餐'
          ELSE ''
       END AS billdishtype
      ,MAX(FROM_UNIXTIME(CAST(a.order_time/1000 AS BIGINT ))) AS ordertime
      ,GETDATE() AS createtime
      ,IF(tb.pay_status = '2','Y','N') AS bill_status
FROM alg_prd.src_pos_pro_dish_list_detail_di AS a  --菜品明细表
JOIN alg_prd.src_pos_pro_table_bill_di AS tb  --桌台账单表
       ON tb.id = a.table_bill_id
      AND tb.ds = '${bizdate}'
      AND tb.dr = 'N'
      AND tb.pay_status = '2' --已结账
LEFT JOIN cmdm.dim_pub_store_basic AS st
       ON a.shop_id = st.pos_store_id
      AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN (SELECT id AS dish_id
            ,shop_id
            ,dish_code
            ,dish_name
            ,relate_id
            ,dish_type_relate_id
        FROM(
                SELECT id
                    ,shop_id
                    ,dish_code
                    ,dish_name
                    ,relate_id
                    ,dish_type_relate_id
                        , ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) rn
                    FROM alg_prd.src_pcm_pro_dish_di
                    WHERE ds = '${bizdate}'
                    --AND     (shop_id IS NOT NULL OR LENGTH(TRIM(shop_id)) != 0)
        )T02
        WHERE rn = 1) t1
        ON a.dish_id = t1.dish_id
       AND a.shop_id = t1.shop_id
WHERE a.ds = '${bizdate}'
--  AND a.shop_id IN (
--'E66F7658D00000008A0000000014B00C',
--'415FB44D29FB00E5000163E06628F00A'
----select config_value from scm_cloud_config where  config_name = 'bomChannelWhiteList'
--)
  AND REPLACE(REPLACE(SUBSTR(FROM_UNIXTIME(CAST(tb.bill_time/1000 AS BIGINT )),1,13),' ',''),'-','') >= '${st_hh}'
  AND REPLACE(REPLACE(SUBSTR(FROM_UNIXTIME(CAST(tb.bill_time/1000 AS BIGINT )),1,13),' ',''),'-','') < '${end_hh}'
  AND a.dish_name NOT LIKE '%春风得意福气礼包%'
  AND a.dish_name NOT LIKE '%米菲联名穿戴式美甲%'
  AND a.dish_name NOT LIKE '%走马灯%'
  AND a.dish_name NOT LIKE '%马克杯%'
  AND a.dish_name NOT LIKE '%头饰组%'
  AND a.dish_name NOT LIKE '%自选%'
  AND a.dish_name NOT LIKE '%清水锅%'
  AND a.dish_name NOT LIKE '%未使用%'
  AND a.dish_name NOT LIKE '%看台%'
  AND t1.dish_code IS NOT NULL
  AND a.dish_type <> '4'
  AND NOT EXISTS(SELECT 1 
                   FROM alg_prd.src_jxc_scm_pos_order_consume_di AS b  --消耗库存MQ
                  WHERE b.ds = '${bizdate}'
                    AND a.cook_id = b.order_uni_code
                  )
  AND NOT EXISTS(SELECT 1 
                   FROM alg_prd.src_jxc_scm_pos_order_release_di AS b  --释放库存MQ
                  WHERE b.ds = '${bizdate}'
                    AND a.cook_id = b.order_uni_code
                  )
  AND EXISTS(SELECT 1 
                   FROM alg_prd.src_jxc_scm_pos_order_occupied_di AS b
                  WHERE b.ds = '${bizdate}'
                    AND a.cook_id = b.order_uni_code
                  )
GROUP BY st.store_name
        ,t1.dish_name
        ,t1.dish_code
        ,a.dish_type
        ,a.cook_id
        ,a.table_bill_id
      ,IF(tb.pay_status = '2','Y','N')
;