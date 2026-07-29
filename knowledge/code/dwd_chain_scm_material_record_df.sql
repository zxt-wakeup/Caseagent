--@exclude_input=udi.ods_chain_scm_inventory_count_details_df
--@exclude_input=argo_2.dwd_dish_status_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=argo_2.dwd_consume_material_change_df
--@exclude_input=edw_prd.dwd_trd_pos_bill_di
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=argo_2.dwd_jxc_consumables_strategy_deal_df
--@exclude_input=argo_2.dwd_mid_jxc_consumables_strategy_deal_df
--@exclude_input=argo_2.dwd_stock_goods_ontheway_snapshot_hf
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=argo_2.ads_trd_krywm_store_bill_details_df
--@exclude_input=argo_2.ads_algo_strategy_final_date_df

--odps sql 
--********************************************************************--
--创建时间:2025-11-17 11:36:32
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-----小料台
WITH replace_material AS (
    SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df AS a
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
    AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    AND dr = 'N'
    )
,loss AS (SELECT material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY material_code
)
,pd_new AS ( --获取物料每日的最后一次盘点时间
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
,material_change AS (
    SELECT 
        a.shop_id,d.store_name AS shop_name
        ,a.material_code
        ,a.material_unit AS material_unit
        ,a.material_unit_code
        ,a.change_type
        ,c.material_replace_code
        ,a.change_time
        ,a.busi_date
        ,a.old_amount AS old_amount
        ,a.change_amount AS change_amount
        ,a.new_amount AS new_amount
        ,c.conversion_scale
        --,t.t2
    FROM material_change_base a 
    -- LEFT JOIN loss
    -- ON a.material_code = loss.material_code
    LEFT JOIN replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM argo_2.ads_algo_gyl_base_organization_day_df 
        WHERE ds = MAX_PT ('argo_2.ads_algo_gyl_base_organization_day_df')) d 
    ON a.shop_id = d.pos_store_id
    --LEFT JOIN argo_2.dwd_consume_material_change_df AS t
    --  ON t.ds = MAX_PT('argo_2.dwd_consume_material_change_df')
    -- AND t.shop_id = a.shop_id
    -- AND a.material_code = t.material_code
    --WHERE (a.change_type NOT IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')  --非盘点
    --  OR (a.change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT') AND REPLACE(REPLACE(REPLACE(SUBSTR(a.change_time,1,16),'-',''),' ',''),':','') <= REPLACE(REPLACE(REPLACE(SUBSTR(NVL(t.t2,'2100-01-01 00:00:00'),1,16),'-',''),' ',''),':','') ) --盘点小于等于最近有效盘点
    --)
)

,jh_old_l_st AS (
    SELECT shop_id,shop_name,material_code,material_unit
        ,material_unit_code,material_replace_code
        ,change_time
        ,busi_date,change_type,change_amount
        ,old_amount
        ,new_amount
    FROM (
        SELECT 
        shop_id,shop_name,material_code,material_unit
        ,material_unit_code,material_replace_code
        ,change_time
        ,busi_date,change_type,change_amount
        ,old_amount
        ,new_amount
        ,row_number() OVER (PARTITION BY shop_id,material_code,busi_date,change_type ORDER BY change_time DESC) AS rn
    FROM material_change
    WHERE NVL(material_replace_code,'X') = 'X'
    )
    WHERE rn = 1
    UNION ALL 
    -- 替换物料集物料
    SELECT 
        a.shop_id,a.shop_name,b.material_code
        ,MAX(b.sap_unit_name) AS material_base_unit_name
        ,MAX(b.sap_unit_code) AS material_base_unit_code
        ,a.material_replace_code
        ,MAX(a.change_time) AS change_time
        ,a.busi_date
        ,MAX(a.change_type) AS change_type
        ,ROUND(SUM(a.change_amount / b.conversion_scale),2) AS change_amount
        ,ROUND(SUM(a.old_amount / b.conversion_scale),2) AS old_amount
        ,ROUND(SUM(a.new_amount / b.conversion_scale),2) AS new_amount
    FROM 
        (SELECT 
            a.shop_id,a.shop_name,a.material_replace_code
            ,a.change_time
            ,a.busi_date,a.change_type
            ,NVL(a.change_amount*a.conversion_scale,0) AS change_amount
            ,NVL(a.old_amount*a.conversion_scale,0) AS old_amount
            ,NVL(a.new_amount*a.conversion_scale,0) AS new_amount       
        FROM 
            material_change a 
        WHERE NVL(a.material_replace_code,'X') <> 'X'
        ) a 
    LEFT JOIN 
        replace_material b  
    ON  a.material_replace_code = b.material_replace_code
    -- LEFT JOIN loss
    -- ON b.material_code = loss.material_code
    GROUP BY a.shop_id,a.shop_name,b.material_code
        ,a.material_replace_code
        ,REPLACE(REPLACE(REPLACE(a.change_time,'-',''),' ',''),':','')
        ,a.busi_date
)
,jh_old_l AS (
    SELECT a.shop_id
        ,MAX(a.shop_name) AS shop_name
        ,a.material_code
        ,MAX(material_unit) AS material_unit
        ,MAX(material_unit_code) AS material_unit_code
        ,MAX(material_replace_code) AS material_replace_code
        ,MAX(change_time) AS change_time
        ,busi_date
        ,IF(SUM(change_amount) > 0,'ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS') AS change_type
        ,SUM(change_amount) AS change_amount
        ,SUM(old_amount) AS old_amount
        ,SUM(new_amount) AS new_amount
    FROM jh_old_l_st AS a
    --LEFT JOIN argo_2.dwd_consume_material_change_df AS t
    --  ON t.ds = MAX_PT('argo_2.dwd_consume_material_change_df')
    -- AND t.shop_id = a.shop_id
    -- AND a.material_code = t.material_code
    WHERE a.change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS') --盘点重新计算
    --AND shop_name = '深圳三十八店'
    --AND material_code IN ('4063217','4050863')
    -- AND REPLACE(REPLACE(REPLACE(SUBSTR(a.change_time,1,16),'-',''),' ',''),':','') <= REPLACE(REPLACE(REPLACE(SUBSTR(NVL(t.t2,'2100-01-01 00:00:00'),1,16),'-',''),' ',''),':','')  --盘点小于等于最近有效盘点
    GROUP BY a.shop_id
        ,a.material_code
        ,a.busi_date
    UNION 
    SELECT shop_id
        ,shop_name
        ,material_code
        ,material_unit
        ,material_unit_code
        ,material_replace_code
        ,change_time
        ,busi_date
        , change_type
        ,change_amount
        ,old_amount
        ,new_amount
    FROM jh_old_l_st
    WHERE change_type IN (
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
    ) --开货重新计算
    --AND shop_name = '深圳三十八店'
    --AND material_code IN ('4063217','4050863')
) 
,yh_m AS (
    SELECT a.shop_id
      ,a.material_code
      ,MAX(change_time) AS change_time
      ,DATEADD(MAX(change_time), -3, 'dd') AS change_time_6
FROM jh_old_l AS a
   WHERE change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
    GROUP BY  a.shop_id
      ,a.material_code
)
,yh_p AS (
    SELECT a.shop_id,a.material_code,a.change_time,change_type
FROM jh_old_l AS a
JOIN yh_m
  ON a.shop_id = yh_m.shop_id
 AND a.material_code = yh_m.material_code
 AND a.change_time < yh_m.change_time
 AND a.change_time >= yh_m.change_time_6
   WHERE change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
)
,jh_old AS (
    SELECT *
    FROM jh_old_l
    WHERE not exists(
        SELECT 1
        FROM yh_p
        WHERE jh_old_l.shop_id = yh_p.shop_id
            AND jh_old_l.material_code = yh_p.material_code
            AND jh_old_l.change_time = yh_p.change_time
            AND jh_old_l.change_type = yh_p.change_type
    )
)
,qh AS (
    SELECT 
        shop_id
        ,material_code
        ,change_time
        ,change_type
        ,row_number() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
    FROM jh_old
    WHERE change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
)
insert overwrite table argo_2.dwd_chain_scm_material_record_df PARTITION (ds = '${bizdate}')
SELECT UUID() AS data_id
    ,a.shop_id,a.shop_name,a.material_code,a.material_unit
    ,a.material_unit_code,a.material_replace_code
    ,a.change_time
    ,a.busi_date,a.change_type,a.change_amount
    ,a.old_amount
    ,a.new_amount
    ,pd_1.change_time AS change_time_old1
    ,pd_2.change_time AS change_time_old2
FROM jh_old AS a
LEFT JOIN qh AS pd_2
ON a.shop_id = pd_2.shop_id
    AND a.material_code = pd_2.material_code
    AND pd_2.rn = 2
LEFT JOIN qh AS pd_1
    ON a.shop_id = pd_1.shop_id
    AND a.material_code = pd_1.material_code
    AND pd_1.rn = 1
;
 

-----小料台 无物料集
WITH replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df AS a
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
    --AND material_code IN ('4025784','4027111','4027632','4043190','4721036','4043185','4000961','4742652','4781259','4019382','4027973','4044768','4027110','4043189','4717520','4025788','4018041','3001574','4025363','4027108','4043188','4001146','4043184','4043185','4000961','4025102','4027113','4043192','4027109','4043186','4027109','4027114','4735345','4233057','4043185','4000961','4025103','4027112','4043191','4027114','4735345','4233057','4043185','4000961','4000760','1000041','1012842','4022016','4023243','4041119','4736884','4022792','4030817','4712702','3013387','3013388','3004564','3004565','4712702','4022792','4030817','4055178','4001054','4051572','4700316','1012842','4022016','4023243','4041119','4736884','1000041','4000760','4022792','4712702','4030817','1000041','4055178','4001054','4051572','4700316','1012842','4022016','4023243','4041119','4736884','4022762','4023226','4219888','4024412','1012842','4022016','4023243','4041119','4736884','1000041','4043185','4000961','4028174','4774996','4000112','4022984','4042621','4047299','4057052','4038813','4022980','4126894','4043183','4018717','4000402','3001219','1012842','4022016','4023243','4041119','4736884','4043185','4000961','4042389','4034752','4742652','4781259','4019382','4027973','4044768','4044081','4020063','4016740','4025221','4027406','4027605','3001326','4024248','4024248','4041120','4742652','4781259','4019382','4027973','4057386','4044768','4043185','4000961','1012842','4022016','4023243','4041119','4736884','4043183','4018717','4000402','3001219','4043185','4000961','1012842','4022016','4023243','4041119','4736884','4028174','4774996','4000112','4022984','4042621','4047299','4000760','1000041','1012842','4022016','4023243','4041119','4736884','4043185','4000961','4043185','4000961','1012842','4022016','4023243','4041119','4736884','4742652','4781259','4019382','4027973','4044768','4027109','4043186','4027109','4023987','4023988','4039747','4039748','4055462','3725561','4001851','1000235','4100380','4026691','4219022','4710995','4716478','3000049','4055462','3725561','4057052','4038813','4022980','4126894','4054048','4762219','1000070','4759726','4740656','4725151','4050904','4050359','4045568','4045097','4034023','4047424','4017452','1012520','1000041','4016936','4024167','4025783','4027691','4027692','4027693','4034005','4038665','4046388','4055577','4027110','4043189','4717520','4027109','4043186','4027109','4025784','4027111','4027632','4043190','4721036','4025788','4018041','3001574','4043185','4000961','4025363','4027108','4043188','4025103','4027112','4043191','4022792','4030817','4712702','4000760','1000041','4022792','4030817','4712702','1012842','4022016','4023243','4041119','4736884','4055178','4001054','4051572','4700316','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','4043183','4018717','4000402','3001219','1012842','4022016','4023243','4041119','4736884','4043185','4000961','4031654','4035612','4036109','4703068','4016947','4018398','4000981','4779311','4057052','4038813','4022980','4126894','4054048','4762219','1000070','4759726','4740656','4725151','4050904','4050359','4045568','4045097','4034023','4047424','4017452','1012520','3001510','3002535','3002650','3004633','3006585','4024415','4050319','4712690','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','4054710','3000664','4024399','4024848','4027027','4054599','3001553','4022256','4024417','4726425','4124395','4502679','4704509','4758716','4056600','1012546','4019448','4759910','4703440','4782488','4022443','4218860','4058662','4056733','4052631','4049849','4000687','4001818','4003284','4022162','4022429','4027928','4032861','4032862','4032863','4044763','4044764','4100328','4216360','4235844','4733427','4745306','4723819','1000166','4018740','4020886','4026389','4027712','4044537','4044823','4047259','4100387','4700031','4716039','4730901','4227704','4727409','4742911','4028174','4774996','4000112','4022984','4042621','4047299','4742652','4781259','4019382','4027973','4044768','4043185','4000961','1000041','4022792','4030817','4712702','4055526','4000815','4002787','4023228','4713533','4023326','1500188','4001536','4028174','4774996','4000112','4022984','4042621','4047299','4043185','4000961','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','4026931','4000687','4001818','4003284','4022162','4022429','4027928','4032861','4032862','4032863','4044763','4044764','4100328','4216360','4235844','4733427','4745306','4053496','4053151','4058360','1700076','1700017','4003720','4723819','1000166','4018740','4020886','4026389','4027712','4044537','4047259','4100387','4700031','4716039','4730901','4227704','4727409','4742911','1012577','4003720','4019137','4025592','4100339','4709683','4715363','1000228','4028174','4774996','4000112','4022984','4042621','4047299','4043185','4000961','4027109','4043186','4027109','4025788','4018041','3001574','4022792','4030817','4712702','4023326','1500188','4001536','4051509','4054633','4054634','4027109','4043186','4027109','4001146','4043184','4027109','4043186','4027109','4027114','4735345','4233057','4043185','4000961','4028174','4774996','4000112','4022984','4042621','4047299','4000760','1012842','4022016','4023243','4041119','4736884','4046900','4049095','4050427','4027109','4043186','4027109','4022470','4033928','4118991','1012842','4022016','4023243','4041119','4736884','4219888','4022762','4023226','4024412','4506754','4051509','4050918','4224216','4219888','4022762','4023226','4024412','1012842','4022016','4023243','4041119','4736884','1000041','4023266','4054710','3000664','4024399','4024848','4027027','4025788','4018041','3001574','1012842','4022016','4023243','4041119','4736884','4001202','4001193','4732608','4100714','4022470','4033928','4118991','4219888','4022762','4023226','4024412','1012842','4022016','4023243','4041119','4736884','1000041','4023266','4054710','3000664','4024399','4024848','4027027','4043185','4000961','4765072','4506754','4219888','4022762','4023226','4024412','4715982','4003281','4000391','4100349','4707536','4783148','4728153','4031580','4000334','4002403','4027758','4028084','4033982','4100373','4200180','4202086','4231841','4715595','4717925','4057052','4038813','4022980','4054048','4034023','4050359','4045568','4047424','4740656','4759726','4762219','1012520','1000070','4045097','4017452','4050904','4058570','3053808','4054651','1013442','4027334','4019676','4041758','4039867','4035669','4031957','4028114','4027993','4024263','4022267','1013097','4000828','3724359','4025814','3717929','4004666','3714856','1013117','4045708','4052988','4055826','4055779','4055457','4744142','4102648','4025075','4017185','4006307','4004799','4044706','4023959','3726583','4003019','4057984','4044886','1001267','4021632','4019468','4004764','4054710','3000664','4024399','4024848','4027027','4020129','4035556','4001865','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','3005204','3005359','4100339','4709683','4715363','1000228','4022443','4218860','4058662','4056733','4052631','4049849','4001851','1000235','4100380','4026691','4219022','4710995','4716478','3000049','4028174','4774996','4000112','4022984','4042621','4047299','4043185','4000961','4022792','4030817','4712702','4765072','1012842','4022016','4023243','4041119','4736884','1000251','1000041','4765072','4020129','4035556','4001865','4219888','4022762','4023226','4024412','4506754','4001202','4001193','4732608','4100714','4728153','1012842','4022016','4023243','4041119','4736884','4054710','3000664','4024399','4024848','4027027','4057052','4038813','4022980','4054048','4034023','4050359','4045568','4047424','4740656','4759726','4762219','1012520','1000070','4045097','4017452','4050904','4728153','4005002','4018139','4023935','4057052','4038813','4022980','4054048','4034023','4050359','4045568','4047424','4740656','4759726','4762219','1012520','1000070','4045097','4017452','4050904','4058570','3053808','4054651','1013442','4027334','4019676','4041758','4039867','4035669','4031957','4028114','4027993','4024263','4022267','1013097','4000828','3724359','4025814','3717929','4004666','3714856','1013117','4052893','1013209','1013418','4000999','4000656','4027809','4028636','4031516','4100317','4216794','4700148','4715360','3002236','3005204','3005359','4054710','3000664','4024399','4024848','4027027','4020129','4035556','4001865','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','3026746','4003864','4041343','4790677','4025103','4027112','4043191','4028174','4774996','4000112','4022984','4042621','4047299')
    AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    AND dr = 'N'
    )
,loss AS (SELECT material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY material_code
)
,material_change_base AS (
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
     AND change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT',     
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
),
material_change AS (
    SELECT 
        a.shop_id,d.store_name AS shop_name
        ,a.material_code
        ,a.material_unit AS material_unit
        ,a.material_unit_code
        ,a.change_type
        ,c.material_replace_code
        ,a.change_time
        ,a.busi_date
        ,a.old_amount AS old_amount
        ,a.change_amount AS change_amount
        ,a.new_amount AS new_amount
        ,c.conversion_scale
    FROM material_change_base a 
    -- LEFT JOIN loss
    -- ON a.material_code = loss.material_code
    LEFT JOIN replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM argo_2.ads_algo_gyl_base_organization_day_df 
        WHERE ds = MAX_PT ('argo_2.ads_algo_gyl_base_organization_day_df')) d 
    ON a.shop_id = d.pos_store_id
)
,jh_old_l AS (
    SELECT 
        shop_id,shop_name,material_code,material_unit
        ,material_unit_code,material_replace_code
        ,change_time
        ,busi_date,change_type,change_amount
        ,old_amount
        ,new_amount
    FROM material_change
)
,yh_m AS (
    SELECT a.shop_id
      ,a.material_code
      ,MAX(change_time) AS change_time
      ,DATEADD(MAX(change_time), -3, 'dd') AS change_time_6
    FROM jh_old_l AS a
    WHERE change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
    GROUP BY  a.shop_id
      ,a.material_code
)
,yh_p AS (
    SELECT a.shop_id,a.material_code,a.change_time,change_type
    FROM jh_old_l AS a
    JOIN yh_m
    ON a.shop_id = yh_m.shop_id
        AND a.material_code = yh_m.material_code
        AND a.change_time < yh_m.change_time
        AND a.change_time >= yh_m.change_time_6
    WHERE change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
)
,jh_old AS (
    SELECT *
    FROM jh_old_l
    WHERE not exists(
        SELECT 1
        FROM yh_p
        WHERE jh_old_l.shop_id = yh_p.shop_id
            AND jh_old_l.material_code = yh_p.material_code
            AND jh_old_l.change_time = yh_p.change_time
            AND jh_old_l.change_type = yh_p.change_type
    )
)
,qh AS (
    SELECT 
        shop_id
        ,material_code
        ,change_time
        ,change_type
        ,row_number() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
    FROM jh_old
    WHERE change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
)

INSERT OVERWRITE TABLE argo_2.dwd_chain_scm_material_record_one_df PARTITION (ds = '${bizdate}')
SELECT UUID() AS data_id
      ,a.shop_id,a.shop_name,a.material_code,a.material_unit
      ,a.material_unit_code,a.material_replace_code
      ,a.change_time
      ,a.busi_date,a.change_type,a.change_amount
      ,a.old_amount
      ,a.new_amount
      ,pd_1.change_time AS change_time_old1
      ,pd_2.change_time AS change_time_old2
FROM jh_old AS a
LEFT JOIN qh AS pd_2
ON a.shop_id = pd_2.shop_id
    AND a.material_code = pd_2.material_code
    AND pd_2.rn = 2
LEFT JOIN qh AS pd_1
ON a.shop_id = pd_1.shop_id
    AND a.material_code = pd_1.material_code
    AND pd_1.rn = 1

;

------------------无盘点 物料集
WITH tb AS (
    SELECT
        data_id,
        shop_id,
        shop_name,
        material_code,
        material_unit_name,
        material_unit_code,
        material_replace_code,
        change_time,
        busi_date,
        change_type,
        change_amount,
        old_amount,
        new_amount,
        change_time_old1,
        change_time_old2
    FROM argo_2.dwd_chain_scm_material_record_df
    WHERE ds = '${bizdate}'
      AND busi_date >= '${bizdate_30}'
)
,tb2 AS (
    SELECT
        data_id,
        shop_id,
        shop_name,
        material_code,
        material_unit_name,
        material_unit_code,
        material_replace_code,
        change_time,
        busi_date,
        change_type,
        change_amount,
        old_amount,
        new_amount,
        change_time_old1,
        change_time_old2
    FROM tb
    WHERE change_time_old1 = change_time
      AND change_amount = 0
)

INSERT OVERWRITE TABLE argo_2.dwd_chain_scm_material_record_not_inventory_df PARTITION (ds = '${bizdate}',type = 'all')
SELECT data_id,
    shop_id,
    shop_name,
    material_code,
    material_unit_name,
    material_unit_code,
    material_replace_code,
    change_time,
    busi_date,
    change_type,
    change_amount,
    old_amount,
    new_amount,
    change_time_old1,
    change_time_old2,
    '消耗品策略(无盘点记录)' AS lg
FROM tb AS a
WHERE NOT EXISTS( --找出无盘点的数据
        SELECT 1
        FROM tb AS b
        WHERE a.shop_id = b.shop_id
          AND a.material_code = b.material_code
          AND b.change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
)
UNION
SELECT data_id,
    shop_id,
    shop_name,
    material_code,
    material_unit_name,
    material_unit_code,
    material_replace_code,
    change_time,
    busi_date,
    change_type,
    change_amount,
    old_amount,
    new_amount,
    change_time_old1,
    change_time_old2,
    '消耗品策略(最近盘差为0)' AS lg
FROM tb AS a
WHERE EXISTS( --找出最近盘差为0的数据
        SELECT 1
        FROM tb2 AS b
        WHERE a.shop_id = b.shop_id
          AND a.material_code = b.material_code
)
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
;

------------------无盘点 单物料
WITH tb AS (
    SELECT
        data_id,
        shop_id,
        shop_name,
        material_code,
        material_unit_name,
        material_unit_code,
        material_replace_code,
        change_time,
        busi_date,
        change_type,
        change_amount,
        old_amount,
        new_amount,
        change_time_old1,
        change_time_old2
    FROM argo_2.dwd_chain_scm_material_record_one_df
    WHERE ds = '${bizdate}'
      AND busi_date >= '${bizdate_30}'
)
,tb2 AS (
    SELECT
        data_id,
        shop_id,
        shop_name,
        material_code,
        material_unit_name,
        material_unit_code,
        material_replace_code,
        change_time,
        busi_date,
        change_type,
        change_amount,
        old_amount,
        new_amount,
        change_time_old1,
        change_time_old2
    FROM tb
    WHERE change_time_old2 = change_time
      AND change_amount = 0
)

INSERT OVERWRITE TABLE argo_2.dwd_chain_scm_material_record_not_inventory_df PARTITION (ds = '${bizdate}',type = 'one')
SELECT data_id,
    shop_id,
    shop_name,
    material_code,
    material_unit_name,
    material_unit_code,
    material_replace_code,
    change_time,
    busi_date,
    change_type,
    change_amount,
    old_amount,
    new_amount,
    change_time_old1,
    change_time_old2,
    '消耗品策略(无盘点记录)' AS lg
FROM tb AS a
WHERE NOT EXISTS( --找出无盘点的数据
        SELECT 1
        FROM tb AS b
        WHERE a.shop_id = b.shop_id
          AND a.material_code = b.material_code
          AND b.change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
)
UNION
SELECT data_id,
    shop_id,
    shop_name,
    material_code,
    material_unit_name,
    material_unit_code,
    material_replace_code,
    change_time,
    busi_date,
    change_type,
    change_amount,
    old_amount,
    new_amount,
    change_time_old1,
    change_time_old2,
    '消耗品策略(最近盘差为0)' AS lg
FROM tb AS a
WHERE EXISTS( --找出最近盘差为0的数据
        SELECT 1
        FROM tb2 AS b
        WHERE a.shop_id = b.shop_id
          AND a.material_code = b.material_code
)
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
;



---获取最近盘点库存 + 期间
WITH table_mx AS (  --桌数明细
     SELECT 
        COALESCE(b.store_code,b1.store_code) as store_code
        ,COALESCE(b.pos_store_id,b1.pos_store_id) as pos_store_id
        ,a.busi_date
        ,a.time_region
        ,a.open_time
        ,NVL(busi_table_cou,0) AS qty
        ,a.ds
    FROM edw_prd.dwd_trd_pos_bill_di AS a
    left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b
      ON a.store_code = b.store_code
     AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    left join argo_2.ads_algo_gyl_base_organization_day_df b1
    on a.store_code = b1.store_old_code
    and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')  
    WHERE a.ds>='${bizdate_30}'
    AND a.ds<='${bizdate}'
    and pay_status=2
    AND busi_table_cou > 0
)
,wm_mx AS (
    SELECT 
        COALESCE(b.store_code,b1.store_code) as store_code
        ,COALESCE(b.pos_store_id,b1.pos_store_id) as pos_store_id
        ,data_time as busi_date
        ,busi_type --业务类型
        ,a.create_time
        ,IF(a.busi_type = '下饭菜',a.income_tax/1000,0) AS income_tax_xfc
        ,IF(a.busi_type = '大火锅',a.income_tax/1000,0) AS income_tax_dhg
        ,IF(a.busi_type = '拌饭',a.income_tax/1000,0) AS income_tax_bf
        ,a.ds
    FROM argo_2.ads_trd_krywm_store_bill_details_df AS a
    left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b
      ON a.store_code = b.store_code
     AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    left join argo_2.ads_algo_gyl_base_organization_day_df b1
    on a.store_code = b1.store_old_code
    and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')  
    WHERE a.ds>='${bizdate_30}'
    AND a.ds<='${bizdate}'
      AND a.income_tax > 0
)
,tb_wm_old_l AS (
SELECT a.pos_store_id AS shop_id,a.ds
    ,a.open_time AS create_time
    ,a.qty
    ,0 AS income_tax_xfc --下饭菜
    ,0 AS income_tax_dhg --大火锅
    ,0 AS income_tax_bf  --拌饭
    ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END AS date_attribute
FROM argo_2.ads_alg_ieos_marketing_calendar_df AS c
LEFT JOIN table_mx AS a --桌数
ON REPLACE(SUBSTR(use_date,1,10),'-','') = a.ds
  AND c.ds = '${bizdate}'
UNION 
SELECT dt_q_new.pos_store_id AS shop_id
    ,dt_q_new.ds
    ,CAST(dt_q_new.create_time AS DATETIME) AS create_time
    ,0 AS qty
    ,dt_q_new.income_tax_xfc --下饭菜
    ,dt_q_new.income_tax_dhg --大火锅
    ,dt_q_new.income_tax_bf  --拌饭
    ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END AS date_attribute
FROM argo_2.ads_alg_ieos_marketing_calendar_df AS c
LEFT JOIN wm_mx AS dt_q_new --外卖营业额
  ON REPLACE(SUBSTR(use_date,1,10),'-','') = dt_q_new.ds
  AND c.ds = '${bizdate}'
        )
,tb_wm_old AS (
SELECT a.pos_store_id AS shop_id
      ,a.store_code
      ,a.material_code
      ,b.ds
      ,b.create_time
      ,a.category_level2
      ,if(c.category_level2 = '桌均',qty,
            if(c.category_level2 like '%下饭菜%',income_tax_xfc,0) + 
            if(c.category_level2 like '%大火锅%',income_tax_dhg,0) +
            if(c.category_level2 like '%拌饭%',income_tax_bf,0) +
            if(c.category_level2 like '%外卖总营业额%',NVL(income_tax_xfc,0) + NVL(income_tax_dhg,0) + NVL(income_tax_bf,0),0)
        ) AS real_qty
    --   ,CASE 
    --     WHEN category_level2 = '下饭菜' THEN income_tax_xfc
    --     WHEN category_level2 = '大火锅' THEN income_tax_dhg
    --     WHEN category_level2 = '拌饭' THEN income_tax_bf
    --     WHEN category_level2 = '外卖总营业额' THEN NVL(income_tax_xfc,0) + NVL(income_tax_dhg,0) + NVL(income_tax_bf,0)
    --     ELSE qty 
    --    END AS real_qty
      ,b.date_attribute
FROM argo_2.dwd_jxc_consumables_strategy_deal_df AS a
JOIN tb_wm_old_l AS b
  ON a.pos_store_id = b.shop_id
join argo_2.dwd_mid_jxc_consumables_strategy_deal_df c
on a.pos_store_id = c.pos_store_id
and a.material_code = c.material_code
and c.ds = max_pt('argo_2.dwd_mid_jxc_consumables_strategy_deal_df')
WHERE a.ds = MAX_PT('argo_2.dwd_jxc_consumables_strategy_deal_df')
  AND b.ds <= '${bizdate}'
)
,start_stock AS (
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
,kyr AS (    ---实际可用日
    SELECT pos_store_id,material_code
        ,SUBSTR(ds,1,8) AS kyr
        ,MIN(leading_time) AS leading_time
        ,SUBSTR(REPLACE(CAST(DATEADD(TO_DATE(SUBSTR(ds, 1, 8), 'yyyymmdd')
                ,CAST(MIN(leading_time) AS INT),'dd') 
            AS STRING ),'-',''),1,8) AS kyr_ds --交货日期
        ,MIN(final_date) AS final_date  --实际可用日
    FROM argo_2.ads_algo_strategy_final_date_df
    WHERE SUBSTR(ds,1,8) >= '${bizdate_30}'
    AND SUBSTR(ds,1,8) <= '${bizdate}'
    AND ds like '%11'
    GROUP BY pos_store_id,material_code,SUBSTR(ds,1,8)
)
,pd_mx AS ( --内销订单表 转基本单位
    SELECT pos_store_id
          ,material_code
          ,delivery_date --到货日期
          ,SUM(real_order)  AS real_order --基本单位订货量
    FROM argo_2.dwd_gyl_real_order_owid_hi AS t
    WHERE ds = '${today}'
      AND hh = 7
      AND delivery_date >= '${bizdate_30}'
      AND pos_store_id IS NOT NULL
      AND EXISTS(
            SELECT 1
            FROM udi.ods_chain_scm_material_change_record_df AS a
            JOIN start_stock s
              ON a.shop_id = s.shop_id
             AND a.material_code = s.material_code
             AND (
                     s.last_inv_time IS NULL
                     OR a.change_time > s.last_inv_time
                 )
             AND REPLACE(REPLACE(SUBSTR(a.change_time,1,13),'-',''),' ','') < '${today_08}' --限制内销订单签收时间小于今天8点
            WHERE a.ds = '${bizdate}'
            AND a.change_type IN ('ADD_ORDER_GOODS')
            AND a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
            AND a.change_time >= TO_DATE('${bizdate_30}', 'yyyymmdd')
            AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd')
            AND EXISTS(SELECT 1 
                FROM argo_2.src_scm_material_configuration_item_df AS xlt
                WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
                AND a.material_code = xlt.material_code
                AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
                AND xlt.config_value = 'WASTAGE'
                )
            AND (a.extend_item_id = t.open_bill_id OR a.extend_item_id = t.consignment_order_id) --关联开货的订单
            AND a.shop_id = t.pos_store_id
            AND a.material_code = t.material_code
      )
    GROUP BY pos_store_id
          ,material_code
          ,delivery_date --到货日期    
)
--内销订单增加替换物料集合
,replace_material AS (
    SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df AS a
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
    AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    AND dr = 'N'
    )
,material_change_pd_mx AS (
    SELECT 
           a.pos_store_id
          ,a.material_code
          ,a.delivery_date --到货日期
          ,a.real_order --基本单位订货量
        ,c.material_replace_code
        ,c.conversion_scale
    FROM pd_mx a 
    LEFT JOIN replace_material c 
    ON a.material_code = c.material_code
)
,h_pd_mx AS (
    SELECT         
           pos_store_id
          ,material_code
          ,delivery_date --到货日期
          ,real_order --基本单位订货量
          ,material_replace_code
    FROM material_change_pd_mx
    WHERE NVL(material_replace_code,'X') = 'X'
    UNION ALL 
    -- 替换物料集物料
    SELECT 
        a.pos_store_id,b.material_code,delivery_date
        ,ROUND(SUM(a.real_order / b.conversion_scale),2) AS real_order
        ,a.material_replace_code
    FROM 
        (SELECT 
            a.pos_store_id,a.material_replace_code,delivery_date
            ,NVL(a.real_order*a.conversion_scale,0) AS real_order     
        FROM 
            material_change_pd_mx a 
        WHERE NVL(a.material_replace_code,'X') <> 'X'
        ) a 
    LEFT JOIN 
        replace_material b  
    ON  a.material_replace_code = b.material_replace_code
    -- LEFT JOIN loss
    -- ON b.material_code = loss.material_code
    GROUP BY a.pos_store_id,b.material_code
        ,a.material_replace_code,delivery_date
)    
,daily_inbound AS (
    -- 2. 统计最后一次盘点时间之后的每日入库量
    -- 只统计 ADD_ORDER_GOODS
    -- 没有最后一次盘点时间时，原始入库保留
    SELECT  
        t.shop_id,
        t.material_code,
        t.busi_date,
        SUM(t.change_amount) AS in_qty
        --,1 as rn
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
           ,'ADD_ORDER_GOODS_CHARGE_AGAINST'  --,'ADD_ORDER_GOODS' --开货收货入库 （开货收货入库冲销）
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
    UNION ALL
    SELECT pd_mx.pos_store_id AS shop_id
        ,pd_mx.material_code
        ,REPLACE(SUBSTR(NVL(kyr.final_date,DATEADD(TO_DATE(pd_mx.delivery_date, 'yyyymmdd')
                ,1,'dd') 
                ),1,10),'-','') AS busi_date --实际可用日
        ,pd_mx.real_order AS in_qty --基本单位订货量
        --,2 as rn
    FROM h_pd_mx AS pd_mx
    LEFT JOIN kyr
    ON pd_mx.pos_store_id = kyr.pos_store_id
    AND pd_mx.material_code = kyr.material_code
    AND pd_mx.delivery_date = kyr.kyr_ds
    LEFT JOIN start_stock s
      ON pd_mx.pos_store_id = s.shop_id
     AND pd_mx.material_code = s.material_code
    WHERE (
            s.last_inv_time IS NULL
            OR REPLACE(SUBSTR(NVL(kyr.final_date,DATEADD(TO_DATE(pd_mx.delivery_date, 'yyyymmdd')
                ,1,'dd') 
                ),1,10),'-','') >= REPLACE(SUBSTR(s.last_inv_time,1,10),'-','')
            --OR REPLACE(REPLACE(REPLACE(SUBSTR(t.change_time,1,16),'-',''),' ',''),':','') >= REPLACE(REPLACE(REPLACE(SUBSTR(s.last_inv_time,1,16),'-',''),' ',''),':','')
          )
        AND EXISTS(SELECT 1
                FROM argo_2.dwd_chain_scm_material_record_df t
                WHERE t.ds = '${bizdate}'
                AND pd_mx.pos_store_id = t.shop_id
                AND pd_mx.material_code = t.material_code
        )
)
,one_use_old AS (
    -- 3. 取最新单桌消耗量
    SELECT
        shop_id,
        material_code,
        one_table_use
    FROM argo_2.dwd_consume_material_change_df
    WHERE ds = MAX_PT('argo_2.dwd_consume_material_change_df')
)
----上游消耗数据增加物料集维度
,material_change_one_use AS (
    SELECT 
         a.shop_id
        ,a.material_code
        ,a.one_table_use
        ,c.material_replace_code
        ,c.conversion_scale
    FROM one_use_old a 
    LEFT JOIN replace_material c 
    ON a.material_code = c.material_code
)
,material_change_one_use_qc AS ( --将同一物料集合下面只取1个物料
    SELECT a.shop_id
          ,a.material_code
          ,a.one_table_use
        ,a.material_replace_code
        ,a.conversion_scale
    FROM (
        SELECT 
           a.shop_id
          ,a.material_code
          ,a.one_table_use
          ,a.material_replace_code
          ,a.conversion_scale
          ,row_number() OVER (PARTITION BY a.shop_id, a.material_replace_code ORDER BY material_code DESC) AS rn
    FROM material_change_one_use a 
    WHERE NVL(a.material_replace_code,'X') <> 'X'
    ) AS a
    WHERE rn = 1
)
,one_use AS (
    SELECT         
           shop_id
          ,material_code
          ,one_table_use
          ,material_replace_code
    FROM material_change_one_use
    WHERE NVL(material_replace_code,'X') = 'X'
    UNION ALL 
    -- 替换物料集物料
    SELECT 
        a.shop_id,b.material_code
        ,SUM(a.one_table_use / b.conversion_scale) AS one_table_use
        ,a.material_replace_code
    FROM 
        (SELECT 
            a.shop_id,a.material_replace_code
            ,NVL(a.one_table_use*a.conversion_scale,0) AS one_table_use     
        FROM 
            material_change_one_use_qc a 
        WHERE NVL(a.material_replace_code,'X') <> 'X'
        ) a 
    LEFT JOIN 
        replace_material b  
    ON  a.material_replace_code = b.material_replace_code
    -- LEFT JOIN loss
    -- ON b.material_code = loss.material_code
    GROUP BY a.shop_id,b.material_code
        ,a.material_replace_code
) 
,daily_consume AS (
    -- 4. 按天汇总理论消耗量
    -- 理论消耗 = 当天营业桌数 * 单桌消耗量
    -- 有最后一次盘点时间时，只统计该盘点时间之后的消耗
    -- 没有最后一次盘点时间时，原始消耗保留
    SELECT
        w.shop_id,
        w.material_code,
        w.ds AS busi_date,
        SUM(w.real_qty) * NVL(u.one_table_use, 0) AS consume_qty
    FROM tb_wm_old w
    LEFT JOIN one_use u
      ON w.shop_id = u.shop_id
     AND w.material_code = u.material_code
    LEFT JOIN start_stock s
      ON w.shop_id = s.shop_id
     AND w.material_code = s.material_code
    WHERE w.ds <= '${bizdate}'
      AND (
            s.last_inv_time IS NULL
            OR w.create_time > s.last_inv_time
          )
    GROUP BY
        w.shop_id,
        w.material_code,
        w.ds,
        u.one_table_use
),
daily_sum AS (
    -- 5. 合并每天入库、每天消耗，并补起始盘点日
    SELECT
        x.shop_id,
        x.material_code,
        x.busi_date,
        SUM(x.in_qty) AS in_qty,
        SUM(x.consume_qty) AS consume_qty
    FROM (
        -- 每天入库
        SELECT
            shop_id,
            material_code,
            busi_date,
            in_qty,
            0.0 AS consume_qty
        FROM daily_inbound

        UNION ALL

        -- 每天消耗
        SELECT
            shop_id,
            material_code,
            busi_date,
            0.0 AS in_qty,
            consume_qty
        FROM daily_consume

        UNION ALL

        -- 起始盘点日补一行，保证起始库存进入累计
        SELECT
            shop_id,
            material_code,
            start_busi_date AS busi_date,
            0.0 AS in_qty,
            0.0 AS consume_qty
        FROM start_stock
    ) x
    GROUP BY
        x.shop_id,
        x.material_code,
        x.busi_date
)
,stock_base AS (
    -- 6. 先计算“未归零”的累计库存
    -- raw_cum_stock = 起始库存 + 截至当天累计(入库 - 消耗)
    SELECT
        d.shop_id,
        d.material_code,
        d.busi_date,
        NVL(s.start_amount, 0) AS start_amount,
        d.in_qty,
        last_inv_time,
        d.consume_qty,
        NVL(s.start_amount, 0)
        + SUM(d.in_qty - d.consume_qty) OVER (
            PARTITION BY d.shop_id, d.material_code
            ORDER BY d.busi_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS raw_cum_stock
    FROM daily_sum d
    LEFT JOIN start_stock s
      ON d.shop_id = s.shop_id
     AND d.material_code = s.material_code
    WHERE d.busi_date <= '${today}'
)
,stock_calc AS (
    -- 7. 按“每天小于0立刻归0”的口径计算理论库存
    -- 等价于递推公式：
    -- end_stock_t = max(0, end_stock_(t-1) + in_qty - consume_qty)
    SELECT
        shop_id,
        material_code,
        last_inv_time,
        busi_date,
        start_amount,
        in_qty,
        consume_qty,
        raw_cum_stock
        - LEAST(
            0,
            MIN(raw_cum_stock) OVER (
                PARTITION BY shop_id, material_code
                ORDER BY busi_date
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            )
        ) AS end_stock
    FROM stock_base
)
,final_stock AS (
    -- 8. 取每个门店、每个物料截至 bizdate 的最后一条理论库存
    SELECT
        shop_id,
        material_code,
        busi_date,
        last_inv_time,
        in_qty,
        consume_qty,
        end_stock,
        ROW_NUMBER() OVER (
            PARTITION BY shop_id, material_code
            ORDER BY busi_date DESC
        ) AS rn
    FROM stock_calc
),
zt_b_7 AS (
    -- 9. 最近7天在途量（已聚合到门店物料粒度）
    SELECT
        shopid AS shop_id,
        material_code,
        SUM(onthewaynum) AS onthewaynum
    FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
    WHERE ds = '${today}'
      AND hh = 8
      AND REPLACE(SUBSTR(onthewaydate, 1, 10), '-', '') < '${today}'
      AND REPLACE(SUBSTR(onthewaydate, 1, 10), '-', '') >= '${bizdate_7}'
    GROUP BY
        shopid,
        material_code
)
,zt_b_7_out AS ( --先找到应签未签的数据
     SELECT
        shopid AS shop_id,
        material_code,
        SUBSTR(onthewaydate, 1, 10) AS onthewaydate,  --交货日
        open_id AS open_bill_id --交货单号
    FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf AS a
    LATERAL VIEW explode(split(NVL(a.open_bill_id,'') ||','|| NVL(a.consignment_order_id,''), ',')) e AS open_id
    WHERE ds = '${today}'
        AND hh = 8
        AND REPLACE(SUBSTR(onthewaydate, 1, 10), '-', '') < '${today}'
        AND REPLACE(SUBSTR(onthewaydate, 1, 10), '-', '') >= '${bizdate_7}'
        AND (a.open_bill_id IS NOT NULL OR a.consignment_order_id IS NOT NULL)
    GROUP BY shopid,
            material_code,
            SUBSTR(onthewaydate, 1, 10),  --交货日
            open_id
)
,l_8_11 AS (  --8点到11点之间的开货入库数量
    SELECT a.shop_id
          ,a.shop_name
          ,a.material_code
          ,a.material_unit
          ,a.material_unit_code
          ,a.extend_item_id
          ,a.change_time
          ,a.busi_date
          ,a.change_amount
          ,REPLACE(REPLACE(SUBSTR(a.change_time,1,13),'-',''),' ','')
    FROM udi.src_chain_scm_material_change_record_hi AS a
    JOIN zt_b_7_out AS b
      ON a.shop_id = b.shop_id
     AND a.material_code = b.material_code
     AND a.extend_item_id = b.open_bill_id
    WHERE ds = '${bizdate}'
      AND a.change_type IN ('ADD_ORDER_GOODS')
      --AND a.shop_id = 'C133541750000000A60000000016E000'
      AND REPLACE(REPLACE(SUBSTR(a.change_time,1,13),'-',''),' ','') >= '${today_08}'
      AND REPLACE(REPLACE(SUBSTR(a.change_time,1,13),'-',''),' ','') < '${today_11}'
)
,material_change AS (
    SELECT 
        a.shop_id
        ,a.material_code
        ,a.material_unit AS material_unit
        ,a.material_unit_code
        ,c.material_replace_code
        ,a.change_time
        ,a.busi_date
        ,a.change_amount AS change_amount
        ,c.conversion_scale
    FROM l_8_11 a 
    LEFT JOIN replace_material c 
    ON a.material_code = c.material_code
)
,re_8_11 AS (
    SELECT 
        shop_id,material_code,material_unit
        ,material_unit_code,material_replace_code
        ,change_time
        ,busi_date,change_amount
    FROM material_change
    WHERE NVL(material_replace_code,'X') = 'X'
    UNION ALL 
    -- 替换物料集物料
    SELECT 
        a.shop_id,b.material_code
        ,MAX(b.sap_unit_name) AS material_base_unit_name
        ,MAX(b.sap_unit_code) AS material_base_unit_code
        ,a.material_replace_code
        ,MAX(a.change_time) AS change_time
        ,a.busi_date
        ,ROUND(SUM(a.change_amount / b.conversion_scale),2) AS change_amount
    FROM 
        (SELECT 
            a.shop_id,a.material_replace_code
            ,a.change_time
            ,a.busi_date
            ,NVL(a.change_amount*a.conversion_scale,0) AS change_amount     
        FROM 
            material_change a 
        WHERE NVL(a.material_replace_code,'X') <> 'X'
        ) a 
    LEFT JOIN 
        replace_material b  
    ON  a.material_replace_code = b.material_replace_code
    -- LEFT JOIN loss
    -- ON b.material_code = loss.material_code
    GROUP BY a.shop_id,b.material_code
        ,a.material_replace_code
        ,REPLACE(REPLACE(REPLACE(a.change_time,'-',''),' ',''),':','')
        ,a.busi_date
)       
---在途考虑替换物料集合
,material_change_zt_b_7 AS (
    SELECT 
        a.shop_id,
        a.material_code,
        a.onthewaynum
        ,c.material_replace_code
        ,c.conversion_scale
    FROM zt_b_7 a 
    LEFT JOIN replace_material c 
    ON a.material_code = c.material_code
)
,h_zt_b_7 AS (
    SELECT 
        shop_id,
        material_code,
        onthewaynum,material_replace_code
    FROM material_change_zt_b_7
    WHERE NVL(material_replace_code,'X') = 'X'
    UNION ALL 
    -- 替换物料集物料
    SELECT 
        a.shop_id,b.material_code
        ,ROUND(SUM(a.onthewaynum / b.conversion_scale),2) AS onthewaynum
        ,a.material_replace_code
    FROM 
        (SELECT 
            a.shop_id,a.material_replace_code
            ,NVL(a.onthewaynum*a.conversion_scale,0) AS onthewaynum     
        FROM 
            material_change_zt_b_7 a 
        WHERE NVL(a.material_replace_code,'X') <> 'X'
        ) a 
    LEFT JOIN 
        replace_material b  
    ON  a.material_replace_code = b.material_replace_code
    -- LEFT JOIN loss
    -- ON b.material_code = loss.material_code
    GROUP BY a.shop_id,b.material_code
        ,a.material_replace_code
)     
insert overwrite table argo_2.dwd_chain_scm_material_calc_df PARTITION (ds = '${bizdate}')
SELECT
    f.shop_id,                                      -- 门店编码
    st.store_name,
    f.last_inv_time,                                --最近一次盘点时间
    f.material_code,                               -- 物料编码
    f.busi_date,                                   -- 截至 bizdate 取到的最后业务日期
    f.in_qty,                                      -- 最后有效业务日期当天入库量
    f.consume_qty,                                 -- 最后有效业务日期当天理论消耗量
    NVL(z.onthewaynum, 0) AS onthewaynum,          -- 最近7天在途量
    f.end_stock AS theory_stock_without_ontheway,  -- 不含在途量的理论库存
    f.end_stock + NVL(z.onthewaynum, 0) AS theory_stock, -- 含在途量的最终理论库存
    re_8_11.change_amount AS ztqs_inv,  --应签未签在8~11点之间签收的物料量
    f.end_stock + NVL(re_8_11.change_amount, 0) AS theory_stock_2 -- 含应签未签在8~11点之间签收的物料量的最终理论库存
    --,calc_inventory AS "现有策略计算日理论库存"
FROM final_stock f
LEFT JOIN h_zt_b_7 z
  ON f.shop_id = z.shop_id
 AND f.material_code = z.material_code
LEFT JOIN cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic') 
 --AND st.store_name IN ('北京二十八店','北京八十八店','北京八十九店','北京二十二店','深圳十四店','深圳三十一店')
 AND f.shop_id = st.pos_store_id
LEFT JOIN (
    SELECT shop_id,material_code,
        SUM(change_amount) AS change_amount
    FROM re_8_11
    group by shop_id,material_code
    ) AS re_8_11
  ON f.shop_id = re_8_11.shop_id
 AND f.material_code = re_8_11.material_code
WHERE f.rn = 1 
  --AND st.store_name IN ('北京一百店')
;
