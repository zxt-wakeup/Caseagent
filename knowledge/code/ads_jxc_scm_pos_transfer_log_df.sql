--odps sql 
--********************************************************************--
--创建时间:2023-12-15 16:52:57
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（库存释放或扣减未预占）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_scm_monitor_pos_order_occupied_df PARTITION (ds=${bizdate},type = '2')
SELECT id
      ,b.store_name  AS storename
      ,dish_name  AS dishname
      ,dish_code  AS dishcode
      ,order_id  AS orderid
      ,bill_no  AS billno
      ,order_uni_code  AS unicode
      ,CASE 
        WHEN bill_dish_type = '1' THEN '菜品'
        WHEN bill_dish_type = '2' THEN '锅底'
        WHEN bill_dish_type = '3' THEN '锅底底料（规格）'
        WHEN bill_dish_type = '4' THEN '套餐'
        ELSE NULL 
       END AS billdishtype
      ,create_time AS ordertime
      ,create_time AS createtime
      ,'Y'  AS bill_status
FROM alg_prd.src_jxc_scm_pos_transfer_log_df AS a
LEFT JOIN cmdm.dim_pub_store_basic AS b
       ON a.shop_id = b.pos_store_id
      AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
WHERE a.ds = '${bizdate}'
  AND a.deal_type IN ('2','3')
  AND NOT EXISTS(SELECT 1 
                   FROM alg_prd.src_jxc_scm_pos_transfer_log_df AS c
                  WHERE c.ds = '${bizdate}'
                    AND a.shop_id = c.shop_id
                    AND a.order_uni_code = c.order_uni_code
                    AND c.deal_type = '1'
                )
  AND replace(replace(SUBSTR(a.create_time,1,13),'-',''),' ','') > '${yesths}'
  AND replace(replace(SUBSTR(a.create_time,1,13),'-',''),' ','') <= '${tohs}'
  AND a.dish_name not like '%自选%' 
  AND a.dish_name not like '%看台%' 
  AND a.dish_name not like '%未使用%'
;
