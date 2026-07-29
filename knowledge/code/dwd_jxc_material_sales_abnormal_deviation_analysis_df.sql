--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=udi.src_supc_gyl_t_hi_return_order_hi
--odps sql 
--********************************************************************--
--创建时间:2026-01-26 15:10:29
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH 
material_change AS (
    SELECT 
        shop_id,shop_name,material_code,material_name,change_amount,change_type,change_time,TO_CHAR(create_time,'yyyymmdd') AS change_date
    FROM 
        udi.src_chain_scm_material_change_record_hi
    WHERE change_type <> 'REDUCE_SALE'
        AND ds = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
        AND TO_CHAR(change_time,'yyyymmdd')>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
        AND HOUR(change_time) >= 8
        AND HOUR(change_time) < '${hour}'
)
,abnormal_sales AS (
    SELECT 
        a.shop_id,a.store_name,a.material_code,a.material_name
        ,abs(sum(if(change_type='REDUCE_GOODS_REFUND',change_amount,0))) as return_gap
        ,abs(sum(if(change_type='REDUCE_ALLOCATE',change_amount,0))) as transfer_gap
        ,abs(sum(if(change_type IN ('SCM_COLLECT_TYPE_01','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07'),change_amount,0))) as consumption_gap
        ,abs(sum(if(change_type IN ('REDUCE_SHOP_ABANDON_OUT','REDUCE_INGREDIENTS_ABANDON','REDUCE_OWN_DISH_ABANDON'),change_amount,0))) as discard_gap
    FROM 
    (
        select shop_id,store_name,material_code,material_name --,-change_amount AS inventory_gap
        from argo_2.ads_algo_material_recommend_check_df
        WHERE ds=concat('${today}','11') 
        
    )a
    LEFT JOIN material_change b ON a.shop_id = b.shop_id and a.material_code=b.material_code
    GROUP BY a.shop_id,a.store_name,a.material_code,a.material_name
    
)
,inventory_gap as (
    SELECT 
        shop_id,material_code,abs(change_amount) inventory_gap
    FROM 
    (
        SELECT 
            shop_id,shop_name,material_code,material_name, change_amount,change_type,change_time,change_date
            ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
        FROM 
            material_change
        WHERE change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
    )t 
    WHERE rn=1 and change_type='REDUCE_INVENTORY_LOSS'
)
,return_gap as (
    SELECT 
        pos_store_id,material_code,material_base_unit_name,SUM(return_num_base) AS bc_return_gap
    FROM 
    (
        SELECT DISTINCT d.pos_store_id,b.sap_product_code as material_code,return_num*unit_molecule/unit_denominator AS return_num_base,
            material_base_unit_name,material_base_unit_code,a.apply_code,a.return_time,a.create_time
        FROM udi.src_supc_gyl_t_hi_return_order_hi a 
        LEFT JOIN udi.src_supc_gyl_t_hi_return_order_item_hi b ON a.apply_code = b.apply_code
        LEFT JOIN (
            SELECT 
                material_unit_code,material_unit_name,material_code,unit_denominator ,
                unit_molecule,material_base_unit_code,material_base_unit_name
            FROM argo_2.dwd_jxc_scm_material_unit_base_df
            WHERE ds = '${bizdate}'
        )c ON b.conversion_unit_code=c.material_unit_code and b.sap_product_code=c.material_code
        LEFT JOIN (
            SELECT  pos_store_id,customer_code
            FROM    argo_2.ads_algo_gyl_base_organization_day_df
            WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
        )d ON b.customer_code=d.customer_code
        WHERE a.hs >= concat('${today}','08') and b.hs >= concat('${today}','08')
            and HOUR(a.create_time)>=8 and HOUR(a.create_time)< '${hour}'
            and HOUR(b.create_time)>=8 and HOUR(b.create_time)< '${hour}'
            and order_type='QUANTITY_ADJUST_ORDER' and a.return_status='finish'
    )t GROUP BY pos_store_id,material_code,material_base_unit_name
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_material_sales_abnormal_deviation_analysis_df PARTITION(ds='${todayhh}')
SELECT 
    a.shop_id
    ,store_name
    ,a.material_code
    ,material_name
    ,nvl(c.inventory_gap,0) inventory_gap
    ,return_gap
    ,transfer_gap
    ,consumption_gap
    ,discard_gap
    ,nvl(b.bc_return_gap,0) AS bc_return_gap
    ,nvl(c.inventory_gap,0) + return_gap + transfer_gap + consumption_gap + discard_gap + nvl(b.bc_return_gap,0) AS total_abnormal_gap
    ,TO_JSON(named_struct(
        '盘差', inventory_gap,
        '退货', return_gap，
        '调拨', transfer_gap,
        '领用', consumption_gap,
        '废弃', discard_gap,
        '跨主体调拨', b.bc_return_gap
    )) gap_detail_json
FROM 
    abnormal_sales a 
LEFT JOIN return_gap b ON a.shop_id = b.pos_store_id and a.material_code=b.material_code
LEFT JOIN inventory_gap c ON a.shop_id = c.shop_id and a.material_code=c.material_code


-- DROP TABLE dwd_jxc_material_sales_abnormal_deviation_analysis_df;
-- -- 创建物料异常缺口分析表
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_material_sales_abnormal_deviation_analysis_df (
--     pos_store_id             STRING COMMENT '门店ID',
--     store_name               STRING COMMENT '门店名称',
--     material_code            STRING COMMENT '物料编码',
--     material_name            STRING COMMENT '物料名称',
--     inventory_gap            STRING COMMENT '盘差缺口数量',
--     return_gap               STRING COMMENT '退货缺口数量',
--     transfer_gap             STRING COMMENT '调拨缺口数量',
--     consumption_gap          STRING COMMENT '领用缺口数量',
--     discard_gap              STRING COMMENT '废弃缺口数量',
--     bc_return_gap            STRING COMMENT '跨主体调拨缺口数量',
--     total_abnormal_gap       STRING COMMENT '总异常缺口数量',
--     gap_detail_json          STRING COMMENT '缺口明细JSON'
-- )
-- COMMENT '进销存-物料异常缺口分析表（分析盘差、退货、调拨、领用、废弃等非销售类型的异常库存变动）'
-- PARTITIONED BY (ds STRING COMMENT '日期分区（yyyymmdd格式）')
