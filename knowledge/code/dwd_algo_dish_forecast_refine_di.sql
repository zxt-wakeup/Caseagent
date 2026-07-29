--odps sql 
--********************************************************************--
--创建时间:2025-12-10 17:59:51
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--营销品  
WITH tb AS (
    SELECT GET_JSON_OBJECT(config_values_json,'$.configName') AS config --策略名称
        ,GET_JSON_OBJECT(config_values_json,'$.takeEffectBeginTime') AS begintime  --开始时间
        ,GET_JSON_OBJECT(config_values_json,'$.takeEffectEndTime') AS endtime  --结束时间
        ,GET_JSON_OBJECT(config_values_json,'$.typeOne') AS typeone  --类型
        ,GET_JSON_OBJECT(config_values_json,'$.timesNumber') AS timesnumber --倍数
        ,dish_id AS dish_unicode
        ,row_number() OVER (PARTITION BY dish_id,GET_JSON_OBJECT(config_values_json,'$.typeOne') ORDER BY GET_JSON_OBJECT(config_values_json,'$.takeEffectEndTime') DESC) AS rn
    FROM argo_2.src_scm_config_field_value_group_hf
    LATERAL VIEW EXPLODE(
        SPLIT(
            REGEXP_REPLACE(
                REGEXP_REPLACE(
                    GET_JSON_OBJECT(config_values_json, '$.dishShortDto'),
                    '^\\[|\\]$', 
                    ''
                ), 
                '\"',
                ''
            ),
            ','
        )
    ) exploded_table AS dish_id
    WHERE 
        ds = MAX_PT('argo_2.src_scm_config_field_value_group_hf')
        AND config_values_json LIKE '%yxppzcs%'
        AND GET_JSON_OBJECT(config_values_json,'$.typeOne') IS NOT NULL
)
SELECT config --策略名称
        ,begintime  --开始时间
        ,endtime  --结束时间
        ,typeone  --类型
        ,timesnumber --倍数
        ,dish_unicode
FROM tb
WHERE rn = 1

;

--新品
SELECT pos_store_id
      ,store_code
      ,dish_unicode
      ,'1' AS lg
FROM argo_2.dwd_dish_new_final_df
WHERE ds = MAX_PT('argo_2.dwd_dish_new_final_df')
  AND dish_unicode IS NOT NULL
GROUP BY pos_store_id
      ,store_code
      ,dish_unicode
;