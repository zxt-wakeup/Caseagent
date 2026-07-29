--odps sql 
--********************************************************************--
--创建时间:2023-12-08 10:58:29
--创建者:孙文润 
--所属主题：(套餐预测)
--功能说明：（套餐券适用时间范围）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS (
            SELECT shop_id AS store_no
                  ,get_json_object(items, '$[0].item_code') as dish_code
                  ,MAX(name) as dish_name
                  ,IF(front_name LIKE '%周末%','all','12345') AS if_type
                FROM udi.ods_marketing_coupon_template_df
                LATERAL VIEW explode(split(regexp_replace(shop_ids, '["\\[\\]]', ''), ',')) t as shop_id
                WHERE ds = '${bizdate}'
                  AND REPLACE(SUBSTR(effective_end_time,1,10),'-','') > '${bizdate}'
                  AND get_json_object(items, '$[0].item_code') IN ('1000000352','1000000353')
            GROUP BY shop_id
                    ,get_json_object(items, '$[0].item_code')
                    ,IF(front_name LIKE '%周末%','all','12345')
)
INSERT OVERWRITE TABLE alg_prd.dwd_pg_range_di PARTITION (ds='${bizdate}')
SELECT st.store_code
      ,st.store_name
      ,tb.dish_code
      ,tb.dish_name
      ,tb.if_type
FROM tb 
LEFT JOIN cmdm.dim_pub_store_basic AS st
       ON tb.store_no = st.store_no
      AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
;
