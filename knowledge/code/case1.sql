select *
from argo_2.dwd_chain_scm_material_calc_df
where ds = '20260506'
and store_name='深圳五十七店' and material_code='3013404'

SELECT 
    shop_id,
    material_code,
    busi_date AS start_busi_date,
    change_time_old1 AS last_inv_time,
    new_amount AS start_amount
FROM argo_2.dwd_chain_scm_material_record_df
WHERE ds = '${bizdate}'
    AND change_time_old1 IS NOT NULL
    AND change_time = change_time_old1
and shop_id='457F6BF8C0A4A795000163E06011D03E' and material_code='3013404'


select *
from alg_prd.ads_small_scm_should_inventory_bi_di
where ds ='20260507'
and shop_id='457F6BF8C0A4A795000163E06011D03E' and material_code='3013404'


SELECT pos_store_id,material_code
        FROM argo_2.dwd_material_relate_priority_df_wastage
    WHERE ds = '20260507'
    AND rn = 1
    GROUP BY pos_store_id,material_code
    HAVING pos_store_id='457F6BF8C0A4A795000163E06011D03E' and material_code='3013404'

with start_stock AS (
    -- 1. 取每个门店、每个物料最后一次盘点记录
    -- change_time = change_time_old2 的记录，就是最后一次盘点
    -- 该记录的 new_amount 作为起始库存
    SELECT 
        shop_id,
        material_code,
        busi_date AS start_busi_date,
        change_time_old1 AS last_inv_time,
        new_amount AS start_amount
    FROM argo_2.dwd_chain_scm_material_record_df
    WHERE ds = '${bizdate}'
      AND change_time_old1 IS NOT NULL
      AND change_time = change_time_old1
)
SELECT  
        t.shop_id,
        t.material_code,
        t.busi_date,
        SUM(t.change_amount) AS in_qty
    FROM argo_2.dwd_chain_scm_material_record_df t
    LEFT JOIN start_stock s
      ON t.shop_id = s.shop_id
     AND t.material_code = s.material_code
    WHERE t.ds = '${bizdate}'
      --AND t.change_type = 'ADD_ORDER_GOODS'
      AND change_type IN (
            'RETURN_OCCUPIED','REDUCE_GOODS_REFUND','RETURN_RELEASE' --退货预占/开货退货出库/退货释放
           ,'REDUCE_ALLOCATE','REDUCE_ALLOCATE_CHARGE_AGAINST' --调拨出库/调拨出库冲销
           ,'SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_AGAINST_OUT' --调拨出库（蜀海百川） （调拨冲销出库（蜀海百川）
           ,'SCM_SHUHAI_TRANSFER_GOODS_OUT','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_OUT' --调货出库 （蜀海百川）（撤销调货出库（蜀海百川）
           ,'SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_08_CHARGE_AGAINST' --领用-奖励员工 （领用-奖励员工冲销）
           ,'SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_09_CHARGE_AGAINST' --领用-员工餐 （领用-员工餐冲销）
           ,'SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_12_CHARGE_AGAINST' --领用-其他 （领用-其他冲销）
           ,'SCM_COLLECT_TYPE_NEW_07','SCM_COLLECT_TYPE_14_CHARGE_AGAINST' --领用-物料消耗 （领用-物料消耗冲销）
           ,'REDUCE_SHOP_ABANDON_OUT','WRITE_OFF_ABANDONED' --门店上报废弃出库（废弃冲销 ）
           ,'ADD_ALLOCATE','ADD_ALLOCATE_CHARGE_AGAINST'  --调拨入库 （调拨入库冲销）
           ,'SCM_SHUHAI_TRANSFER_IN','SCM_SHUHAI_TRANSFER_AGAINST_IN'  --调拨入库（蜀海百川）（调拨冲销入库（蜀海百川））
           ,'SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN'  --调货入库（蜀海百川）（撤销调货入库（蜀海百川））
           ,'ADD_ORDER_GOODS','ADD_ORDER_GOODS_CHARGE_AGAINST'  --开货收货入库 （开货收货入库冲销）
           )
      AND t.busi_date <= '${bizdate}'
      AND (
            s.last_inv_time IS NULL
            OR t.change_time > s.last_inv_time
            --OR REPLACE(REPLACE(REPLACE(SUBSTR(t.change_time,1,16),'-',''),' ',''),':','') >= REPLACE(REPLACE(REPLACE(SUBSTR(s.last_inv_time,1,16),'-',''),' ',''),':','')
          )
    GROUP BY
        t.shop_id,
        t.material_code,
        t.busi_date
    HAVING t.shop_id='457F6BF8C0A4A795000163E06011D03E' and t.material_code='3013404'



with pd_new AS ( --获取物料每日的最后一次盘点时间
    SELECT a.shop_id, --盘点
         a.material_code,
         MAX(a.change_time) AS change_time, --最后变更时间
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date
    FROM udi.ods_chain_scm_material_change_record_df a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
        AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT pos_store_id, material_code, 'X' AS flag
                FROM argo_2.dwd_dish_status_df
               WHERE ds = MAX_PT("argo_2.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY pos_store_id, material_code) c
    ON a.shop_id = c.pos_store_id
        AND c.material_code = a.material_code
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= TO_DATE('${bizdate_30}', 'yyyymmdd')
        AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd')
        AND change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
        AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    GROUP BY a.shop_id, --盘点
         a.material_code,
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd'))
)
,material_change_base AS ( --这里要拆分 把盘点 和 开货分开，原因是 盘点只取每天最后一次的结果
    SELECT a.shop_id, --盘点
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         a.change_type,
         a.change_time, --变更时间
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(NVL(old_amount, 0), 2) AS old_amount,
         ROUND(NVL(change_amount, 0), 2) AS change_amount,
         ROUND(NVL(new_amount, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
        AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT pos_store_id, material_code, 'X' AS flag
                FROM argo_2.dwd_dish_status_df
               WHERE ds = MAX_PT("argo_2.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY pos_store_id, material_code) c
    ON a.shop_id = c.pos_store_id
        AND c.material_code = a.material_code
    JOIN pd_new --限制为每日最后一次盘点
      ON a.shop_id = pd_new.shop_id
     AND a.material_code = pd_new.material_code
     AND a.change_time = pd_new.change_time
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= TO_DATE('${bizdate_30}', 'yyyymmdd')
        AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd')
        AND change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
        AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    UNION    --开货
    SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         a.change_type,
         a.change_time, --变更时间
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(NVL(old_amount, 0), 2) AS old_amount,
         ROUND(NVL(change_amount, 0), 2) AS change_amount,
         ROUND(NVL(new_amount, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
        AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT pos_store_id, material_code, 'X' AS flag
                FROM argo_2.dwd_dish_status_df
               WHERE ds = MAX_PT("argo_2.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY pos_store_id, material_code) c
    ON a.shop_id = c.pos_store_id
        AND c.material_code = a.material_code
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= TO_DATE('${bizdate_30}', 'yyyymmdd')
        AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd')
        AND change_type IN (
            'RETURN_OCCUPIED','REDUCE_GOODS_REFUND','RETURN_RELEASE' --退货预占/开货退货出库/退货释放
           ,'REDUCE_ALLOCATE','REDUCE_ALLOCATE_CHARGE_AGAINST' --调拨出库/调拨出库冲销
           ,'SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_AGAINST_OUT' --调拨出库（蜀海百川） （调拨冲销出库（蜀海百川）
           ,'SCM_SHUHAI_TRANSFER_GOODS_OUT','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_OUT' --调货出库 （蜀海百川）（撤销调货出库（蜀海百川）
           ,'SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_08_CHARGE_AGAINST' --领用-奖励员工 （领用-奖励员工冲销）
           ,'SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_09_CHARGE_AGAINST' --领用-员工餐 （领用-员工餐冲销）
           ,'SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_12_CHARGE_AGAINST' --领用-其他 （领用-其他冲销）
           ,'SCM_COLLECT_TYPE_NEW_07','SCM_COLLECT_TYPE_14_CHARGE_AGAINST' --领用-物料消耗 （领用-物料消耗冲销）
           ,'REDUCE_SHOP_ABANDON_OUT','WRITE_OFF_ABANDONED' --门店上报废弃出库（废弃冲销 ）
           ,'ADD_ALLOCATE','ADD_ALLOCATE_CHARGE_AGAINST'  --调拨入库 （调拨入库冲销）
           ,'SCM_SHUHAI_TRANSFER_IN','SCM_SHUHAI_TRANSFER_AGAINST_IN'  --调拨入库（蜀海百川）（调拨冲销入库（蜀海百川））
           ,'SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN'  --调货入库（蜀海百川）（撤销调货入库（蜀海百川））
           ,'ADD_ORDER_GOODS','ADD_ORDER_GOODS_CHARGE_AGAINST'  --开货收货入库 （开货收货入库冲销）
           )
        AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    UNION    
    --为应对盘差为0
    SELECT a.shop_id      --门店id
        ,a.material_code
        ,material_unit
        ,material_unit_code
        ,'REDUCE_INVENTORY_LOSS' AS change_type
        ,CAST(a.inventory_date AS datetime) AS change_time 
        ,IF(CAST(SUBSTR(a.inventory_date, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(CAST(a.inventory_date AS datetime), 'yyyymmdd'),
            TO_CHAR(DATEADD(CAST(a.inventory_date AS datetime), -1, 'dd'), 'yyyymmdd')) AS busi_date
        ,ROUND(NVL(available_stock, 0), 2) AS old_amount
        ,ROUND(NVL(change_amount, 0), 2) AS change_amount
        ,ROUND(NVL(surplus_available_stock, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_inventory_count_details_df AS a
    WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') >= '${bizdate_30}'
        AND change_amount = 0
        AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
)

select *
from material_change_base
where shop_id='457F6BF8C0A4A795000163E06011D03E' and material_code='3013404'


select *
from udi.ods_chain_scm_material_change_record_df
where ds=max_pt('udi.ods_chain_scm_material_change_record_df')
and shop_id='457F6BF8C0A4A795000163E06011D03E' and material_code='3013404'

select *
from udi.src_chain_scm_material_change_record_hi
where ds >= '20260501'
and shop_id='457F6BF8C0A4A795000163E06011D03E' and material_code='3013404' and id = '29848018968'

select *
from udi.src_chain_scm_material_change_record_hi_front
where hs > '2026050100'
and shop_id='457F6BF8C0A4A795000163E06011D03E' and material_code='3013404' and id = '29848018968'

select *
from scm_material_change_record
where id = '29848018968'