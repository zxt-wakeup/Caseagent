--odps sql 
--********************************************************************--
--创建时间:2026-01-30 21:18:29
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM 
argo_2.dim_jxc_store_material_base_df
WHERE ds='20260128' 
and pos_store_id='653384A55A56C6E8000163E32A492037' AND material_code='3005204'

SELECT 
    a.order_code,pos_store_id,b.sap_product_code as material_code
    ,real_ship_num* unit_molecule/unit_denominator AS real_ship_num_base --,final_date
FROM 
    (SELECT  
        order_code,customer_code,receiver_time,product_num,create_time,TO_CHAR(create_time,'yyyymmdd') AS create_day
    FROM udi.ods_supc_gyl_t_hi_order_hh_df 
    WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        and TO_CHAR(receiver_time,'yyyymmdd')='${today}'
    and order_status <> 'cancel' and order_code='D260128033892'
    GROUP BY order_code,customer_code,create_time,receiver_time,product_num
    ) a 
INNER JOIN 
    (SELECT  
        order_code,sap_product_code,cast(real_ship_num as DOUBLE) real_ship_num,unit_no
    FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
    WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
    and item_status <> 'cancel' and real_ship_num>0
    and TO_CHAR(last_modifier_time,'yyyymmdd')='${today}'
    GROUP BY order_code,sap_product_code,real_ship_num,unit_no
    ) b 
ON a.order_code = b.order_code
LEFT JOIN (
    SELECT 
        material_unit_code,material_unit_name,material_code,unit_denominator,unit_molecule
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = '${bizdate}'
) c on b.unit_no = c.material_unit_code and b.sap_product_code=c.material_code
LEFT JOIN (
        SELECT  pos_store_id,customer_code
        FROM    argo_2.ads_algo_gyl_base_organization_day_df
        WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    )d ON a.customer_code=d.customer_code
-- LEFT JOIN (
--      SELECT 
--         a.shop_id,a.material_code,final_date, SUBSTR(ds,1,8) check_day
--     FROM 
--         argo_2.ads_algo_material_recommend_check_df a
--     WHERE ds >= concat('20260101','11')
-- )e ON d.pos_store_id=e.shop_id and b.sap_product_code=e.material_code 
--     and e.check_day=a.create_day
where b.sap_product_code=4001249 AND d.pos_store_id='EF34CB0078000000C00000000014B022'

SELECT material_code,final_date
FROM argo_2.ads_algo_material_recommend_check_df 
where ds=2026012811 and shop_id='EF34CB0078000000C00000000014B022' and material_code='4001249'



SELECT 
            pos_store_id,b.sap_product_code as material_code
            ,sum(real_ship_num* unit_molecule/unit_denominator) AS real_ship_num_base
        FROM 
            (SELECT  
                order_code,customer_code,create_time,receiver_time,product_num
            FROM udi.ods_supc_gyl_t_hi_order_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
                and TO_CHAR(receiver_time,'yyyymmdd')='${today}'
            and order_status <> 'cancel'
            ) a 
        INNER JOIN 
            (SELECT  
                order_code,sap_product_code,cast(real_ship_num as DOUBLE),unit_no
            FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
            and item_status <> 'cancel' and real_ship_num>0
            and TO_CHAR(last_modifier_time,'yyyymmdd')='${today}'
            ) b 
        ON a.order_code = b.order_code
        LEFT JOIN (
            SELECT 
                material_unit_code,material_unit_name,material_code,unit_denominator,unit_molecule
            FROM argo_2.dwd_jxc_scm_material_unit_base_df
            WHERE ds = '${bizdate}'
        ) c on b.unit_no = c.material_unit_code and b.sap_product_code=c.material_code
        LEFT JOIN (
                SELECT  pos_store_id,customer_code
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            )d ON a.customer_code=d.customer_code
            where material_code=4001249 AND pos_store_id='EF34CB0078000000C00000000014B022'
        GROUP BY 
            pos_store_id,b.sap_product_code


SELECT *
FROM 
argo_2.ads_algo_strategy_final_date_df
WHERE ds=2026013010 and material_code=4001249 AND pos_store_id='EF34CB0078000000C00000000014B022'

SELECT
        shop_id,
        store_code,
        material_code,
        stock_day,
        ds,             --订货日期
        recommendnum,
        sell_num_avg_begin_inventory,
        final_date,
        is_order_day,
        sumsale,
        rn,
        real_order,
        order_type,
        ratio1,
        ratio2,
        hecha_group,
        develiver_date --到货日期
    FROM
        argo_2.ads_frozen_open_daystock_df
    WHERE
        hs = '${todayhh}' and  material_code=4001249 AND shop_id='EF34CB0078000000C00000000014B022'

SELECT 
    shop_id,shop_name,material_code,material_name,change_amount,change_type,change_type_name
    ,change_time,TO_CHAR(create_time,'yyyymmdd') AS change_date
    ,surplus_available_stock
FROM 
    udi.src_chain_scm_material_change_record_hi
WHERE change_type <> 'REDUCE_SALE'
    AND ds IN (20260130,20260129,20260128)
    AND TO_CHAR(change_time,'yyyymmdd') IN (20260130,20260129)
    AND material_code=4001249 AND shop_id='EF34CB0078000000C00000000014B022'


SELECT 
    store_code
    ,pos_store_id 
    ,material_code,surplus_available_stock,ds,material_unit_code
FROM 
    argo_2.dwd_stock_goods_inventory_snapshot_di
WHERE 
    ds = concat('${today}','00') and pos_store_id is not NULL
    and material_code=4001249 AND pos_store_id='EF34CB0078000000C00000000014B022'



select
    id,shop_id,order_id
    ,TO_CHAR(from_unixtime(CAST(bill_time / 1000 AS BIGINT)), 'yyyymmdd') order_ds
    ,HOUR(from_unixtime(CAST(bill_time / 1000 AS BIGINT))) order_hour
    ,bill_time,busi_table_num,min(hs) as hs
from udi.src_jxc_pos_pro_table_bill_hi a 
WHERE hs>=concat(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd'),'00') AND schedule_name is not null
and shop_id='683D24F9C82DB5DB000163E32A492010'
GROUP BY id,shop_id,bill_time,busi_table_num,order_id

SELECT
  version AS `数据版本日期`,
  pos_store_id AS `门店ID`,
  store_name AS `门店名称`,
  today_table_qty AS `当日桌数`,
  forecast_today_table_qty AS `当日预测桌数`,
  today_sales_deviation_rate AS `销售偏差率（今日/历史平均）`,
  history_table_analysis_data AS `历史桌台分析数据`,
  ds AS `业务日期分区`
FROM argo_2.ads_jxc_table_sales_analysis_df
WHERE ds = '2026013019'
and store_name in (
    '北京新四十三店',
    '北京六十一店',
    '杭州二十七店',
    '深圳五店',
    '深圳三十六店',
    '深圳十九店',
    '深圳三十店',
    '深圳十五店',
    '深圳三十八店',
    '深圳六十二店',
    '深圳二十六店'
 )


SELECT
  version AS `版本号`,
  pos_store_id AS `门店ID`,
  store_name AS `门店名称`,
  material_code AS `物料编码`,
  material_name AS `物料名称`,
  dish_code AS `菜品编码`,
  dish_name AS `菜品名称`,
  main_dish_flag AS `主菜标识`,
  abnormal_flag AS `异常标识`,
  abnormal_reason AS `异常原因`,
  today_sales_deviation_rate AS `销售偏差率`,
  today_sales_quantity AS `今日实时销量`,
  forecast_today_sales_quantity AS `今日预测销量`,
  today_avg_table_sales AS `今日桌均销量`,
  history_avg_table_sales AS `历史桌均销量`,
  history_dish_sales_analysis_data AS `销量分析数据`,
  ds AS `日期分区`
FROM argo_2.ads_jxc_dish_sales_analysis_df
WHERE ds = '2026013019'
and store_name in (
    '北京新四十三店',
    '北京六十一店',
    '杭州二十七店',
    '深圳五店',
    '深圳三十六店',
    '深圳十九店',
    '深圳三十店',
    '深圳十五店',
    '深圳三十八店',
    '深圳六十二店',
    '深圳二十六店'
 )



SELECT
  version AS 版本,
  shop_id AS 门店ID,
  store_name AS 门店名称,
  material_code AS 物料编码,
  material_name AS 物料名称,
  parent_category_name AS 父级品类名称,
  parent_category_id AS 父级品类ID,
  category_name AS 品类名称,
  category_id AS 品类ID,
  today_sales_quantity AS 今日实时销量,
  today_available_stock AS 今日实际库存,
  today_sales_ratio AS 今日销量偏差率,
  today_sales_growth_rate AS 今日销量增长率,
  today_sales_change AS 今日销量涨跌,
  forecast_today_sales_quantity AS 今日预测销量,
  today_gap AS 今日缺口,
  tomorrow_gap AS 明日缺口,
  forecast_tomorrow_sales_quantity AS 明日销量预测,
  today_trans_inventory AS 今日在途库存,
  sellday_gap AS 销售日缺口,
  sellday_forecast_qty AS 销售日预测,
  today_recommend AS 推荐量,
  total_abnormal_gap AS 异常情况产生量,
  total_abnormal_gap_detail_json AS 异常情况分布,
  total_gap AS 总缺口量,
  need_replenish_quantity AS 需补货量,
  material_base_unit_code AS 物料基本单位编码,
  recommendunit AS 开货单位,
  abnormal_type AS 异常类型,
  abnormal_detail AS 异常详情,
  material_off_data AS 物料下架,
  business_type AS 是否直送,
  sell_num_avg_today AS 参考销量,
  t_one_refer_order AS 单物料参考订货,
  t_set_refer_order AS 物料集参考订货,
  recent_order_quantity AS 最近订货量,
  ds AS 分区日期
FROM argo_2.ads_jxc_secondary_replenishment_df
WHERE ds = '2026013020'
 and store_name in (
    '北京新四十三店',
    '北京六十一店',
    '杭州二十七店',
    '深圳五店',
    '深圳三十六店',
    '深圳十九店',
    '深圳三十店',
    '深圳十五店',
    '深圳三十八店',
    '深圳六十二店',
    '深圳二十六店'
 )