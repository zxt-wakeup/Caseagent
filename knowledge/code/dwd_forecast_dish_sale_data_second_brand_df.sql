--@exclude_output=argo_2.dwd_forecast_dish_sale_data_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-06 14:43:05
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 
------门店区域BOM
md AS (
    SELECT store_code,store_old_code,pos_store_id,store_name,store_old_name,NVL(city_code,1) AS city_id,1 AS cou
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        and nation_code = 'CHN'
        and yc_brand_code='315'
),
loss as (
    SELECT dish_code,material_code,MAX(loss_rate) max_loss_rate,ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
    FROM udi.ods_chain_pro_dish_loss_record_df
    WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
        AND loss_rate > 0
        AND dr = 'N'
    GROUP BY dish_code,material_code
),
priority as (
     SELECT pos_store_id,store_code,material_code,dish_unicode,materia_relate_id 
    FROM argo_2.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("argo_2.dwd_material_relate_priority_df")
        AND rn = 1
),
tb as (
    SELECT pos_store_id,store_code,materia_relate_id,taste_relate_id,bom_relate_id,dish_code,material_code,material_name,standard_name,stock_usage
        ,stock_unit_code,stock_unit --物料单位
        ,dish_unicode,standard_relate_id,deduct_id
    FROM (
        SELECT a.pos_store_id,a.store_code,a.bom_relate_id,a.dish_code
            ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.relate_id
            ,b.materia_relate_id,b.material_code,b.material_name,b.standard_name,b.standard_relate_id
            ,b.stock_usage,b.stock_unit,b.stock_unit_code,b.dish_unicode
            ,ROW_NUMBER() OVER(PARTITION BY a.pos_store_id,dish_unicode,b.material_code,b.materia_relate_id ORDER BY CAST (b.stock_usage AS double) DESC) rn1
        from     
        (
            SELECT a.pos_store_id,a.store_code,a.bom_relate_id,a.dish_code
                ,taste_relate_id,bom_material_type,deduct_id,relate_id
            from
            (
                SELECT pos_store_id,store_code,dish_code,bom_relate_id
            FROM argo_2.dwd_bom_relate_view_df
            where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
            ) a
            join
            (
                SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id
                    ,relate_id ---用于和库存消耗表关联
                FROM udi.src_ipms_pro_bom_material_df 
                WHERE dr = 'N'
                    AND ds = '${bizdate}'
            ) wl 
            on a.bom_relate_id = wl.bom_relate_id
        ) a
        inner join 
        (
            SELECT 
                bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                ,priority
            FROM udi.src_aidish_pro_bom_stock_consume_df 
            WHERE ds = '${bizdate}' AND status = 'Y' AND dr ='N'
        ) b
        on a.relate_id = b.materia_relate_id
    )
    WHERE rn1 = 1
),
material_qty as (
    select pos_store_id,store_code,material_code,max(material_name) as material_name,
        material_base_unit_code,forecast_date,
        CAST (
            SUM(IF(NVL(forecast_qty,0.01)>=0,NVL(forecast_qty,0.01),0.01) * NVL(stock_usage,0)) * 
            IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))
        AS FLOAT) AS forecast_qty,
        algo_version,ds
    from 
    (
        select dish_qty.pos_store_id,dish_qty.store_code,tb.material_code,tb.material_name,c.material_base_unit_code,dish_qty.forecast_date,
            ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty,
            tb.stock_usage,c.unit_denominator,c.unit_molecule,dish_qty.algo_version,ds
        from
        (
            select pos_store_id,store_code,dish_unicode,forecast_date,sum(forecast_qty) as forecast_qty,algo_version,ds
            from argo_2.dwd_algo_sec_brand_dish_forecast_di
            where ds = '${bizdate}' 
                and forecast_date > '${bizdate}' and forecast_date <= '${bizdate_8}'
            group by pos_store_id,store_code,dish_unicode,forecast_date,algo_version,ds
        ) dish_qty
        left join tb 
        on dish_qty.pos_store_id = tb.pos_store_id
            and dish_qty.dish_unicode = tb.dish_unicode
        left join loss
        on tb.dish_code = loss.dish_code 
            and tb.material_code = loss.material_code
        JOIN (
            select material_code,material_unit_code,material_base_unit_code,unit_denominator,unit_molecule
            from argo_2.dwd_jxc_scm_material_unit_base_df 
            where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df') 
        ) AS c --基本单位
        ON tb.material_code = c.material_code
            AND tb.stock_unit_code = c.material_unit_code
            AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb.stock_usage,0) AS FLOAT) >= 0
        JOIN priority e 
        ON dish_qty.pos_store_id = e.pos_store_id
            AND tb.material_code = e.material_code 
            AND dish_qty.dish_unicode = e.dish_unicode 
            AND tb.materia_relate_id = e.materia_relate_id
    )
    GROUP BY pos_store_id,store_code,material_code,material_base_unit_code,forecast_date,algo_version,ds
)

insert overwrite table argo_2.dwd_forecast_dish_sale_data_df PARTITION (ds = '${bizdate}',type = 'yq')
select 
    pos_store_id,
    store_code,
    material_code,
    material_name,
    material_base_unit_code,
    forecast_date as biz_date,
    forecast_qty,
    algo_version as forecast_version,
    'final'  AS source,
    ds as cala_date,
    GETDATE() AS etl_time,
    10000 as flag
from material_qty
;

