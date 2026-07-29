--@exclude_input=argo_2.src_argo_mid_store_df
--@exclude_input=udi.src_pos_pro_bom_material_df
--@exclude_input=argo_2.dwd_dish_basck_classify_df
--@exclude_input=udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
--@exclude_input=argo_2.dwd_pot_dish_month_ratio_df
--@exclude_input=udi.src_ipms_pro_bom_material_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=udi.src_aidish_pro_bom_stock_consume_df
--@exclude_input=argo_2.dwd_material_relate_priority_df
--@exclude_input=udi.ods_chain_pro_dish_loss_record_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=udi.src_aidish_pro_bom_area_df
--odps sql 
--********************************************************************--
--创建时间:2026-02-02 10:52:42
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SET odps.sql.mapper.split.size=64;
set odps.stage.reducer.num=999;
set odps.service.mode=off;

set odps.stage.mapper.mem=4096;
set odps.stage.reducer.mem=4096;
set odps.stage.joiner.mem=4096;

SET odps.sql.performance.tuning=true;
SET odps.sql.adaptive.join.enabled=true;
SET odps.sql.skew.join=true;
SET odps.sql.reshuffle.dynamicpt=true;
SET odps.sql.skew.join.optimization=true;

WITH ------门店区域BOM
loss AS (
    SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
    FROM udi.ods_chain_pro_dish_loss_record_df
    WHERE ds = '${bizdate}'
        AND loss_rate > 0
    GROUP BY dish_code,material_code
)
-- ,priority AS (
--     SELECT pos_store_id,material_code,dish_unicode,materia_relate_id 
--         FROM argo_2.dwd_material_relate_priority_df
--     WHERE ds = MAX_PT ("argo_2.dwd_material_relate_priority_df")
--     AND rn = 1
-- )
,priority as (
    SELECT 
        a.pos_store_id,a.material_code,a.dish_unicode,a.materia_relate_id,rn,rn_1,is_open
    FROM (
        SELECT 
            a.pos_store_id,a.material_code,a.dish_unicode,a.materia_relate_id,rn,if(b.material_code is null,0,1) is_open
            ,ROW_NUMBER() OVER(PARTITION BY a.pos_store_id,a.dish_unicode,a.materia_relate_id
                ORDER BY if(b.material_code is null,rn+999,rn)) rn_1
        FROM (
            SELECT pos_store_id,material_code,dish_unicode,materia_relate_id,rn
                FROM argo_2.dwd_material_relate_priority_df a 
            WHERE ds = MAX_PT ("argo_2.dwd_material_relate_priority_df")
        )a 
        LEFT JOIN (
            SELECT 
                b.pos_store_id,a.sap_code as material_code,store_name
            FROM argo_2.src_sealstock_gyl_t_customer_product_rel_hf a 
            INNER JOIN 
            (
                SELECT  
                        pos_store_id,customer_code,store_name
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                AND     nation_code = 'CHN'
            )b ON a.customer_code=b.customer_code
            WHERE ds = MAX_PT ('argo_2.src_sealstock_gyl_t_customer_product_rel_hf')  
                AND ((status = 1 AND tag!=2) OR (status = 0 AND business_type = 'ZS'))
        )b ON a.pos_store_id=b.pos_store_id and a.material_code=b.material_code 
    )a 
    WHERE rn_1=1 
)

------非锅底类菜品
,tb_fgd AS (SELECT pos_store_id,dish_code,material_code,material_name,standard_name,stock_usage,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
            FROM (SELECT a.pos_store_id,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.pos_store_id,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (
                        SELECT pos_store_id,store_code,dish_code,bom_relate_id
                        FROM argo_2.dwd_bom_relate_view_df
                        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                -- AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1 AND stock_usage>0
)

,fgd AS (
    SELECT  pos_store_id
            ,material_code       --物料编码
            ,MAX(material_name) AS material_name     --物料名称
            ,material_base_unit_code               --库存名称
            ,CAST(SUM(today_sales_quantity * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS today_sales_quantity
            ,CAST(SUM(forecast_today_sales_quantity * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS forecast_today_sales_quantity
            ,CAST(SUM(history_avg_sales_quantity * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS history_avg_sales_quantity
            ,CAST(SUM(history_avg_sales_quantity_after * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS history_avg_sales_quantity_after
    FROM 
    (
        SELECT 
            a.pos_store_id,tb2.material_code,tb2.material_name,c.material_base_unit_code
            ,ROUND(today_sales_quantity / NVL(loss.loss_rate,1),2) AS today_sales_quantity
            ,ROUND(forecast_today_sales_quantity / NVL(loss.loss_rate,1),2) AS forecast_today_sales_quantity
            ,ROUND(history_avg_sales_quantity / NVL(loss.loss_rate,1),2) AS history_avg_sales_quantity
            ,ROUND(history_avg_sales_quantity_after / NVL(loss.loss_rate,1),2) AS history_avg_sales_quantity_after
            ,tb2.stock_usage,c.unit_denominator,c.unit_molecule
            FROM
            (
                SELECT a.pos_store_id,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode,a.dish_code
                    ,IF(b.category_id = '4567',today_sales_quantity*1.03,today_sales_quantity) today_sales_quantity
                    ,IF(b.category_id = '4567',forecast_today_sales_quantity*1.03,forecast_today_sales_quantity) forecast_today_sales_quantity
                    ,IF(b.category_id = '4567',history_avg_sales_quantity*1.03,history_avg_sales_quantity) history_avg_sales_quantity
                    ,IF(b.category_id = '4567',history_avg_sales_quantity_after*1.03,history_avg_sales_quantity_after) history_avg_sales_quantity_after
                    ,adb_date forecast_date
                FROM argo_2_dev.dwd_jxc_dish_sales_deviation_forecast_df a 
                LEFT JOIN argo_2.dwd_dish_basck_classify_df b 
                    ON a.pos_store_id=b.pos_store_id and a.dish_code=b.dish_code 
                WHERE a.ds = '${todayhh}' and b.ds=MAX_PT('argo_2.dwd_dish_new_final_df') and b.category_id<>'19999'
                    AND a.dish_unicode NOT IN ('1007115','1002416')
                    -- AND NOT EXISTS(SELECT 1 --排除掉虎皮凤爪 选择口味的店
                    --             FROM argo_2.dwd_pot_dish_month_ratio_df AS kw
                    --             WHERE kw.ds = '${bizdate}'
                    --                 AND kw.dish_unicode = '1002416'
                    --                 AND kw.dish_unicode = a.dish_unicode
                    --                 AND kw.pos_store_id = a.pos_store_id)
            ) AS a
            INNER JOIN tb_fgd AS tb2 
                ON a.dish_unicode = tb2.dish_unicode AND a.pos_store_id = tb2.pos_store_id
            LEFT JOIN loss
                ON loss.dish_code = a.dish_code AND loss.material_code = tb2.material_code
            JOIN argo_2.dwd_jxc_scm_material_unit_base_df AS c --基本单位 
                ON tb2.material_code = c.material_code AND tb2.stock_unit_code = c.material_unit_code AND c.ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df') 
            JOIN priority e ON  tb2.material_code = e.material_code AND a.pos_store_id = e.pos_store_id AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb2.materia_relate_id = e.materia_relate_id
    )t
    GROUP BY pos_store_id,material_code,material_base_unit_code
)


------锅底类 口味
,tb_gd_kw AS ( --主要作用，取出 门店 菜品(dish_code) 物料编码(material_code) 物料集编码(materia_relate_id) 关联口味id(taste_relate_id)
SELECT pos_store_id,materia_relate_id,taste_relate_id,bom_relate_id,dish_code,material_code,material_name,standard_name,stock_usage
    ,stock_unit_code,stock_unit --物料单位
    ,dish_unicode,standard_relate_id,deduct_id
FROM (SELECT a.pos_store_id,a.bom_relate_id,a.dish_code
           ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.relate_id
           ,a.materia_relate_id,a.material_code,a.standard_name,a.standard_relate_id
            ,a.stock_usage,a.stock_unit,a.stock_unit_code,a.dish_unicode,material_name
        --根据库存单位用量取出口味相关信息
        ,ROW_NUMBER() OVER(PARTITION BY a.pos_store_id,dish_unicode,a.material_code,materia_relate_id,taste_relate_id ORDER BY CAST (a.stock_usage AS INT) DESC) rn1 

    FROM(SELECT a.pos_store_id,a.bom_relate_id,a.dish_code
               ,taste_relate_id --关联口味id
               ,bom_material_type,deduct_id,relate_id
               ,materia_relate_id,material_code,standard_name,standard_relate_id,material_name
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode
        FROM(
            SELECT pos_store_id,store_code,dish_code,bom_relate_id
            FROM argo_2.dwd_bom_relate_view_df
            where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
            ) a --取出店、菜品、bom关系
        JOIN (SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id
                    ,relate_id ---用于和库存消耗表关联
                    ,materia_relate_id,material_code,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode,material_name_b as material_name
             FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df --BOM物料集表
             WHERE ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
               AND bom_material_type = '2' --只看有口味BOM的
             ) wl 
          ON a.bom_relate_id = wl.bom_relate_id
        -- WHERE a.rn = 1
        ) AS a
    )
    WHERE rn1 = 1 and stock_usage>0
)

,forecast_data_gd_kw as (
    SELECT 
        a.pos_store_id,a.dish_unicode,a.dish_code
        ,a.today_sales_quantity * NVL(gd.dl_ro,1) AS today_sales_quantity
        ,a.forecast_today_sales_quantity * NVL(gd.dl_ro,1) AS forecast_today_sales_quantity
        ,a.history_avg_sales_quantity * NVL(gd.dl_ro,1) AS history_avg_sales_quantity
        ,a.history_avg_sales_quantity_after * NVL(gd.dl_ro,1) AS history_avg_sales_quantity_after
    FROM (
        SELECT a.pos_store_id,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode,a.dish_code
            ,today_sales_quantity
            ,forecast_today_sales_quantity
            ,history_avg_sales_quantity
            ,history_avg_sales_quantity_after
            ,adb_date forecast_date
        FROM argo_2.dwd_jxc_dish_sales_deviation_forecast_df a 
        LEFT JOIN argo_2.dwd_dish_basck_classify_df b 
            ON a.pos_store_id=b.pos_store_id and a.dish_code=b.dish_code 
        WHERE a.ds = '${todayhh}' and b.ds=MAX_PT('argo_2.dwd_dish_basck_classify_df') 
            and (b.category_id='19999' OR replace(dish_unicode,'pg_','') = '1002416')
    )a
    LEFT JOIN (
        SELECT pos_store_id,dish_unicode
            ,IF(SUM(dl_ro)>=1,1,SUM(dl_ro))*0.9 AS dl_ro
        FROM argo_2.dwd_pot_dish_month_ratio_df AS gd --锅底口味销量表
        WHERE gd.ds = MAX_PT('argo_2.dwd_pot_dish_month_ratio_df')
            and gd.practice_all <> '00'
        GROUP BY pos_store_id,dish_unicode
    ) AS gd ON a.pos_store_id = gd.pos_store_id AND a.dish_unicode = gd.dish_unicode
)
,gd_kw AS (
    SELECT  pos_store_id
            ,material_code       --物料编码
            ,MAX(material_name) AS material_name     --物料名称
            ,material_base_unit_code               --库存名称
            ,CAST(SUM(today_sales_quantity * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS today_sales_quantity
            ,CAST(SUM(forecast_today_sales_quantity * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS forecast_today_sales_quantity
            ,CAST(SUM(history_avg_sales_quantity * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS history_avg_sales_quantity
            ,CAST(SUM(history_avg_sales_quantity_after * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS history_avg_sales_quantity_after
    FROM 
    (
        SELECT 
            a.pos_store_id,tb.material_code,tb.material_name,c.material_base_unit_code
            ,ROUND(today_sales_quantity / NVL(loss.loss_rate,1),2) AS today_sales_quantity
            ,ROUND(forecast_today_sales_quantity / NVL(loss.loss_rate,1),2) AS forecast_today_sales_quantity
            ,ROUND(history_avg_sales_quantity / NVL(loss.loss_rate,1),2) AS history_avg_sales_quantity
            ,ROUND(history_avg_sales_quantity_after / NVL(loss.loss_rate,1),2) AS history_avg_sales_quantity_after
            ,tb.stock_usage,c.unit_denominator,c.unit_molecule
            FROM
            forecast_data_gd_kw AS a
            INNER JOIN tb_gd_kw tb
                ON a.dish_unicode = tb.dish_unicode AND a.pos_store_id = tb.pos_store_id
            LEFT JOIN loss
                ON loss.dish_code = a.dish_code AND loss.material_code = tb.material_code
            JOIN argo_2.dwd_jxc_scm_material_unit_base_df AS c --基本单位 
                ON tb.material_code = c.material_code AND tb.stock_unit_code = c.material_unit_code AND c.ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df') 
            JOIN priority e ON  tb.material_code = e.material_code AND a.pos_store_id = e.pos_store_id AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb.materia_relate_id = e.materia_relate_id
    )t
    GROUP BY pos_store_id,material_code,material_base_unit_code
)


------锅底类 非口味
,tb_gd_fkw AS (
    SELECT pos_store_id,dish_code,material_code,material_name,standard_name,stock_usage,stock_unit_code,stock_unit --物料单位
            ,dish_unicode,standard_relate_id,materia_relate_id,priority
    FROM (
        SELECT a.pos_store_id,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage,b.stock_unit_code,b.stock_unit --物料单位
            ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
            ,ROW_NUMBER() OVER(PARTITION BY a.pos_store_id,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
        FROM 
        (
            SELECT a.pos_store_id,a.bom_relate_id,a.dish_code,taste_relate_id,bom_material_type,deduct_id,relate_id
            FROM (
                SELECT pos_store_id,store_code,dish_code,bom_relate_id
                FROM argo_2.dwd_bom_relate_view_df
                where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
            )a 
            INNER JOIN (
                SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id
                        ,relate_id ---用于和库存消耗表关联
                FROM udi.src_ipms_pro_bom_material_df 
                WHERE dr = 'N'
                AND ds = '${bizdate}'
                AND bom_material_type = '1' --只看无口味BOM的
            ) wl ON a.bom_relate_id = wl.bom_relate_id
            -- WHERE a.rn = 1
        ) a 
        INNER JOIN 
            (SELECT 
                bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                ,priority
                -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
            FROM 
                udi.src_aidish_pro_bom_stock_consume_df 
            WHERE 
                ds = '${bizdate}' AND status = 'Y' AND dr ='N'
            ) b
        ON  a.bom_relate_id = b.bom_relate_id
    )t
    WHERE rn1 = 1 AND stock_usage>0
)
,forecast_data_gd_fkw as (
    SELECT 
        a.pos_store_id,a.dish_unicode,a.dish_code
        ,a.today_sales_quantity * NVL(gd.dl_ro,1) AS today_sales_quantity
        ,a.forecast_today_sales_quantity * NVL(gd.dl_ro,1) AS forecast_today_sales_quantity
        ,a.history_avg_sales_quantity * NVL(gd.dl_ro,1) AS history_avg_sales_quantity
        ,a.history_avg_sales_quantity_after * NVL(gd.dl_ro,1) AS history_avg_sales_quantity_after
    FROM (
        SELECT a.pos_store_id,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode,a.dish_code
            ,IF(REPLACE(dish_unicode,'pg_','') = '86562',today_sales_quantity*1.2,today_sales_quantity) today_sales_quantity
            ,IF(REPLACE(dish_unicode,'pg_','') = '86562',forecast_today_sales_quantity*1.2,forecast_today_sales_quantity) forecast_today_sales_quantity
            ,IF(REPLACE(dish_unicode,'pg_','') = '86562',history_avg_sales_quantity*1.2,history_avg_sales_quantity) history_avg_sales_quantity
            ,IF(REPLACE(dish_unicode,'pg_','') = '86562',history_avg_sales_quantity_after*1.2,history_avg_sales_quantity_after) history_avg_sales_quantity_after
            ,adb_date forecast_date
        FROM argo_2.dwd_jxc_dish_sales_deviation_forecast_df a 
        LEFT JOIN argo_2.dwd_dish_basck_classify_df b 
            ON a.pos_store_id=b.pos_store_id and a.dish_code=b.dish_code 
        WHERE a.ds = '${todayhh}' and b.ds=MAX_PT('argo_2.dwd_dish_new_final_df') and b.category_id='19999'
    )a
    LEFT JOIN (
        SELECT pos_store_id,dish_unicode
            ,IF(SUM(dl_ro)>=1,1,SUM(dl_ro))*0.9 AS dl_ro
        FROM argo_2.dwd_pot_dish_month_ratio_df AS gd --锅底口味销量表
        WHERE gd.ds = MAX_PT('argo_2.dwd_pot_dish_month_ratio_df')
        AND (gd.practice_all = '00' --无口味锅底
            OR (id IN (SELECT taste_relate_id -- +有口味但使用原有物料
                    FROM udi.src_ipms_pro_bom_material_df --BOM物料集表
                    WHERE dr = 'N'
                    AND ds = '${bizdate}'
                    AND bom_material_type = '2' --只看有口味BOM的
                    AND deduct_id IN ('2')
                    )
                AND id NOT IN (SELECT taste_relate_id -- +有口味但使用原有物料
                    FROM udi.src_ipms_pro_bom_material_df --BOM物料集表
                    WHERE dr = 'N'
                    AND ds = '${bizdate}'
                    AND bom_material_type = '2' --只看有口味BOM的
                    AND deduct_id IN ('1') --剔除掉更换物料的口味集
                    )
                ))
        GROUP BY pos_store_id,dish_unicode
    ) AS gd ON a.pos_store_id = gd.pos_store_id AND a.dish_unicode = gd.dish_unicode
)
,gd_fkw AS (
    SELECT  pos_store_id
            ,material_code       --物料编码
            ,MAX(material_name) AS material_name     --物料名称
            ,material_base_unit_code               --库存名称
            ,CAST(SUM(today_sales_quantity * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS today_sales_quantity
            ,CAST(SUM(forecast_today_sales_quantity * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS forecast_today_sales_quantity
            ,CAST(SUM(history_avg_sales_quantity * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS history_avg_sales_quantity
            ,CAST(SUM(history_avg_sales_quantity_after * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS history_avg_sales_quantity_after
    FROM 
    (
        SELECT 
            a.pos_store_id,tb2.material_code,tb2.material_name,c.material_base_unit_code
            ,ROUND(today_sales_quantity / NVL(loss.loss_rate,1),2) AS today_sales_quantity
            ,ROUND(forecast_today_sales_quantity / NVL(loss.loss_rate,1),2) AS forecast_today_sales_quantity
            ,ROUND(history_avg_sales_quantity / NVL(loss.loss_rate,1),2) AS history_avg_sales_quantity
            ,ROUND(history_avg_sales_quantity_after / NVL(loss.loss_rate,1),2) AS history_avg_sales_quantity_after
            ,tb2.stock_usage,c.unit_denominator,c.unit_molecule
            FROM
            forecast_data_gd_fkw AS a
            INNER JOIN tb_gd_fkw AS tb2 
                ON a.dish_unicode = tb2.dish_unicode AND a.pos_store_id = tb2.pos_store_id
            LEFT JOIN loss
                ON loss.dish_code = a.dish_code AND loss.material_code = tb2.material_code
            JOIN argo_2.dwd_jxc_scm_material_unit_base_df AS c --基本单位 
                ON tb2.material_code = c.material_code AND tb2.stock_unit_code = c.material_unit_code AND c.ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df') 
            JOIN priority e ON  tb2.material_code = e.material_code AND a.pos_store_id = e.pos_store_id AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb2.materia_relate_id = e.materia_relate_id
    )t
    GROUP BY pos_store_id,material_code,material_base_unit_code
)

,union_data as (  
    SELECT pos_store_id,material_code,material_name,material_base_unit_code
        ,today_sales_quantity,forecast_today_sales_quantity,history_avg_sales_quantity,history_avg_sales_quantity_after,'fgd' as flg
    FROM fgd
    UNION ALL 
    SELECT pos_store_id,material_code,material_name,material_base_unit_code
        ,today_sales_quantity,forecast_today_sales_quantity,history_avg_sales_quantity,history_avg_sales_quantity_after,'gd_kw' as flg
    FROM gd_kw
    UNION ALL 
    SELECT pos_store_id,material_code,material_name,material_base_unit_code
        ,today_sales_quantity,forecast_today_sales_quantity,history_avg_sales_quantity,history_avg_sales_quantity_after,'gd_fkw' as flg
    FROM gd_fkw
    UNION ALL
    SELECT pos_store_id,material_code,material_name,material_base_unit_code
        ,today_sales_quantity,forecast_today_sales_quantity,history_avg_sales_quantity,history_avg_sales_quantity_after,'takeaway' as flg
    FROM argo_2_dev.dwd_jxc_takeaway_dish_material_sales_deviation_forecast_df
    WHERE ds = '${todayhh}'
)
,material_qty as (
    SELECT pos_store_id,material_code,
        max(material_name) material_name,max(material_base_unit_code) material_base_unit_code,
        sum(today_sales_quantity) today_sales_quantity,
        sum(forecast_today_sales_quantity) forecast_today_sales_quantity,
        sum(history_avg_sales_quantity) history_avg_sales_quantity,
        sum(history_avg_sales_quantity_after) history_avg_sales_quantity_after
    FROM union_data
    GROUP BY pos_store_id,material_code
)


insert overwrite table argo_2_dev.dws_jxc_dish_material_sales_deviation_forecast_df PARTITION (ds = '${todayhh}')
select 
    pos_store_id,
    material_code,
    material_name,
    material_base_unit_code,
    today_sales_quantity,
    history_avg_sales_quantity,
    history_avg_sales_quantity_after,
    nvl(today_sales_quantity / history_avg_sales_quantity,0) AS today_sales_deviation_rate,
    nvl((today_sales_quantity-history_avg_sales_quantity) / history_avg_sales_quantity ,0) AS today_sales_growth_rate,
    nvl(today_sales_quantity-history_avg_sales_quantity ,0) AS today_sales_change,
    nvl(today_sales_quantity + history_avg_sales_quantity_after*(today_sales_quantity / history_avg_sales_quantity),today_sales_quantity) AS forecast_today_sales_quantity
from material_qty a 
-- where pos_store_id = '4840F336B0741771000163E32A49202C'
-- and material_code = 4056372
;

-- SELECT today_sales_quantity, history_avg_sales_quantity_after, history_avg_sales_quantity, 
-- (today_sales_quantity + history_avg_sales_quantity_after*(today_sales_quantity / history_avg_sales_quantity)) AS forecast_today_sales_quantity ,
-- nvl(today_sales_quantity + history_avg_sales_quantity_after*(today_sales_quantity / history_avg_sales_quantity),today_sales_quantity) AS forecast_today_sales_quantity_1
-- -- from material_qty a 
-- FROM argo_2_dev.dws_jxc_dish_material_sales_deviation_forecast_df
-- WHERE ds = '${todayhh}'
-- and  pos_store_id = '49E73CB00FC64452000163E32A49200E'
-- and material_code = 3029670



-- select * from argo_2_dev.dwd_jxc_takeaway_dish_material_sales_deviation_forecast_df a
-- where ds = 2026052020
-- and pos_store_id = '4840F336B0741771000163E32A49202C'
-- and a.material_code = 4056372


-- select * from argo_2_dev.dws_jxc_dish_material_sales_deviation_forecast_df a 
-- where ds = ${todayhh}
-- and pos_store_id = '4840F336B0741771000163E32A49202C'
-- and a.material_code = 4056372

-- -- -- 创建销量偏差率表
-- DROP TABLE argo_2_dev.dws_jxc_dish_sales_deviation_forecast_df;
-- -- 创建菜品销量偏差分析表
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dws_jxc_dish_material_sales_deviation_forecast_df (
--     pos_store_id               STRING COMMENT '门店ID',
--     material_code                 STRING COMMENT '物料编码',
--     material_name                  STRING COMMENT '物料名称',
--     material_base_unit_code                  STRING COMMENT '基本单位',
--     today_sales_quantity                   STRING COMMENT '今日销量',
--     history_avg_sales_quantity             STRING COMMENT '历史同期平均销售数量',
--     history_avg_sales_quantity_after       STRING COMMENT '本时段后历史同期平均销售数量',
--     today_sales_deviation_rate       STRING COMMENT '销售偏差率（今日/历史平均）',
--     today_sales_growth_rate          STRING COMMENT '销售增长率（(今日-历史)/历史）',
--     today_sales_change               STRING COMMENT '销售变化量（今日-历史）',
--     forecast_today_sales_quantity    STRING COMMENT '今日预测销量'
-- )
-- COMMENT '进销存-菜品销量偏差分析表（对比今日销售与历史同期水平，识别异常波动）'
-- PARTITIONED BY (ds STRING COMMENT '日期分区（yyyymmdd格式）')

