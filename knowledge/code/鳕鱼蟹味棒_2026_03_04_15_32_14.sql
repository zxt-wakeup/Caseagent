--odps sql 
--********************************************************************--
--创建时间:2026-03-04 15:32:21
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT sell_num_hight,strategy_his_sales
FROM argo_2.ads_algo_material_recommend_check_df
where ds = 2026030411
    AND store_name='深圳六十二店' and material_code=4032562 ;

SELECT *
FROM argo_2.dwd_jxc_store_material_strategy_his_sales_df
where ds = 20260305 and store_name='深圳六十二店' and material_code=4032562 ;

SELECT *
FROM argo_2.src_ieos_marketing_calendar_df
WHERE ds = MAX_PT('argo_2.src_ieos_marketing_calendar_df')


SELECT
    shop_id,
    material_code,
    ROUND(ABS(NVL(change_amount, 0)), 2) AS change_amount,
    busi_date
FROM argo_2.dws_chain_scm_material_change_record_df a
WHERE
    ds = MAX_PT('argo_2.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    and busi_date < '${today}'
    AND busi_date >= '${today_30}' and shop_name='深圳六十二店' and material_code=4032562 ;

SELECT
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') AS use_date,
        date_attribute,festival_holiday
    FROM argo_2.ads_alg_ieos_marketing_calendar_df
    WHERE ds = '${today}'
        --and festival_holiday is null