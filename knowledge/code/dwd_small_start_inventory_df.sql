--@exclude_input=argo_2.dwd_jxc_consumables_income_tax_df
--@exclude_input=argo_2.dwd_mid_jxc_consumables_strategy_deal_df
--@exclude_input=argo_2.dwd_consume_material_change_df
--@exclude_input=argo_2.dwd_consume_material_change_one_df
--@exclude_input=argo_2.dwd_algo_table_forecast_day_di
--@exclude_input=argo_2.dwd_jxc_consumables_strategy_deal_df
--@exclude_input=argo_2.ads_trd_krywm_store_bill_df
--@exclude_input=alg_prd.dwd_algo_takeout_forecast_di
--@exclude_input=argo_2.ads_algo_strategy_final_date_df
--@exclude_input=udi.ods_chain_scm_material_category_rel_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--@exclude_input=argo_2.dwd_jxc_scm_store_material_order_freq_hf
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=alg_prd.ads_forecast_table_evaluation_di
--@exclude_input=alg_prd.ads_store_table_min_max_di
--@exclude_input=argo_2.ads_yq_store_table_min_max_df
--@exclude_input=argo_2.dwd_chain_scm_material_calc_df
--odps sql 
--********************************************************************--
--创建时间:2025-11-14 19:52:32
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_small_start_inventory_wlj_df(
-- 	shop_id STRING COMMENT '门店id',
--     shop_name STRING COMMENT '门店名称',
--     material_code STRING COMMENT '物料编码',
--     top_table2 STRING COMMENT '单物料高峰',
--     low_table2 STRING COMMENT '单物料低峰',
--     re_top_table2 STRING COMMENT '物料集高峰',
--     re_low_table2 STRING COMMENT '物料集低峰',
--     one_table_use STRING COMMENT '单物料点击率',
--     re_table_use STRING COMMENT '物料集点击率'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='小料台高低峰') 
-- LIFECYCLE 3650;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_small_start_inventory_df(
-- 	shop_id STRING COMMENT '门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 parent_category_name STRING COMMENT '物料分类',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_unit_code STRING COMMENT '物料单位编码',
-- 	 old_amount STRING COMMENT '期初库存',
-- 	 change_amount STRING COMMENT '期间使用量',
-- 	 so_far_amount STRING COMMENT '最近盘点至今收货数量_盘点后收货',
-- 	 so_far_real_qty STRING COMMENT '最近盘点至今营业桌数(不含计算日当日)_盘点后桌数',
-- 	 so_far_material_amount STRING COMMENT '最近盘点至今物料消耗量',
-- 	 new_amount STRING COMMENT '期末库存_最新盘点库存',
-- 	 change_time_old STRING COMMENT '期初日期',
-- 	 change_time_new STRING COMMENT '期末日期',
-- 	 t_day_qty STRING COMMENT 'T日预测桌数',
-- 	 t_bhts_qty STRING COMMENT '计算日至备货天数营业桌数（不含计算日当日）',
-- 	 real_qty STRING COMMENT '期间营业总桌数',
-- 	 top_table STRING COMMENT '高峰桌数',
-- 	 low_table STRING COMMENT '低峰桌数',
-- 	 top_day STRING COMMENT '高峰天数',
-- 	 low_day STRING COMMENT '低峰天数',
-- 	 top_avg_table STRING COMMENT '高峰桌均',
-- 	 low_avg_table STRING COMMENT '低峰桌均',
-- 	 one_table_use STRING COMMENT '单桌使用量',
-- 	 start_date STRING COMMENT '备货开始日期',
-- 	 day_diff STRING COMMENT '备货天数',
-- 	 onthewaynum STRING COMMENT '实时在途',
-- 	 safe_day STRING COMMENT '保质期',
-- 	 calc_inventory STRING COMMENT '计算日理论库存',
-- 	 sales_inventory STRING COMMENT '销售日理论库存',
-- 	 found_inventory STRING COMMENT '基础目标库存',
-- 	 final_inventory STRING COMMENT '最终目标库存',
-- 	 theory_consume DOUBLE COMMENT '理论消耗',
-- 	 top_table2 STRING COMMENT '单物料高峰',
-- 	 low_table2 STRING COMMENT '单物料低峰',
-- 	 re_top_table2 STRING COMMENT '物料集高峰',
-- 	 re_low_table2 STRING COMMENT '物料集低峰',
-- 	 lg STRING COMMENT '策略类型'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='小料台目标库存计算') 
-- LIFECYCLE 3650;
 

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
,x_n AS (
    SELECT a.ts_store_code AS store_code
        ,a.forecast_date AS data_time
        ,a.type AS busi_type
        ,a.forecast_turnover AS income_tax
        ,b.income_tax_all
    FROM alg_prd.dwd_algo_takeout_forecast_di AS a
    LEFT JOIN (SELECT ts_store_code,forecast_date,SUM(forecast_turnover) AS income_tax_all
            FROM alg_prd.dwd_algo_takeout_forecast_di
            WHERE ds = MAX_PT('alg_prd.dwd_algo_takeout_forecast_di') 
            GROUP BY ts_store_code,forecast_date
                ) AS b
    ON a.ts_store_code = b.ts_store_code
    AND a.forecast_date = b.forecast_date
    WHERE ds = MAX_PT('alg_prd.dwd_algo_takeout_forecast_di')
      AND a.forecast_date >= '${today}'
)
,dt_q AS (    
SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS data_time
FROM argo_2.ads_alg_ieos_marketing_calendar_df AS c
WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
  AND REPLACE(SUBSTR(use_date,1,10),'-','') >= '${bizdate_30}'
  AND REPLACE(SUBSTR(use_date,1,10),'-','') <= '${today_14}'
)
,dt_q_low AS (  --营业额
    SELECT dt_q.data_time
          ,nvl(l.store_code,n.store_code) AS store_code
          ,nvl(l.busi_type,n.busi_type) AS busi_type
          ,nvl(l.income_tax,n.income_tax)/1000 AS income_tax
          ,nvl(l.income_tax_all,n.income_tax_all)/1000 AS income_tax_all
    FROM dt_q
    LEFT JOIN argo_2.ads_trd_krywm_store_bill_df AS l 
    ON dt_q.data_time = l.data_time
    AND l.ds = MAX_PT('argo_2.ads_trd_krywm_store_bill_df')
    LEFT JOIN x_n AS n
    ON dt_q.data_time = n.data_time
    WHERE NVL(nvl(l.store_code,n.store_code),'-') NOT IN ('#N/A','0','-')
)
,dt_q_new AS (    
SELECT dt_q.data_time
      ,dt_q.store_code
      ,l1.income_tax AS income_tax_xfc
      ,l2.income_tax AS income_tax_dhg
      ,l3.income_tax AS income_tax_bf
      ,dt_q.income_tax_all
FROM (SELECT data_time,store_code,income_tax_all FROM dt_q_low GROUP BY data_time,store_code,income_tax_all) AS dt_q
LEFT JOIN dt_q_low AS l1
  ON dt_q.data_time = l1.data_time
 AND dt_q.store_code = l1.store_code
 AND l1.busi_type = '下饭菜'
LEFT JOIN dt_q_low AS l2
  ON dt_q.data_time = l2.data_time
 AND dt_q.store_code = l2.store_code
 AND l2.busi_type = '大火锅'
LEFT JOIN dt_q_low AS l3
  ON dt_q.data_time = l3.data_time
 AND dt_q.store_code = l3.store_code
 AND l3.busi_type = '拌饭' 
)
,qckc AS ( --期初库存
    SELECT a.shop_id,a.shop_name,a.material_code
        ,change_amount
        ,new_amount AS new_amount_old
        ,new_amount AS new_amount_new
        ,'期初库存' AS change_type
        ,busi_date AS change_time_old
        ,busi_date AS change_time_new
        ,change_time AS change_time_old_mx
        ,change_time AS change_time_new_mx
        ,material_unit_code
    FROM argo_2.dwd_chain_scm_material_record_one_df AS a
    WHERE ds = '${bizdate}'
        AND change_time = change_time_old2
        AND change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
    UNION
    SELECT a.shop_id,a.shop_name,a.material_code
        ,change_amount
        ,new_amount AS new_amount_old
        ,new_amount AS new_amount_new
        ,'期末库存' AS change_type
        ,busi_date AS change_time_old
        ,busi_date AS change_time_new
        ,change_time AS change_time_old_mx
        ,change_time AS change_time_new_mx
        ,material_unit_code
    FROM argo_2.dwd_chain_scm_material_record_one_df AS a
    WHERE ds = '${bizdate}'
        AND change_time = NVL(a.change_time_old1,GETDATE())
        AND change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS') 
    UNION
    SELECT a.shop_id,a.shop_name,a.material_code
        ,SUM(change_amount) AS change_amount
        ,MAX(IF(rn_old = 1,old_amount,0)) AS new_amount_old
        ,MAX(IF(rn_new = 1,new_amount,0)) AS new_amount_new
        ,'期间收货' AS change_type
        ,MIN(busi_date) AS change_time_old
        ,MAX(busi_date) AS change_time_new
        ,MIN(change_time) AS change_time_old_mx
        ,MAX(change_time) AS change_time_new_mx
        ,material_unit_code
    FROM (
        SELECT a.shop_id,a.shop_name,a.material_code
            ,a.change_amount
            ,a.new_amount
            ,a.old_amount
            ,a.busi_date
            ,material_unit_code
            ,a.change_time
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date DESC) AS rn_new
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date ASC) AS rn_old
        FROM argo_2.dwd_chain_scm_material_record_one_df AS a
        WHERE ds = '${bizdate}'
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
        AND a.change_time >= NVL(a.change_time_old2,TO_DATE('${bizdate_30}', 'yyyymmdd')) --最近第二次盘点，无最近第二次盘点按照最远时间计算
        AND a.change_time <= NVL(a.change_time_old1,GETDATE()) --有最近盘点时间用最近盘点时间，无最近盘点时间用计算日替换
    ) AS a
    GROUP BY a.shop_id,a.shop_name,a.material_code
        ,material_unit_code
    UNION
    SELECT a.shop_id,a.shop_name,a.material_code
        ,SUM(change_amount) AS change_amount
        ,MAX(IF(rn_old = 1,old_amount,0)) AS new_amount_old
        ,MAX(IF(rn_new = 1,new_amount,0)) AS new_amount_new
        ,'最近盘点至今收货' AS change_type
        ,MIN(busi_date) AS change_time_old
        ,MAX(busi_date) AS change_time_new
        ,MIN(change_time) AS change_time_old_mx
        ,MAX(change_time) AS change_time_new_mx
        ,material_unit_code
    FROM (
        SELECT a.shop_id,a.shop_name,a.material_code
            ,a.change_amount
            ,a.new_amount
            ,a.old_amount
            ,a.busi_date
            ,a.change_time
            ,material_unit_code
            ,a.change_time_old1
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date DESC) AS rn_new
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date ASC) AS rn_old
        FROM argo_2.dwd_chain_scm_material_record_one_df AS a
        WHERE ds = '${bizdate}'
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
            AND a.change_time >NVL(a.change_time_old1,GETDATE()) --有最近盘点时间用最近盘点时间，无最近盘点时间用计算日替换
            AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd') --需要限制小于当前计算日
    ) AS a
    GROUP BY a.shop_id,a.shop_name,a.material_code
        ,material_unit_code
)
,qc_1 AS (
    SELECT shop_id 
    ,material_code
    ,change_time_old
    ,new_amount_old
    ,change_time_old_mx
    FROM qckc
    WHERE change_type = '期初库存'
)
,qc AS (
    SELECT shop_id 
        ,material_code
        ,change_time_old
        ,new_amount_old
        ,change_time_old_mx
    FROM qckc
    WHERE change_type = '期间收货'
        AND NOT EXISTS(
            SELECT 1 
            FROM qc_1
            WHERE qc_1.shop_id = qckc.shop_id
            AND qc_1.material_code = qckc.material_code
        )
    UNION
    SELECT shop_id 
        ,material_code
        ,change_time_old
        ,new_amount_old
        ,change_time_old_mx
    FROM qc_1
)
,qm_1 AS (
    SELECT shop_id 
        ,material_code
        ,change_time_new
        ,new_amount_new
        ,change_time_new_mx
    FROM qckc
    WHERE change_type = '期末库存'
)
,qm AS (
    SELECT shop_id 
        ,material_code
        ,change_time_new
        ,new_amount_new
        ,change_time_new_mx
    FROM qckc
    WHERE change_type = '期间收货'
        AND NOT EXISTS(
            SELECT 1 
            FROM qm_1
            WHERE qm_1.shop_id = qckc.shop_id
            AND qm_1.material_code = qckc.material_code
        )
    UNION
    SELECT shop_id 
        ,material_code
        ,change_time_new
        ,new_amount_new
        ,change_time_new_mx
    FROM qm_1
)
,qckc_2 AS (
    SELECT a.shop_id
        ,a.shop_name    
        ,a.material_code
        ,material_unit_code
        ,MAX(qc.new_amount_old) --期初库存
      --,SUM(IF(change_type = '期间收货',change_amount,0)) AS change_amount  --期间使用量      
      ,MAX(NVL(qc.new_amount_old,0)) + 
       SUM(IF(change_type = '期间收货',change_amount,0))
       - MAX(NVL(qm.new_amount_new,0))
       AS change_amount  --期间使用量
        ,SUM(IF(change_type = '最近盘点至今收货',change_amount,0)) AS so_far_amount  --最近盘点至今收货
        --,MAX(qm.new_amount_new) AS new_amount --期末库存
        ,MAX(IF(qm.new_amount_new < 0,0,qm.new_amount_new)) AS new_amount --期末库存
        ,MIN(qc.change_time_old) AS change_time_old  --期初日期
        ,MAX(qm.change_time_new) AS change_time_new  --期末日期
        ,MIN(qc.change_time_old_mx) AS change_time_old_mx  --期初日期_明细粒度
        ,MAX(qm.change_time_new_mx) AS change_time_new_mx  --期末日期_明细粒度
    FROM qckc AS a
    LEFT JOIN qc
        ON a.shop_id = qc.shop_id
        AND a.material_code = qc.material_code
    LEFT JOIN qm
        ON a.shop_id = qm.shop_id
        AND a.material_code = qm.material_code
    GROUP BY a.shop_id
        ,a.shop_name    
        ,a.material_code
        ,material_unit_code
)
,new_old_store as (
    select store_code,store_old_code,pos_store_id
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)
,for_tb AS (
    SELECT COALESCE(b.store_code,b1.store_code) as store_code
        ,COALESCE(b.pos_store_id,b1.pos_store_id) as pos_store_id
        ,a.ds
        ,SUM(forecast_qty) AS forecast_qty
        ,SUM(real_qty) AS real_qty
    FROM alg_prd.ads_forecast_table_evaluation_di AS a 
    left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b
      ON a.store_code = b.store_code
     AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
     left join argo_2.ads_algo_gyl_base_organization_day_df as b1
     on a.store_code = b1.store_old_code
     and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    WHERE a.ds >= '${bizdate_30}'
    AND a.model = 'final'
    and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
    GROUP BY COALESCE(b.store_code,b1.store_code),COALESCE(b.pos_store_id,b1.pos_store_id),a.ds
    UNION ALL
    SELECT a.store_code
        ,a.pos_store_id
        ,a.forecast_date AS ds
        ,a.forecast_qty
        ,b.table_num AS real_qty
    FROM (
            SELECT store_code,shop_id,pos_store_id,forecast_date,sum(forecast_qty) as forecast_qty
            FROM argo_2.dwd_algo_table_forecast_day_di
            WHERE ds = '${bizdate}'
            group by store_code,shop_id,pos_store_id,forecast_date
            UNION 
            SELECT store_code,shop_id,pos_store_id,forecast_date,sum(forecast_qty) as forecast_qty
            FROM argo_2.dwd_algo_table_forecast_day_di
            WHERE ds < '${bizdate}'
            AND ds >= '${bizdate_30}'
            AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
            group by store_code,shop_id,pos_store_id,forecast_date
        ) AS a
    LEFT JOIN uds.ads_trd_yqkr_daily_report_di AS b
      ON a.shop_id = b.shop_id
     AND a.forecast_date = b.ds 
     AND b.ds >= '${bizdate_30}'
)
,table_old_l AS (
SELECT a.pos_store_id AS shop_id,a.ds
    ,forecast_qty
    ,real_qty
    ,dt_q_new.income_tax_xfc --下饭菜
    ,dt_q_new.income_tax_dhg --大火锅
    ,dt_q_new.income_tax_bf  --拌饭
    ,dt_q_new.income_tax_all --外卖总营业额
    ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END AS date_attribute
FROM for_tb AS a 
JOIN argo_2.ads_alg_ieos_marketing_calendar_df AS c
ON REPLACE(SUBSTR(use_date,1,10),'-','') = a.ds
AND c.ds = '${bizdate}'
LEFT JOIN dt_q_new
  ON dt_q_new.store_code = a.store_code
  AND dt_q_new.data_time = a.ds
WHERE a.pos_store_id IS NOT NULL
GROUP BY a.pos_store_id,a.ds
    ,forecast_qty
    ,real_qty
    ,dt_q_new.income_tax_xfc --下饭菜
    ,dt_q_new.income_tax_dhg --大火锅
    ,dt_q_new.income_tax_bf  --拌饭
    ,dt_q_new.income_tax_all --外卖总营业额
    ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END
        )
,table_old AS (
    SELECT a.pos_store_id AS shop_id
      ,a.store_code
      ,a.material_code
      ,b.ds
      ,if(c.category_level2 = '桌均',IF(NVL(b.real_qty,0)<=0,b.forecast_qty,b.real_qty),
            if(c.category_level2 like '%下饭菜%',income_tax_xfc,0) + 
            if(c.category_level2 like '%大火锅%',income_tax_dhg,0) +
            if(c.category_level2 like '%拌饭%',income_tax_bf,0) +
            if(c.category_level2 like '%外卖总营业额%',income_tax_all,0)
        ) AS real_qty
    --   ,CASE 
    --     WHEN category_level2 = '下饭菜' THEN income_tax_xfc
    --     WHEN category_level2 = '大火锅' THEN income_tax_dhg
    --     WHEN category_level2 = '拌饭' THEN income_tax_bf
    --     WHEN category_level2 = '外卖总营业额' THEN income_tax_all
    --     ELSE IF(NVL(b.real_qty,0)<=0,b.forecast_qty,b.real_qty) 
    --    END AS real_qty
      ,b.date_attribute
FROM argo_2.dwd_jxc_consumables_strategy_deal_df AS a
JOIN table_old_l AS b
  ON a.pos_store_id = b.shop_id
join argo_2.dwd_mid_jxc_consumables_strategy_deal_df c
on a.pos_store_id = c.pos_store_id 
and a.material_code = c.material_code
and c.ds = max_pt('argo_2.dwd_mid_jxc_consumables_strategy_deal_df')
WHERE a.ds = MAX_PT('argo_2.dwd_jxc_consumables_strategy_deal_df')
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
)
---------------以下---------------------------------
,table_1 AS (--期间营业总桌数
    SELECT a.shop_id    
        ,a.shop_name    
        ,a.material_code
        ,a.change_time_old
        ,a.change_time_new
        ,SUM(b.real_qty) AS real_qty  
        ,SUM(IF(b.date_attribute IN (1,3),b.real_qty,0)) AS top_table --高峰桌数
        ,SUM(IF(b.date_attribute = 2,b.real_qty,0)) AS low_table --低峰桌数
        ,COUNT(DISTINCT IF(b.date_attribute IN (1,3),b.ds,NULL)) AS top_day --高峰天数
        ,COUNT(DISTINCT IF(b.date_attribute = 2,b.ds,NULL)) AS low_day --低峰天数
        ,ROUND(SUM(IF(b.date_attribute IN (1,3),b.real_qty,0))/COUNT(DISTINCT IF(b.date_attribute IN (1,3),b.ds,NULL)),2) AS top_avg_table --高峰桌均
        ,ROUND(SUM(IF(b.date_attribute = 2,b.real_qty,0))/COUNT(DISTINCT IF(b.date_attribute = 2,b.ds,NULL))) AS low_avg_table --低峰桌均
    FROM qckc_2 AS a
    JOIN tb_wm_old AS b
    ON a.shop_id = b.shop_id
    AND a.material_code = b.material_code
    --AND b.ds >  a.change_time_old
    --AND b.ds <= a.change_time_new 
    AND b.create_time > a.change_time_old_mx
    AND b.create_time < a.change_time_new_mx
    GROUP BY a.shop_id
        ,a.shop_name    
        ,a.material_code
        ,a.change_time_old
        ,a.change_time_new
)
---------------以上---------------------------------
--求期间总桌数 高低峰桌数 桌均
,p_tb_lov AS (
    SELECT a.shop_id    
        ,a.shop_name    
        ,a.material_code    
        ,IF(ROUND(NVL(a.change_amount,0) / b.real_qty,6)<0,0
            ,ROUND( NVL(a.change_amount,0) / b.real_qty,6)) AS one_table_use  --单桌使用量
        ,b.top_avg_table --高峰桌均
        ,b.low_avg_table --低峰桌均
    FROM qckc_2 AS a
    JOIN table_1 AS b
    ON a.shop_id = b.shop_id
    AND a.material_code = b.material_code
)
,tb AS (    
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
        row_number() OVER (PARTITION BY shop_id, material_code ORDER BY change_time DESC) AS rn_desc,
        row_number() OVER (PARTITION BY shop_id, material_code ORDER BY change_time ASC) AS rn_asc,
        IF(row_number() OVER (PARTITION BY shop_id, material_code ORDER BY change_time DESC)
            = row_number() OVER (PARTITION BY shop_id, material_code ORDER BY change_time ASC)
            ,'消耗品策略(仅1次开货记录)'
            ,lg
        )lg
    FROM argo_2.dwd_chain_scm_material_record_not_inventory_df
    WHERE ds = '${bizdate}'
        AND type = 'all' 
)
,bhts AS ( --获取门店的备货天数
    SELECT pos_store_id
        ,material_code
        ,GET_JSON_OBJECT(order_date, '$[0]') AS start_date
        ,NVL(GET_JSON_OBJECT(order_date, '$[1]'),'99999999') AS end_start
        ,MAX(NVL(DATEDIFF(
            TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'), 'yyyymmdd'),
            TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),
            'dd'
        ),90)) AS day_diff
    FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
    WHERE SUBSTR(ds,1,8) >= '${bizdate_30}'
    AND ds LIKE '%10'
    AND GET_JSON_OBJECT(order_date, '$[0]') = SUBSTR(ds,1,8)
    GROUP BY pos_store_id
          ,material_code
          ,GET_JSON_OBJECT(order_date, '$[0]')
          ,NVL(GET_JSON_OBJECT(order_date, '$[1]'),'99999999')
)
,dh AS (
    SELECT
        shop_id,
        shop_name,
        material_code,
        SUM(change_amount) AS change_amount, --开货量
        MIN(busi_date) AS busi_date_st, --起始业务日期
        MAX(busi_date) AS busi_date_en  --销售业务日期
        ,MAX(lg) AS lg
    FROM tb 
    group by shop_id,
        shop_name,
        material_code
)
,xsqz AS (
    SELECT
        dh.shop_id,
        dh.shop_name,
        dh.material_code,
        dh.change_amount, --开货量
        lg,
        TO_CHAR(DATEADD(TO_DATE(dh.busi_date_st,'yyyymmdd'),2,'dd'),'yyyymmdd') AS busi_date_old, --起始业务日期
        TO_CHAR(DATEADD(TO_DATE(dh.busi_date_en,'yyyymmdd'),1 + NVL(bhts.day_diff,1),'dd'),'yyyymmdd') AS busi_date_new  --销售业务日期 
    FROM dh
    LEFT JOIN bhts
        ON dh.shop_id = bhts.pos_store_id
        AND dh.material_code = bhts.material_code
        AND dh.busi_date_en = bhts.start_date
)
,dz AS (
    SELECT
        xsqz.shop_id,
        xsqz.shop_name,
        xsqz.material_code,
        xsqz.change_amount/SUM(table_old.real_qty) one_table_use, --开货量
        xsqz.change_amount,
        SUM(table_old.real_qty), --开货量
        xsqz.busi_date_old, --起始业务日期
        xsqz.busi_date_new  --销售业务日期 
        ,MAX(lg) AS lg
    FROM xsqz
    LEFT JOIN table_old
        ON xsqz.shop_id = table_old.shop_id
        AND xsqz.material_code = table_old.material_code
        AND  table_old.ds >= xsqz.busi_date_old
        AND  table_old.ds <= xsqz.busi_date_new
    GROUP BY xsqz.shop_id,
        xsqz.shop_name,
        xsqz.material_code,
        xsqz.change_amount, --开货量
        xsqz.busi_date_old, --起始业务日期
        xsqz.busi_date_new  --销售业务日期 
)
,dwl_one_xh AS (
    SELECT a.material_code
      ,AVG(a.one_table_use) AS one_table_use
      ,a.busi_type
      ,st.city_name
    FROM argo_2.dwd_consume_material_change_one_df AS a
    JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st
      ON a.shop_id = st.pos_store_id
     AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    WHERE a.one_table_use > 0
      AND a.ds = MAX_PT('argo_2.dwd_consume_material_change_one_df')
GROUP BY a.material_code
      ,a.busi_type
      ,st.city_name
)
,dwl_one AS (
    SELECT shop_id
          ,material_code
          ,one_table_use
    FROM argo_2.dwd_consume_material_change_one_df
    WHERE ds = MAX_PT('argo_2.dwd_consume_material_change_one_df')
)
,inv AS (
    SELECT a.shop_id    
        ,a.shop_name    
        ,a.material_code
        ,a.top_avg_table --高峰桌均
        ,a.low_avg_table --低峰桌均
        ,IF(
                (dwl_one.one_table_use = 0
                OR IF(NVL(dz.one_table_use,0)<=0,dwl_one_xh.one_table_use,dz.one_table_use) = 0
                OR lg IN ('消耗品策略(无盘点记录)','消耗品策略(最近盘差为0)','消耗品策略(仅1次开货记录)')
                ) AND dwl_one_xh.one_table_use > 0
            ,dwl_one_xh.one_table_use
            ,IF(dwl_one.one_table_use > 0 ,dwl_one.one_table_use, --增加尧哥配置单物料单桌消耗量
                IF(NVL(dz.one_table_use,0)<=0,dwl_one_xh.one_table_use,dz.one_table_use)
                )
        )  AS one_table_use  --单桌使用量
        ,lg
    FROM p_tb_lov AS a
    LEFT JOIN dz
    ON a.shop_id = dz.shop_id
        AND a.material_code = dz.material_code
    LEFT JOIN dwl_one
    ON a.shop_id = dwl_one.shop_id
        AND a.material_code = dwl_one.material_code
    LEFT join argo_2.dwd_mid_jxc_consumables_strategy_deal_df c
      on a.shop_id = c.pos_store_id
     and a.material_code = c.material_code
     AND c.ds = MAX_PT('argo_2.dwd_mid_jxc_consumables_strategy_deal_df')   
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st
      ON a.shop_id = st.pos_store_id
     AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    LEFT JOIN dwl_one_xh
           ON a.material_code = dwl_one_xh.material_code
          AND c.category_level2 = dwl_one_xh.busi_type --物料路由
          AND st.city_name = dwl_one_xh.city_name --城市
    WHERE EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
    )
)
,d_gdf AS (
    SELECT inv.shop_id
        ,inv.material_code
        ,b.table_num_max
        ,top_avg_table
        ,b.table_num_min
        ,low_avg_table
        ,IF(b.table_num_max>0,b.table_num_max,top_avg_table)*one_table_use AS top_table2 --单物料高峰
      ,IF(b.table_num_min>0,b.table_num_min,low_avg_table)*one_table_use AS low_table2 --单物料低峰
      ,one_table_use
    FROM inv
    LEFT JOIN (
        SELECT COALESCE(b.pos_store_id,b1.pos_store_id) as pos_store_id
            ,c.material_code
            ,max(CAST(a.table_num_min AS DOUBLE)) as table_num_min
            ,max(CAST(a.table_num_max AS DOUBLE)) as table_num_max
        FROM alg_prd.ads_store_table_min_max_di AS a
        left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b 
        ON a.store_code = b.store_code
        AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
        left join argo_2.ads_algo_gyl_base_organization_day_df as b1
        on a.store_code = b1.store_old_code
        and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        JOIN argo_2.dwd_jxc_consumables_strategy_deal_df AS c 
        ON c.pos_store_id = COALESCE(b.pos_store_id,b1.pos_store_id)
        AND c.ds = MAX_PT('argo_2.dwd_jxc_consumables_strategy_deal_df')
        AND c.category_level2 = '桌均'
        WHERE a.ds = MAX_PT('alg_prd.ads_store_table_min_max_di')
            and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
        group by COALESCE(b.pos_store_id,b1.pos_store_id),c.material_code
        union 
        select t1.pos_store_id,
            t3.material_code,
            CAST(t1.table_num_min AS DOUBLE) AS table_num_min,
            CAST(t1.table_num_max AS DOUBLE) AS table_num_max
        from argo_2.ads_yq_store_table_min_max_df t1
        join argo_2.ads_algo_gyl_base_organization_day_df t2
        on t1.pos_store_id = t2.pos_store_id
        and t2.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        join argo_2.dwd_jxc_consumables_strategy_deal_df as t3
        on t1.pos_store_id = t3.pos_store_id
        and t3.ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
        and t3.category_level2 = '桌均'
        where t1.ds = max_pt('argo_2.ads_yq_store_table_min_max_df')
        union 
        select t1.pos_store_id,
            t3.material_code,
            ROUND(t1.table_num_min/1000,4) AS table_num_min,
            ROUND(t1.table_num_max/1000,4) AS table_num_max
        from argo_2.ads_wm_store_qty_min_max_df t1
        join argo_2.dwd_jxc_consumables_strategy_deal_df as t3
        on t1.pos_store_id = t3.pos_store_id
        and t3.ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
        and t3.category_level2 = t1.busi_type
        where t1.ds = max_pt('argo_2.ads_yq_store_table_min_max_df')
        ) AS b 
    ON inv.shop_id = b.pos_store_id
    AND inv.material_code = b.material_code
)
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
,zj AS (
    SELECT a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.top_avg_table  --高峰桌均数
        ,a.low_avg_table  --低峰桌数
        ,a.one_table_use --单桌消耗
        ,c.material_replace_code --替换物料集id
        ,c.conversion_scale --转变系数
    FROM inv AS a
    LEFT JOIN replace_material AS c
    ON a.material_code = c.material_code
) 
-- 加工替换物料集物料
,re_mat AS (
    SELECT a.shop_id
        ,a.shop_name
        ,b.material_code
        ,a.top_avg_table  --高峰桌数
        ,a.low_avg_table  --低峰桌数
        --,a.one_table_use --单桌消耗
        ,b.material_replace_code --替换物料集id
        ,b.conversion_scale
        ,a.top_avg_table*a.one_table_use/NVL(b.conversion_scale,1) AS re_top_table2 --物料集高峰
        ,a.low_avg_table*a.one_table_use/NVL(b.conversion_scale,1) AS re_low_table2 --物料集低峰
        ,ROUND(a.one_table_use / NVL(b.conversion_scale,1),2) AS one_table_use
    FROM (
        SELECT 
            a.shop_id
            ,a.shop_name
            ,a.material_code
            ,IF(tab.table_num_max>0,tab.table_num_max,top_avg_table) AS top_avg_table  --高峰桌数
            ,IF(tab.table_num_min>0,tab.table_num_min,low_avg_table) AS low_avg_table  --低峰桌数
            --,a.one_table_use --单桌消耗
            ,a.material_replace_code --替换物料集id
            ,a.conversion_scale --转变系数
            ,NVL(a.one_table_use*NVL(a.conversion_scale,1),0) AS one_table_use
        FROM 
            zj a  
        LEFT JOIN (
            SELECT COALESCE(b.pos_store_id,b1.pos_store_id) as pos_store_id
                ,c.material_code
            ,max(CAST(a.table_num_min AS DOUBLE)) as table_num_min
            ,max(CAST(a.table_num_max AS DOUBLE)) as table_num_max
            FROM alg_prd.ads_store_table_min_max_di AS a
            left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b 
            ON a.store_code = b.store_code
            AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            left join argo_2.ads_algo_gyl_base_organization_day_df as b1
            on a.store_code = b1.store_old_code
            and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
            JOIN argo_2.dwd_jxc_consumables_strategy_deal_df AS c 
            ON c.pos_store_id = COALESCE(b.pos_store_id,b1.pos_store_id)
            AND c.ds = MAX_PT('argo_2.dwd_jxc_consumables_strategy_deal_df')
            AND c.category_level2 = '桌均'
            WHERE a.ds = MAX_PT('alg_prd.ads_store_table_min_max_di')
            and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
            group by COALESCE(b.pos_store_id,b1.pos_store_id),c.material_code
            union --外卖
            select t1.pos_store_id,
                t3.material_code,
                CAST(t1.table_num_min AS DOUBLE) AS table_num_min,
                CAST(t1.table_num_max AS DOUBLE) AS table_num_max
            from argo_2.ads_yq_store_table_min_max_df t1
            join argo_2.ads_algo_gyl_base_organization_day_df t2
            on t1.pos_store_id = t2.pos_store_id
            and t2.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
            join argo_2.dwd_jxc_consumables_strategy_deal_df as t3
            on t1.pos_store_id = t3.pos_store_id
            and t3.ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
            and t3.category_level2 = '桌均'
            where t1.ds = max_pt('argo_2.ads_yq_store_table_min_max_df')
            union 
            select t1.pos_store_id,
                t3.material_code,
            ROUND(t1.table_num_min/1000,4) AS table_num_min,
            ROUND(t1.table_num_max/1000,4) AS table_num_max
            from argo_2.ads_wm_store_qty_min_max_df t1
            join argo_2.dwd_jxc_consumables_strategy_deal_df as t3
            on t1.pos_store_id = t3.pos_store_id
            and t3.ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
            and t3.category_level2 = t1.busi_type
            where t1.ds = max_pt('argo_2.ads_yq_store_table_min_max_df')
            ) AS tab
        ON a.shop_id = tab.pos_store_id
        AND a.material_code = tab.material_code
    ) AS a 
    LEFT JOIN 
        replace_material b  
    ON  a.material_replace_code = b.material_replace_code
)
,wlj_gdf AS (
    SELECT a.shop_id
        ,a.material_code
        ,SUM(re_top_table2) AS re_top_table2 --物料集高峰
        ,SUM(re_low_table2) AS re_low_table2 --物料集低峰
        ,SUM(one_table_use) AS re_table_use
    FROM re_mat AS a
    GROUP BY a.shop_id
        ,a.material_code
)
INSERT OVERWRITE TABLE argo_2.dwd_small_start_inventory_wlj_df PARTITION(ds='${today}')
SELECT a.shop_id    
      ,a.shop_name    
      ,a.material_code
      ,NVL(d_gdf.top_table2,d_gdf.low_table2) --单物料高峰
      ,NVL(d_gdf.low_table2,d_gdf.top_table2) --单物料低峰
      ,NVL(NVL(wlj_gdf.re_top_table2,wlj_gdf.re_low_table2),NVL(d_gdf.top_table2,d_gdf.low_table2)) --物料集高峰
      ,NVL(NVL(wlj_gdf.re_low_table2,wlj_gdf.re_top_table2),NVL(d_gdf.low_table2,d_gdf.top_table2)) --物料集低峰
      ,d_gdf.one_table_use
      ,IF(NVL(wlj_gdf.re_table_use,0)<=0 OR NVL(wlj_gdf.re_table_use,0) < d_gdf.one_table_use,d_gdf.one_table_use,wlj_gdf.re_table_use) AS re_table_use
FROM inv AS a
LEFT JOIN d_gdf
       ON d_gdf.shop_id = a.shop_id
      AND d_gdf.material_code = a.material_code
LEFT JOIN wlj_gdf
       ON wlj_gdf.shop_id = a.shop_id
      AND wlj_gdf.material_code = a.material_code 
;



-----------------------------------------------------------------------------------------------------------------------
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
,x_n AS (
    SELECT a.ts_store_code AS store_code
        ,a.forecast_date AS data_time
        ,a.type AS busi_type
        ,a.forecast_turnover AS income_tax
        ,b.income_tax_all
    FROM alg_prd.dwd_algo_takeout_forecast_di AS a
    LEFT JOIN (SELECT ts_store_code,forecast_date,SUM(forecast_turnover) AS income_tax_all
            FROM alg_prd.dwd_algo_takeout_forecast_di
            WHERE ds = MAX_PT('alg_prd.dwd_algo_takeout_forecast_di') 
            GROUP BY ts_store_code,forecast_date
                ) AS b
    ON a.ts_store_code = b.ts_store_code
    AND a.forecast_date = b.forecast_date
    WHERE ds = MAX_PT('alg_prd.dwd_algo_takeout_forecast_di')
      AND a.forecast_date >= '${today}'
)
,dt_q AS (    --营销日历数据
SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS data_time
FROM argo_2.ads_alg_ieos_marketing_calendar_df AS c
WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
  AND REPLACE(SUBSTR(use_date,1,10),'-','') >= '${bizdate_30}'
  AND REPLACE(SUBSTR(use_date,1,10),'-','') <= '${today_14}'
)
,dt_q_low AS (  --营业额
    SELECT dt_q.data_time
          ,nvl(l.store_code,n.store_code) AS store_code
          ,nvl(l.busi_type,n.busi_type) AS busi_type
          ,nvl(l.income_tax,n.income_tax)/1000 AS income_tax
          ,nvl(l.income_tax_all,n.income_tax_all)/1000 AS income_tax_all
    FROM dt_q
    LEFT JOIN argo_2.ads_trd_krywm_store_bill_df AS l 
    ON dt_q.data_time = l.data_time
    AND l.ds = MAX_PT('argo_2.ads_trd_krywm_store_bill_df')
    LEFT JOIN x_n AS n
    ON dt_q.data_time = n.data_time
    WHERE NVL(nvl(l.store_code,n.store_code),'-') NOT IN ('#N/A','0','-')
)
,dt_q_new AS (    
SELECT dt_q.data_time
      ,dt_q.store_code
      ,l1.income_tax AS income_tax_xfc
      ,l2.income_tax AS income_tax_dhg
      ,l3.income_tax AS income_tax_bf
      ,dt_q.income_tax_all
FROM (SELECT data_time,store_code,income_tax_all FROM dt_q_low GROUP BY data_time,store_code,income_tax_all) AS dt_q
LEFT JOIN dt_q_low AS l1
  ON dt_q.data_time = l1.data_time
 AND dt_q.store_code = l1.store_code
 AND l1.busi_type = '下饭菜'
LEFT JOIN dt_q_low AS l2
  ON dt_q.data_time = l2.data_time
 AND dt_q.store_code = l2.store_code
 AND l2.busi_type = '大火锅'
LEFT JOIN dt_q_low AS l3
  ON dt_q.data_time = l3.data_time
 AND dt_q.store_code = l3.store_code
 AND l3.busi_type = '拌饭' 
)
,bhts AS ( --获取门店的备货天数
     SELECT pos_store_id
          ,material_code
          ,GET_JSON_OBJECT(order_date, '$[0]') AS start_date
          ,NVL(GET_JSON_OBJECT(order_date, '$[1]'),'99999999') AS end_start
          ,NVL(DATEDIFF(
              TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'), 'yyyymmdd'),
              TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),
              'dd'
          ),90) AS day_diff
    FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
    WHERE SUBSTR(ds,1,8) = '${today}'
    AND ds LIKE '%10'
    AND GET_JSON_OBJECT(order_date, '$[0]') = '${today}'
)
,zt_b_7 AS (
    SELECT shopid AS shop_id
          ,material_code 
          ,SUM(onthewaynum) AS onthewaynum --实发数量
          --,onthewayunitcode --基本单位编码
      FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
      WHERE ds = '${today}'
      AND hh = 8
      AND REPLACE(SUBSTR(onthewaydate,1,10),'-','') < '${today}'
      AND REPLACE(SUBSTR(onthewaydate,1,10),'-','') >= '${bizdate_7}'
    GROUP BY shopid
          ,material_code 
)
,zt_b_7_ds AS ( --在途分日
    SELECT shopid AS shop_id
          ,material_code 
          ,REPLACE(SUBSTR(onthewaydate,1,10),'-','') AS ds
          ,SUM(onthewaynum) AS onthewaynum --实发数量
          --,onthewayunitcode --基本单位编码
      FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
      WHERE ds = '${today}'
      AND hh = 8
      AND REPLACE(SUBSTR(onthewaydate,1,10),'-','') < '${today}'
      AND REPLACE(SUBSTR(onthewaydate,1,10),'-','') >= '${bizdate_7}'
    GROUP BY shopid
          ,material_code 
          ,REPLACE(SUBSTR(onthewaydate,1,10),'-','')
)
,qckc AS ( --期初库存 --期间使用量=期初+期间收货-期末
    SELECT a.shop_id,a.shop_name,a.material_code
        ,change_amount
        ,new_amount AS new_amount_old
        ,new_amount AS new_amount_new
        ,'期初库存' AS change_type
        ,busi_date AS change_time_old
        ,busi_date AS change_time_new
        ,change_time AS change_time_old_mx
        ,change_time AS change_time_new_mx
        ,material_unit_code
    FROM argo_2.dwd_chain_scm_material_record_df AS a
    WHERE ds = '${bizdate}'
        AND change_time = change_time_old2
        AND change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
    UNION
    SELECT a.shop_id,a.shop_name,a.material_code
        ,change_amount
        ,new_amount AS new_amount_old
        ,new_amount AS new_amount_new
        ,'期末库存' AS change_type
        ,busi_date AS change_time_old
        ,busi_date AS change_time_new
        ,change_time AS change_time_old_mx
        ,change_time AS change_time_new_mx
        ,material_unit_code
    FROM argo_2.dwd_chain_scm_material_record_df AS a
    WHERE ds = '${bizdate}'
        AND change_time = NVL(a.change_time_old1,GETDATE())
        AND change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
    UNION

    SELECT a.shop_id,a.shop_name,a.material_code
        ,SUM(change_amount) AS change_amount
        ,MAX(IF(rn_old = 1,old_amount,0)) AS new_amount_old
        ,MAX(IF(rn_new = 1,new_amount,0)) AS new_amount_new
        ,'期间收货' AS change_type
        ,MIN(busi_date) AS change_time_old
        ,MAX(busi_date) AS change_time_new
        ,MIN(change_time) AS change_time_old_mx
        ,MAX(change_time) AS change_time_new_mx
        ,material_unit_code
    FROM (
        SELECT a.shop_id,a.shop_name,a.material_code
            ,a.change_amount
            ,a.new_amount
            ,a.old_amount
            ,a.busi_date
            ,material_unit_code
            ,a.change_time_old1
            ,a.change_time
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date DESC) AS rn_new
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date ASC) AS rn_old
        FROM argo_2.dwd_chain_scm_material_record_df AS a
        WHERE ds = '${bizdate}'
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
            AND a.change_time >= NVL(a.change_time_old2,TO_DATE('${bizdate_30}', 'yyyymmdd')) --最近第二次盘点，无最近第二次盘点按照最远时间计算
            AND a.change_time <= NVL(a.change_time_old1,GETDATE()) --有最近盘点时间用最近盘点时间，无最近盘点时间用计算日替换
    ) AS a
    GROUP BY a.shop_id,a.shop_name,a.material_code
      ,material_unit_code

    UNION
    SELECT a.shop_id,a.shop_name,a.material_code
        ,SUM(change_amount) AS change_amount
        ,MAX(IF(rn_old = 1,old_amount,0)) AS new_amount_old
        ,MAX(IF(rn_new = 1,new_amount,0)) AS new_amount_new
        ,'最近盘点至今收货' AS change_type
        ,MIN(busi_date) AS change_time_old
        ,MAX(busi_date) AS change_time_new
        ,MIN(change_time) AS change_time_old_mx
        ,MAX(change_time) AS change_time_new_mx
        ,material_unit_code
    FROM (
        SELECT a.shop_id,a.shop_name,a.material_code
            ,a.change_amount
            ,a.new_amount
            ,a.old_amount
            ,a.busi_date
            ,a.change_time
            ,material_unit_code
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date DESC) AS rn_new
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date ASC) AS rn_old
        FROM argo_2.dwd_chain_scm_material_record_df AS a
        WHERE ds = '${bizdate}'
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
            AND a.change_time >NVL(a.change_time_old1,GETDATE()) --有最近盘点时间用最近盘点时间，无最近盘点时间用计算日替换
            AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd') --需要限制小于当前计算日
    ) AS a
    GROUP BY a.shop_id,a.shop_name,a.material_code
        ,material_unit_code
)
,qc_1 AS (
    SELECT shop_id 
        ,material_code
        ,change_time_old
        ,new_amount_old
        ,change_time_old_mx
    FROM qckc
    WHERE change_type = '期初库存'
)
,qc AS (
    SELECT shop_id 
        ,material_code
        ,change_time_old
        ,new_amount_old
        ,change_time_old_mx
    FROM qckc
    WHERE change_type = '期间收货'
        AND NOT EXISTS(
            SELECT 1 
            FROM qc_1
            WHERE qc_1.shop_id = qckc.shop_id
            AND qc_1.material_code = qckc.material_code
        )
    UNION
    SELECT shop_id 
        ,material_code
        ,change_time_old
        ,new_amount_old
        ,change_time_old_mx
    FROM qc_1
)
,qm_1 AS (
    SELECT shop_id 
        ,material_code
        ,change_time_new
        ,new_amount_new
        ,change_time_new_mx
    FROM qckc
    WHERE change_type = '期末库存'
)
,qm AS (
    SELECT shop_id 
        ,material_code
        ,change_time_new
        ,new_amount_new
        ,change_time_new_mx
    FROM qckc
    WHERE change_type = '期间收货'
    AND NOT EXISTS(
        SELECT 1 
        FROM qm_1
        WHERE qm_1.shop_id = qckc.shop_id
          AND qm_1.material_code = qckc.material_code
    )
    UNION
    SELECT shop_id 
        ,material_code
        ,change_time_new
        ,new_amount_new
        ,change_time_new_mx
    FROM qm_1
)
,qckc_2 AS (
    SELECT a.shop_id
        ,a.shop_name    
        ,a.material_code
        ,material_unit_code
      ,MAX(qc.new_amount_old) 
           AS old_amount  --期初库存
      ,MAX(NVL(qc.new_amount_old,0)) + 
       SUM(IF(change_type = '期间收货',change_amount,0))
       - MAX(NVL(qm.new_amount_new,0))
       AS change_amount  --期间使用量
        ,SUM(IF(change_type = '最近盘点至今收货',change_amount,0)) AS so_far_amount  --最近盘点至今收货
        ,MAX(IF(qm.new_amount_new < 0,0,qm.new_amount_new)) AS new_amount --期末库存
        ,MIN(qc.change_time_old) AS change_time_old  --期初日期
        ,MAX(qm.change_time_new) AS change_time_new  --期末日期
        ,MIN(qc.change_time_old_mx) AS change_time_old_mx  --期初日期_明细粒度
        ,MAX(qm.change_time_new_mx) AS change_time_new_mx  --期末日期_明细粒度
    FROM qckc AS a
    LEFT JOIN qc
        ON a.shop_id = qc.shop_id
        AND a.material_code = qc.material_code
    LEFT JOIN qm
        ON a.shop_id = qm.shop_id
        AND a.material_code = qm.material_code
    GROUP BY a.shop_id
        ,a.shop_name    
        ,a.material_code
        ,material_unit_code
)
,fn_d AS (
    SELECT q.shop_id AS pos_store_id
        ,q.material_code
        ,IF(
            SUBSTR(MAX_PT('argo_2.ads_algo_strategy_final_date_df'),1,8) = '${today}',
            NVL(a.final_date,'${today+2}'),
            IF(
                a.final_date IS NULL,
                '${today+2}',
                TO_CHAR(DATEADD(TO_DATE(a.final_date, 'yyyymmdd'), 1, 'dd'), 'yyyymmdd')
                )
        ) AS final_date
        ,IF(
            SUBSTR(MAX_PT('argo_2.ads_algo_strategy_final_date_df'),1,8) = '${today}',
            TO_CHAR(DATEADD(TO_DATE(NVL(a.final_date,'${today+2}'), 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'),
            IF(
                a.final_date IS NULL,
                '${today+1}',
                a.final_date
                )
        ) AS final_date_old
    FROM qckc_2 AS q
    LEFT JOIN argo_2.ads_algo_strategy_final_date_df as a
        ON q.shop_id = a.pos_store_id
        AND q.material_code = a.material_code
        AND a.ds = MAX_PT('argo_2.ads_algo_strategy_final_date_df')
)
,new_old_store as (
    select store_code,store_old_code,pos_store_id
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)
,for_tb AS (
    SELECT COALESCE(b.store_code,b1.store_code) as store_code
        ,COALESCE(b.pos_store_id,b1.pos_store_id) as pos_store_id
        ,a.ds
        ,SUM(forecast_qty) AS forecast_qty
        ,SUM(real_qty) AS real_qty
    FROM alg_prd.ads_forecast_table_evaluation_di AS a 
    left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b
      ON a.store_code = b.store_code
     AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    left join argo_2.ads_algo_gyl_base_organization_day_df b1
    on a.store_code = b1.store_old_code
    and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    WHERE a.ds >= '${bizdate_30}'
    AND a.model = 'final'
    and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
    GROUP BY COALESCE(b.store_code,b1.store_code),COALESCE(b.pos_store_id,b1.pos_store_id),a.ds
    UNION ALL
    SELECT a.store_code
        ,a.pos_store_id
        ,a.forecast_date AS ds
        ,a.forecast_qty
        ,b.table_num AS real_qty
    FROM (
            SELECT store_code,shop_id,pos_store_id,forecast_date,sum(forecast_qty) as forecast_qty
            FROM argo_2.dwd_algo_table_forecast_day_di
            WHERE ds = '${bizdate}'
            group by store_code,shop_id,pos_store_id,forecast_date
            UNION 
            SELECT store_code,shop_id,pos_store_id,forecast_date,sum(forecast_qty) as forecast_qty
            FROM argo_2.dwd_algo_table_forecast_day_di
            WHERE ds < '${bizdate}'
            AND ds >= '${bizdate_30}'
            AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
            group by store_code,shop_id,pos_store_id,forecast_date
        ) AS a
    LEFT JOIN uds.ads_trd_yqkr_daily_report_di AS b
      ON a.shop_id = b.shop_id
     AND a.forecast_date = b.ds 
     AND b.ds >= '${bizdate_30}'
)
,table_old_l AS (
SELECT a.pos_store_id AS shop_id,a.ds
    ,forecast_qty
    ,real_qty
    ,dt_q_new.income_tax_xfc --下饭菜
    ,dt_q_new.income_tax_dhg --大火锅
    ,dt_q_new.income_tax_bf  --拌饭
    ,dt_q_new.income_tax_all --外卖总营业额
    ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END AS date_attribute
FROM for_tb AS a 
JOIN argo_2.ads_alg_ieos_marketing_calendar_df AS c
ON REPLACE(SUBSTR(use_date,1,10),'-','') = a.ds
AND c.ds = '${bizdate}'
LEFT JOIN dt_q_new
  ON dt_q_new.store_code = a.store_code
  AND dt_q_new.data_time = a.ds
GROUP BY a.store_code,a.pos_store_id,a.ds
        ,forecast_qty
        ,real_qty
        ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END
    ,dt_q_new.income_tax_xfc --下饭菜
    ,dt_q_new.income_tax_dhg --大火锅
    ,dt_q_new.income_tax_bf  --拌饭
    ,dt_q_new.income_tax_all --外卖总营业额
        )
,table_old AS (
SELECT a.pos_store_id AS shop_id
      ,a.store_code
      ,a.material_code
      ,b.ds
      ,a.category_level2
      ,if(c.category_level2 = '桌均',IF(NVL(b.real_qty,0)<=0,b.forecast_qty,b.real_qty),
            if(c.category_level2 like '%下饭菜%',income_tax_xfc,0) + 
            if(c.category_level2 like '%大火锅%',income_tax_dhg,0) +
            if(c.category_level2 like '%拌饭%',income_tax_bf,0) +
            if(c.category_level2 like '%外卖总营业额%',income_tax_all,0)
        ) AS real_qty
    --   ,CASE 
    --     WHEN category_level2 = '下饭菜' THEN income_tax_xfc
    --     WHEN category_level2 = '大火锅' THEN income_tax_dhg
    --     WHEN category_level2 = '拌饭' THEN income_tax_bf
    --     WHEN category_level2 = '外卖总营业额' THEN income_tax_all
    --     ELSE IF(NVL(b.real_qty,0)<=0,b.forecast_qty,b.real_qty) 
    --    END AS real_qty
      ,b.date_attribute
FROM argo_2.dwd_jxc_consumables_strategy_deal_df AS a
JOIN table_old_l AS b
  ON a.pos_store_id = b.shop_id
join argo_2.dwd_mid_jxc_consumables_strategy_deal_df c
on a.pos_store_id = c.pos_store_id
and a.material_code = c.material_code
and c.ds = max_pt('argo_2.dwd_mid_jxc_consumables_strategy_deal_df')
WHERE a.ds = MAX_PT('argo_2.dwd_jxc_consumables_strategy_deal_df')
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
)
---------------以下---------------------------------
,table_1 AS (--期间营业总桌数
    SELECT a.shop_id    
        ,a.shop_name    
        ,a.material_code
        ,NVL(b.category_level2,'桌均') AS category_level2
        ,SUM(b.real_qty) AS real_qty  
        ,SUM(IF(b.date_attribute IN (1,3),b.real_qty,0)) AS top_table --高峰桌数
        ,SUM(IF(b.date_attribute = 2,b.real_qty,0)) AS low_table --低峰桌数
        ,COUNT(DISTINCT IF(b.date_attribute IN (1,3),b.ds,NULL)) AS top_day --高峰天数
        ,COUNT(DISTINCT IF(b.date_attribute = 2,b.ds,NULL)) AS low_day --低峰天数
        ,ROUND(SUM(IF(b.date_attribute IN (1,3),b.real_qty,0))/COUNT(DISTINCT IF(b.date_attribute IN (1,3),b.ds,NULL)),2) AS top_avg_table --高峰桌均
        ,ROUND(SUM(IF(b.date_attribute = 2,b.real_qty,0))/COUNT(DISTINCT IF(b.date_attribute = 2,b.ds,NULL))) AS low_avg_table --低峰桌均
    FROM qckc_2 AS a
    JOIN tb_wm_old AS b
    ON a.shop_id = b.shop_id
    AND a.material_code = b.material_code
    --AND b.ds >  a.change_time_old
    --AND b.ds <= a.change_time_new 
    AND b.create_time > a.change_time_old_mx
    AND b.create_time < a.change_time_new_mx
    GROUP BY a.shop_id
        ,a.shop_name    
        ,a.material_code
      ,NVL(b.category_level2,'桌均')
)
,table_2 AS (--最近盘点至今营业桌数（不含计算日当日）
    SELECT a.shop_id    
        ,a.shop_name    
        ,a.material_code
      --,SUM(c.real_qty) AS so_far_real_qty
      ,SUM(c.real_qty) AS so_far_real_qty
FROM qckc_2 AS a
JOIN tb_wm_old AS c
  ON a.shop_id = c.shop_id
AND a.material_code = c.material_code
    --AND c.ds >= a.change_time_new
    AND c.ds <= '${bizdate}'
    AND c.create_time > a.change_time_new_mx
    GROUP BY a.shop_id
        ,a.shop_name    
        ,a.material_code
)
---------------以上---------------------------------
,table_3 AS (--计算日至备货天数营业桌数（不含计算日当日）
    SELECT a.shop_id    
        ,a.shop_name    
        ,a.material_code
      ,SUM(f.real_qty) AS t_bhts_qty
        ,NVL(bhts.start_date,'${today}') AS start_date  --备货开始日期
        ,NVL(bhts.day_diff,1) AS day_diff   --备货天数
    FROM qckc_2 AS a
    LEFT JOIN bhts
        ON a.shop_id = bhts.pos_store_id
        AND a.material_code = bhts.material_code
    LEFT JOIN fn_d
        ON a.shop_id = fn_d.pos_store_id
        AND a.material_code = fn_d.material_code
    JOIN table_old AS f
    ON a.shop_id = f.shop_id
  AND a.material_code = f.material_code
    WHERE f.ds > '${today}'
    AND f.ds <= fn_d.final_date_old --实际可用日前一天
    GROUP BY a.shop_id
        ,a.shop_name    
        ,a.material_code
        ,bhts.start_date  --备货开始日期
        ,bhts.day_diff   --备货天数
)
,table_4 AS (--销售日至实际可用日营业桌数
SELECT a.shop_id    
      ,a.shop_name    
      ,a.material_code
      ,SUM(f.real_qty) AS t_final_qty
      ,fn_d.final_date  --实际可用日
      ,NVL(bhts.day_diff,1) AS day_diff   --备货天数
FROM qckc_2 AS a
LEFT JOIN bhts
       ON a.shop_id = bhts.pos_store_id
      AND a.material_code = bhts.material_code
LEFT JOIN fn_d
       ON a.shop_id = fn_d.pos_store_id
      AND a.material_code = fn_d.material_code
JOIN table_old AS f
  ON a.shop_id = f.shop_id
AND a.material_code = f.material_code
WHERE f.ds >= fn_d.final_date
AND f.ds < TO_CHAR(DATEADD(TO_DATE(fn_d.final_date,'yyyymmdd'),NVL(bhts.day_diff,1),'dd'),'yyyymmdd')
GROUP BY a.shop_id
      ,a.shop_name    
      ,a.material_code
      ,fn_d.final_date  --实际可用日
      ,bhts.day_diff   --备货天数
)
,zt AS (
    SELECT shopid AS shop_id
          ,material_code 
          ,SUM(IF(REPLACE(SUBSTR(onthewaydate,1,10),'-','') = '${today}',onthewaynum,0)) AS onthewaynum --实发数量
          ,SUM(IF(REPLACE(SUBSTR(onthewaydate,1,10),'-','') > '${today}',onthewaynum,0)) AS onthewaynum_new --实发数量未来
          --,onthewayunitcode --基本单位编码
    FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
    WHERE ds = '${today}'
    AND hh = 8
    AND REPLACE(SUBSTR(onthewaydate,1,10),'-','') >= '${today}'
    GROUP BY shopid
          ,material_code 
)
,s_type AS (
    SELECT parent_category_name,material_code 
    FROM udi.ods_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
    GROUP BY parent_category_name,material_code
)
,safe_day AS (
    SELECT material_code,MAX(NVL(safe_day,0)) AS safe_day
    FROM argo_2.dwd_jxc_store_material_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
    group by material_code 
)
,tb AS (    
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
        row_number() OVER (PARTITION BY shop_id, material_code ORDER BY change_time DESC) AS rn_desc,
        row_number() OVER (PARTITION BY shop_id, material_code ORDER BY change_time ASC) AS rn_asc,
        IF(row_number() OVER (PARTITION BY shop_id, material_code ORDER BY change_time DESC)
            = row_number() OVER (PARTITION BY shop_id, material_code ORDER BY change_time ASC)
            ,'消耗品策略(仅1次开货记录)'
            ,lg
        )lg
    FROM argo_2.dwd_chain_scm_material_record_not_inventory_df
    WHERE ds = '${bizdate}'
    AND type = 'all'
)
,bhts_l AS ( --获取门店的备货天数
     SELECT pos_store_id
        ,material_code
        ,GET_JSON_OBJECT(order_date, '$[0]') AS start_date
        ,NVL(GET_JSON_OBJECT(order_date, '$[1]'),'99999999') AS end_start
        ,MAX(NVL(DATEDIFF(
            TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'), 'yyyymmdd'),
            TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),
            'dd'
        ),90)) AS day_diff
    FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
    WHERE SUBSTR(ds,1,8) >= '${bizdate_30}'
    AND ds LIKE '%10'
    AND GET_JSON_OBJECT(order_date, '$[0]') = SUBSTR(ds,1,8)
    GROUP BY pos_store_id
        ,material_code
        ,GET_JSON_OBJECT(order_date, '$[0]')
        ,NVL(GET_JSON_OBJECT(order_date, '$[1]'),'99999999')
)
,dh AS (
    SELECT
        shop_id,
        shop_name,
        material_code,
        SUM(change_amount) AS change_amount, --开货量
        MIN(busi_date) AS busi_date_st, --起始业务日期
        MAX(busi_date) AS busi_date_en,  --销售业务日期
        MAX(lg) AS lg
    FROM tb 
    group by shop_id,
        shop_name,
        material_code
)
,xsqz AS (
    SELECT
        dh.shop_id,
        dh.shop_name,
        dh.material_code,
        dh.change_amount, --开货量
        lg,
        TO_CHAR(DATEADD(TO_DATE(dh.busi_date_st,'yyyymmdd'),2,'dd'),'yyyymmdd') AS busi_date_old, --起始业务日期
        TO_CHAR(DATEADD(TO_DATE(dh.busi_date_en,'yyyymmdd'),1 + NVL(bhts.day_diff,1),'dd'),'yyyymmdd') AS busi_date_new  --销售业务日期 
    FROM dh
    LEFT JOIN bhts_l bhts
        ON dh.shop_id = bhts.pos_store_id
        AND dh.material_code = bhts.material_code
        AND dh.busi_date_en = bhts.start_date
)
,dz AS (
    SELECT
        xsqz.shop_id,
        xsqz.shop_name,
        xsqz.material_code,
        xsqz.change_amount/SUM(table_old.real_qty) one_table_use, --开货量
        xsqz.change_amount,
        SUM(table_old.real_qty), --开货量
        xsqz.busi_date_old, --起始业务日期
        xsqz.busi_date_new,  --销售业务日期 
        MAX(lg) AS lg 
    FROM xsqz
    LEFT JOIN table_old
        ON xsqz.shop_id = table_old.shop_id
        AND xsqz.material_code = table_old.material_code
        AND  table_old.ds >= xsqz.busi_date_old
        AND  table_old.ds <= xsqz.busi_date_new
    GROUP BY xsqz.shop_id,
        xsqz.shop_name,
        xsqz.material_code,
        xsqz.change_amount, --开货量
        xsqz.busi_date_old, --起始业务日期
        xsqz.busi_date_new  --销售业务日期 
)
,good_ds AS ( --最近盘点至今收货分日
    SELECT a.shop_id,a.shop_name,a.material_code
        ,SUM(change_amount) AS change_amount
        ,'最近盘点至今收货' AS change_type
        ,busi_date
        ,material_unit_code
    FROM (
        SELECT a.shop_id,a.shop_name,a.material_code
            ,a.change_amount
            ,a.new_amount
            ,a.old_amount
            ,a.busi_date
            ,a.change_time
            ,material_unit_code
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date DESC) AS rn_new
            ,row_number() OVER (PARTITION BY a.shop_id,a.shop_name,a.material_code ORDER BY busi_date ASC) AS rn_old
        FROM argo_2.dwd_chain_scm_material_record_df AS a
        WHERE ds = '${bizdate}'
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
            AND a.change_time >NVL(a.change_time_old1,GETDATE()) --有最近盘点时间用最近盘点时间，无最近盘点时间用计算日替换
            AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd') --需要限制小于当前计算日
    ) AS a
    GROUP BY a.shop_id,a.shop_name,a.material_code
        ,material_unit_code
        ,busi_date
)
,one_xh AS (
    SELECT a.material_code
      ,AVG(a.one_table_use) AS one_table_use
      ,a.busi_type
      ,st.city_name
    FROM argo_2.dwd_consume_material_change_df AS a
    JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st
      ON a.shop_id = st.pos_store_id
     AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    WHERE a.one_table_use > 0
      AND a.ds = MAX_PT('argo_2.dwd_consume_material_change_df')
GROUP BY a.material_code
      ,a.busi_type
      ,st.city_name
)
,wlj_one AS (
    SELECT shop_id
          ,material_code
          ,one_table_use
    FROM argo_2.dwd_consume_material_change_df
    WHERE ds = MAX_PT('argo_2.dwd_consume_material_change_df')
)
,p_tb_lov AS (    --求期间总桌数 高低峰桌数 桌均
    SELECT a.shop_id    
        ,a.shop_name    
        ,s_type.parent_category_name
        ,a.material_code
        ,material_unit_code
        ,a.old_amount --期初库存
        ,a.change_amount  --期间使用量
        ,(NVL(a.so_far_amount,0) + NVL(zt_b_7.onthewaynum,0) ) AS so_far_amount  --最近盘点至今收货数量
        ,c.so_far_real_qty  --最近盘点至今营业桌数（不含计算日当日）
        --,IF(ROUND(c.so_far_real_qty * (NVL(a.old_amount,0) + NVL(a.change_amount,0) - NVL(a.new_amount,0)) / b.real_qty,6)<0,0
        --   ,ROUND(c.so_far_real_qty * (NVL(a.old_amount,0) + NVL(a.change_amount,0) - NVL(a.new_amount,0)) / b.real_qty,6))
        ,IF(ROUND(c.so_far_real_qty * (NVL(a.change_amount,0)) / b.real_qty,6)<0,0
            ,ROUND(c.so_far_real_qty * (NVL(a.change_amount,0)) / b.real_qty,6))
            AS so_far_material_amount  --最近盘点至今物料消耗量
      ,d.real_qty AS t_day_qty  --计算日营业桌数
        ,f.t_bhts_qty  --计算日至备货天数营业桌数（不含计算日当日）
        ,t4.t_final_qty  --销售日至实际可用日营业桌数
        ,a.new_amount --期末库存
        ,a.change_time_old  --期初日期
        ,a.change_time_new  --期末日期
        ,b.real_qty  --期间营业总桌数
        ,b.top_table --高峰桌数
        ,b.low_table --低峰桌数
        ,b.top_day --高峰天数
        ,b.low_day --低峰天数      
        ,IF(
            lg IN ('消耗品策略(无盘点记录)','消耗品策略(最近盘差为0)','消耗品策略(仅1次开货记录)')
            OR wlj_one.one_table_use = 0
            OR IF(NVL(dz.one_table_use,0)<=0
                ,wlj_one.one_table_use
                ,dz.one_table_use) = 0
            ,one_xh.one_table_use
            ,IF(wlj_one.one_table_use > 0 ,wlj_one.one_table_use, --尧哥新增加单桌使用量逻辑
                IF(NVL(dz.one_table_use,0)<=0
                    ,wlj_one.one_table_use
                    ,dz.one_table_use)
                )
        )
         AS one_table_use  --单桌使用量
        ,b.top_avg_table --高峰桌均
        ,b.low_avg_table --低峰桌均
        ,f.start_date  --备货开始日期
        ,f.day_diff   --备货天数
        ,IF(NVL(zt.onthewaynum,0)<=0,0,zt.onthewaynum) AS onthewaynum  --在途库存
        ,IF(NVL(zt.onthewaynum_new,0)<=0,0,zt.onthewaynum_new) AS onthewaynum_new  --在途库存未来
        ,safe_day.safe_day  --保质期
        ,b.category_level2
        ,lg
    FROM qckc_2 AS a
    LEFT JOIN table_1 AS b
    ON a.shop_id = b.shop_id
    AND a.material_code = b.material_code
    LEFT JOIN table_2 AS c
    ON a.shop_id = c.shop_id
    AND a.material_code = c.material_code
    LEFT JOIN table_old AS d
    ON a.shop_id = d.shop_id
    AND a.material_code = d.material_code
    AND d.ds = '${today}'
    LEFT JOIN table_3 AS f
    ON a.shop_id = f.shop_id
    AND a.material_code = f.material_code
    LEFT JOIN table_4 AS t4
    ON a.shop_id = t4.shop_id
    AND a.material_code = t4.material_code
    LEFT JOIN zt
    ON a.shop_id = zt.shop_id
    AND a.material_code = zt.material_code
    LEFT JOIN s_type
    ON a.material_code = s_type.material_code
    LEFT JOIN safe_day
    ON a.material_code = safe_day.material_code
    LEFT JOIN zt_b_7
    ON a.shop_id = zt_b_7.shop_id
    AND a.material_code = zt_b_7.material_code 
    LEFT JOIN dz
    ON a.shop_id = dz.shop_id
    AND a.material_code = dz.material_code
    LEFT JOIN wlj_one
    ON a.shop_id = wlj_one.shop_id
    AND a.material_code = wlj_one.material_code
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st
      ON a.shop_id = st.pos_store_id
     AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    LEFT JOIN one_xh
           ON a.material_code = one_xh.material_code
          AND b.category_level2 = one_xh.busi_type --物料路由
          AND st.city_name = one_xh.city_name --城市
)
,inv AS (
    SELECT a.shop_id    
      ,a.shop_name    
      ,a.parent_category_name
      ,a.material_code
      ,material_unit_code
      ,a.old_amount --期初库存
      ,a.change_amount  --期间使用量
      ,a.so_far_amount  --最近盘点至今收货数量 盘点后收货
      ,a.so_far_real_qty  --最近盘点至今营业桌数（不含计算日当日） 盘点后桌数
      ,a.so_far_material_amount  --最近盘点至今物料消耗量
      ,a.new_amount --期末库存 最新盘点库存
      ,a.change_time_old  --期初日期
      ,a.change_time_new  --期末日期
      ,a.t_day_qty  --T日预测桌数
      ,a.t_bhts_qty  --计算日至备货天数营业桌数（不含计算日当日） 
      ,a.t_final_qty
      ,a.real_qty  --期间营业总桌数
      ,a.top_table --高峰桌数
      ,a.low_table --低峰桌数
      ,a.top_day --高峰天数
      ,a.low_day --低峰天数
      ,a.top_avg_table --高峰桌均
      ,a.low_avg_table --低峰桌均
      ,a.one_table_use  --单桌使用量
      ,a.start_date  --备货开始日期
      ,a.day_diff   --备货天数
      ,a.onthewaynum --实时在途
      ,a.safe_day   --保质期
      --计算日理论库存=最新盘点库存+盘点后收货-盘点后桌数*桌使用量
      ,calc.theory_stock AS calc_inventory  --计算日理论库存      
      ,calc.theory_stock_without_ontheway AS calc_inventory_out  --计算日理论库存不含在途      
      ----销售日理论库存=计算日理论库存+实时在途-T日预测桌数*桌使用量-T+1日预测桌数*桌使用量(早载单或者在途为多日的则再继续加在途减预测使用量) 
      ,IF( --IF（if (if(计算日理论库存<0,0)-T日预测桌数*桌使用量<0,0)+今日在途-T+1日预测桌数*桌使用量<0,0)（减至实际可用日-1日为止）
        IF( --if (if(计算日理论库存<0,0)-T日预测桌数*桌使用量<0,0)
            NVL(calc.theory_stock,0) --   计算日理论库存
            - NVL((a.t_day_qty*a.one_table_use),0) --T日预测桌数
            <0,0
            ,NVL(calc.theory_stock,0) --   计算日理论库存
            - NVL((a.t_day_qty*a.one_table_use),0) --T日预测桌数
            )
       +  NVL(a.onthewaynum,0)  --实时在途 今日
       - NVL((a.t_bhts_qty*a.one_table_use),0)
       <0,0
       ,IF( --if (if(计算日理论库存<0,0)-T日预测桌数*桌使用量<0,0)
            NVL(calc.theory_stock,0) --   计算日理论库存
            - NVL((a.t_day_qty*a.one_table_use),0) --T日预测桌数
            <0,0
            ,NVL(calc.theory_stock,0) --   计算日理论库存
            - NVL((a.t_day_qty*a.one_table_use),0) --T日预测桌数
            )
       +  NVL(a.onthewaynum,0)  --实时在途 今日
       - NVL((a.t_bhts_qty*a.one_table_use),0)
      )
       + NVL(onthewaynum_new,0)  --在途库存未来
       AS sales_inventory  --销售日理论库存
       --基础目标库存：销售日预测桌数*桌使用量(备货天数多日则进行累加)
      ,NVL(a.t_final_qty*a.one_table_use,0) AS found_inventory
       --最终目标库存 保鲜果蔬备货天数+1天，保鲜果蔬备货天数+0.2天 按照保质期的时间去给加量分解（保鲜果蔬）
      ,CASE 
            WHEN a.parent_category_name NOT IN ('保鲜','果蔬') THEN NVL(a.t_final_qty*a.one_table_use,0)/a.day_diff*(a.day_diff+1)
            WHEN a.parent_category_name IN ('保鲜','果蔬') AND a.safe_day = 1 THEN NVL(a.t_final_qty*a.one_table_use,0)/a.day_diff*(a.day_diff*0.9)
            WHEN a.parent_category_name IN ('保鲜','果蔬') AND a.safe_day = 2 THEN NVL(a.t_final_qty*a.one_table_use,0)/a.day_diff*(a.day_diff*1)
            WHEN a.parent_category_name IN ('保鲜','果蔬') AND a.safe_day = 3 THEN NVL(a.t_final_qty*a.one_table_use,0)/a.day_diff*(a.day_diff*1.5)
            WHEN a.parent_category_name IN ('保鲜','果蔬') AND a.safe_day IN (4,5) THEN NVL(a.t_final_qty*a.one_table_use,0)/a.day_diff*(a.day_diff*1.8)
            WHEN a.parent_category_name IN ('保鲜','果蔬') AND (a.safe_day > 5 OR a.safe_day = 0)  THEN NVL(a.t_final_qty*a.one_table_use,0)/a.day_diff*(a.day_diff*2)
        END 
        AS final_inventory
      --理论消耗
      ,NVL((a.t_day_qty*a.one_table_use),0) AS theory_consume
      ,a.category_level2
      ,lg
    FROM p_tb_lov AS a
    JOIN argo_2.dwd_chain_scm_material_calc_df AS calc 
      ON a.shop_id = calc.shop_id
     AND a.material_code = calc.material_code
     AND calc.ds = '${bizdate}'
    WHERE EXISTS(SELECT 1 
        FROM argo_2.src_scm_material_configuration_item_df AS xlt
        WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
        AND a.material_code = xlt.material_code
        AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
    )
)
,d_wlj AS (
    SELECT inv.shop_id
      ,inv.material_code
      ,IF(tab.table_num_max>0,tab.table_num_max,top_avg_table)*one_table_use AS top_table2 --单物料高峰
      ,IF(tab.table_num_min>0,tab.table_num_min,low_avg_table)*one_table_use AS low_table2 --单物料低峰
      ,one_table_use
    FROM inv
        LEFT JOIN (
            SELECT COALESCE(b.pos_store_id,b1.pos_store_id) as pos_store_id
                ,c.material_code
            ,max(CAST(a.table_num_min AS DOUBLE)) as table_num_min
            ,max(CAST(a.table_num_max AS DOUBLE)) as table_num_max
            FROM alg_prd.ads_store_table_min_max_di AS a
            left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b 
            ON a.store_code = b.store_code
            AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            left join argo_2.ads_algo_gyl_base_organization_day_df as b1
            on a.store_code = b1.store_old_code
            and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
            JOIN argo_2.dwd_jxc_consumables_strategy_deal_df AS c 
            ON c.pos_store_id = COALESCE(b.pos_store_id,b1.pos_store_id)
            AND c.ds = MAX_PT('argo_2.dwd_jxc_consumables_strategy_deal_df')
            AND c.category_level2 = '桌均'
            and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
            WHERE a.ds = MAX_PT('alg_prd.ads_store_table_min_max_di')
            group by COALESCE(b.pos_store_id,b1.pos_store_id),c.material_code
            union --外卖
            select t1.pos_store_id,
                t3.material_code,
                CAST(t1.table_num_min AS DOUBLE) AS table_num_min,
                CAST(t1.table_num_max AS DOUBLE) AS table_num_max
            from argo_2.ads_yq_store_table_min_max_df t1
            join argo_2.ads_algo_gyl_base_organization_day_df t2
            on t1.pos_store_id = t2.pos_store_id
            and t2.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
            join argo_2.dwd_jxc_consumables_strategy_deal_df as t3
            on t1.pos_store_id = t3.pos_store_id
            and t3.ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
            and t3.category_level2 = '桌均'
            where t1.ds = max_pt('argo_2.ads_yq_store_table_min_max_df')
            union --外卖
            select t1.pos_store_id,
                t3.material_code,
            ROUND(t1.table_num_min/1000,4) AS table_num_min,
            ROUND(t1.table_num_max/1000,4) AS table_num_max
            from argo_2.ads_wm_store_qty_min_max_df t1
            join argo_2.dwd_jxc_consumables_strategy_deal_df as t3
            on t1.pos_store_id = t3.pos_store_id
            and t3.ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
            and t3.category_level2 = t1.busi_type
            where t1.ds = max_pt('argo_2.ads_yq_store_table_min_max_df')
            ) AS tab
        ON inv.shop_id = tab.pos_store_id
       AND inv.material_code = tab.material_code
)
,wlj_gdf AS (
    SELECT shop_id,material_code,
        top_table2,
        low_table2,
        re_top_table2,
        re_low_table2
    FROM argo_2.dwd_small_start_inventory_wlj_df
    WHERE ds = '${today}'
)
,w_y AS ( --优先级
    SELECT pos_store_id,material_code
    FROM argo_2.dwd_material_relate_priority_df_wastage_strategy
    WHERE ds = MAX_PT('argo_2.dwd_material_relate_priority_df_wastage_strategy')
      AND rn = 1
)
,bom_relate AS 
    (SELECT material_code
    FROM argo_2.src_jxc_scm_material_group_relation_df AS a
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
      AND material_group_id IS NOT NULL
      AND dr = 'N'
    GROUP BY material_code
)
INSERT OVERWRITE TABLE argo_2.dwd_small_start_inventory_df PARTITION(ds='${today}')
SELECT a.shop_id    
      ,a.shop_name    
      ,a.parent_category_name
      ,a.material_code
      ,material_unit_code
      ,a.old_amount --期初库存
      ,a.change_amount  --期间使用量
      ,a.so_far_amount  --最近盘点至今收货数量 盘点后收货
      ,a.so_far_real_qty  --最近盘点至今营业桌数（不含计算日当日） 盘点后桌数
      ,a.so_far_material_amount  --最近盘点至今物料消耗量
      ,a.new_amount --期末库存 最新盘点库存
      ,a.change_time_old  --期初日期
      ,a.change_time_new  --期末日期
      ,a.t_day_qty  --T日预测桌数
      ,a.t_bhts_qty  --计算日至备货天数营业桌数（不含计算日当日） 
      ,a.real_qty  --期间营业总桌数
      ,a.top_table --高峰桌数
      ,a.low_table --低峰桌数
      ,a.top_day --高峰天数
      ,a.low_day --低峰天数
      ,NVL(a.top_avg_table,a.low_avg_table) --高峰桌均
      ,NVL(a.low_avg_table,a.top_avg_table) --低峰桌均
      ,a.one_table_use  --单桌使用量
      ,a.start_date  --备货开始日期
      ,a.day_diff   --备货天数
      ,a.onthewaynum --实时在途
      ,a.safe_day   --保质期
      --计算日理论库存=最新盘点库存+盘点后收货-盘点后桌数*桌使用量
      ,a.calc_inventory  --计算日理论库存
      ----销售日理论库存=计算日理论库存+实时在途-T日预测桌数*桌使用量-T+1日预测桌数*桌使用量(早载单或者在途为多日的则再继续加在途减预测使用量) 
      ,CASE 
        WHEN w_y.material_code IS NOT NULL THEN a.sales_inventory       --有替换物料集，物料优先级
        WHEN bom_relate.material_code IS NULL THEN a.sales_inventory    --无替换物料集    
        ELSE 0
       END AS sales_inventory  --销售日理论库存
       --基础目标库存：销售日预测桌数*桌使用量(备货天数多日则进行累加)
      ,a.found_inventory
       --最终目标库存 保鲜果蔬备货天数+1天，保鲜果蔬备货天数+0.2天 按照保质期的时间去给加量分解（保鲜果蔬）
      ,CASE 
        WHEN w_y.material_code IS NOT NULL THEN a.final_inventory       --有替换物料集，物料优先级
        WHEN bom_relate.material_code IS NULL THEN a.final_inventory    --无替换物料集    
        ELSE 0
       END AS final_inventory
      --理论消耗
      ,a.theory_consume
      ,NVL(wlj_gdf.top_table2,wlj_gdf.low_table2) --单物料高峰
      ,NVL(wlj_gdf.low_table2,wlj_gdf.top_table2) --单物料低峰
      ,NVL(NVL(d_wlj.top_table2,d_wlj.low_table2),NVL(wlj_gdf.top_table2,wlj_gdf.low_table2)) --物料集高峰
      ,NVL(NVL(d_wlj.low_table2,d_wlj.top_table2),NVL(wlj_gdf.low_table2,wlj_gdf.top_table2)) --物料集低峰
      ,NVL(lg,'消耗品策略') AS lg
      ,NVL(a.category_level2,'桌均') AS category_level2  --策略路由
      ,a.calc_inventory_out  --计算日理论库存不含在途  
FROM inv AS a
LEFT JOIN wlj_gdf
       ON wlj_gdf.shop_id = a.shop_id
      AND wlj_gdf.material_code = a.material_code
LEFT JOIN d_wlj
       ON d_wlj.shop_id = a.shop_id
      AND d_wlj.material_code = a.material_code 
LEFT JOIN w_y  
       ON w_y.pos_store_id = a.shop_id
      AND w_y.material_code = a.material_code 
LEFT JOIN bom_relate
       ON a.material_code = bom_relate.material_code
;



INSERT OVERWRITE TABLE argo_2_dev.dwd_small_start_inventory_df PARTITION(ds='${todayhh}')
SELECT
  shop_id,
  shop_name,
  parent_category_name,
  material_code,
  material_unit_code,
  old_amount,
  change_amount,
  so_far_amount,
  so_far_real_qty,
  so_far_material_amount,
  new_amount,
  change_time_old,
  change_time_new,
  t_day_qty,
  t_bhts_qty,
  real_qty,
  top_table,
  low_table,
  top_day,
  low_day,
  top_avg_table,
  low_avg_table,
  one_table_use,
  start_date,
  day_diff,
  onthewaynum,
  safe_day,
  calc_inventory,
  sales_inventory,
  found_inventory,
  final_inventory,
  theory_consume,
  top_table2,
  low_table2,
  re_top_table2,
  re_low_table2,
  lg,
  category_level2,
  calc_inventory_out  --计算日理论库存不含在途  
 FROM argo_2.dwd_small_start_inventory_df
 WHERE ds = '${today}'
;

------未来预测
INSERT OVERWRITE TABLE argo_2.dwd_small_forecast_df PARTITION(ds='${todayhh}')
SELECT a.busi_date
      ,a.pos_store_id
      ,a.material_code
      ,a.income_tax
      ,b.one_table_use
      ,a.income_tax*b.one_table_use AS table_use
FROM argo_2.dwd_jxc_consumables_income_tax_df AS a
JOIN argo_2.dwd_small_start_inventory_df AS b
  ON a.pos_store_id = b.shop_id
 AND a.material_code = b.material_code
 AND b.ds = MAX_PT('argo_2.dwd_small_start_inventory_df')
WHERE a.ds = MAX_PT('argo_2.dwd_jxc_consumables_income_tax_df')
