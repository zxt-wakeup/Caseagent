--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--odps sql 
--********************************************************************--
--创建时间:2023-06-30 16:12:59
--创建者:孙文润 
--所属主题：(自动开货)
--功能说明：（锅底口味物料转换）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH 
------门店区域BOM
md AS (SELECT a.store_code,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b --门店表 获取城市编码 没有的默认设置为1
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn --将城市级别设置为2
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2 --在BOM区域表中查找出城市级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn --将全国级别设置为1
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1 --在BOM区域表中查找出全国级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS ( --将城市和全国的区分出来，合并在一起
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct --城市
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou --全国
)
------损耗率
,loss AS (SELECT dish_code,material_code,MAX(loss_rate)
                ,ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate --获取出来物料的损耗率
                FROM udi.ods_chain_pro_dish_loss_record_df  --菜品损耗率维护表
               WHERE ds = '${bizdate}'
                 AND loss_rate > 0 --将损耗率大于0的筛选出来
                GROUP BY dish_code,material_code)
----锅底类
----口味
,tb AS ( --主要作用，取出 门店 菜品(dish_code) 物料编码(material_code) 物料集编码(materia_relate_id) 关联口味id(taste_relate_id)
SELECT store_code,materia_relate_id,taste_relate_id,bom_relate_id,dish_code,material_code,material_name,standard_name,stock_usage
    ,stock_unit_code,stock_unit --物料单位
    ,dish_unicode,standard_relate_id,deduct_id
FROM (SELECT a.store_code,a.bom_relate_id,a.dish_code
           ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id
           ,b.materia_relate_id,b.material_code,b.standard_name,b.standard_relate_id
            ,b.stock_usage,b.stock_unit,b.stock_unit_code,b.dish_unicode
        --根据库存单位用量取出口味相关信息
        ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code,taste_relate_id ORDER BY CAST (b.stock_usage AS INT) DESC) rn1 

    FROM(SELECT a.store_code,a.bom_relate_id,a.dish_code
               ,taste_relate_id --关联口味id
               ,bom_material_type,deduct_id,material_name,relate_id
        FROM(SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn --根据区域取数据，先取地区再取全国
                    FROM 
                        d_bom --将全国、区域的菜和bom关系列出来
            ) a --取出店、菜品、bom关系
        JOIN (SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id,material_name
                    ,relate_id ---用于和库存消耗表关联
             FROM udi.src_ipms_pro_bom_material_df --BOM物料集表
             WHERE dr = 'N'
               AND ds = '${bizdate}'
               AND bom_material_type = '2' --只看有口味BOM的
             ) wl 
          ON a.bom_relate_id = wl.bom_relate_id
        WHERE a.rn = 1
        ) AS a
    INNER JOIN 
        (SELECT 
            bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode
            ,priority
            --,DENSE_RANK() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1 --根据优先级取出菜品和物料集关系id
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df --库存消耗表
        WHERE 
            ds = '${bizdate}' AND status = 'Y' AND dr ='N'
          --AND bom_relate_id = 'C315576168000000800000000016E000'
        ) b
    ON  a.relate_id = b.materia_relate_id
    --AND b.rn1 = 1
    --ON a.bom_relate_id = b.bom_relate_id
    --WHERE dish_unicode = '13105'
    )
    WHERE rn1 = 1)
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id,dwd_material_relate_priority_df AS taste_relate_id
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
)
SELECT 
    a.store_code,tb.material_code,tb.material_name,c.material_base_unit_code,a.adb_time
    ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty
    ,tb.stock_usage,c.unit_denominator,c.unit_molecule,a.version,j.ds
    ,e.materia_relate_id
    ,a.dish_unicode
    --,ROW_NUMBER() OVER (PARTITION BY a.store_code,a.dish_unicode,tb2.materia_relate_id,a.adb_time ORDER BY IF(e.grounding_time IS NULL,0,1) DESC ,NVL(e.surplus_available_stock,0) DESC) rn 
FROM ( SELECT a.store_code
            ,a.dish_unicode
            ,a.dish_code
            ,a.adb_time
            ,a.forecast_qty*gd.dl_ro AS forecast_qty --将锅底的销量 * 单独口味的比例
            ,gd.id --口味关联id
            --,gd.practice_all
            ,a.version
            ,a.ds        
        FROM (SELECT a.store_code         --门店编码
                    ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
                    ,a.adb_time
                    ,SUM(a.forecast_qty) AS forecast_qty --菜品预测销量
                    ,a.dish_code
                    ,a.version
                    ,a.ds
                FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a --取出销量预测表
                WHERE a.ds > '${bizdate}'
                AND a.ds <= '${bizdate_8}'
                AND a.model = 'final'
                AND a.dish_unicode = '71033'
                AND a.store_code = '100668'
                AND a.dish_type_children_code = '19999' --限制锅底类
                GROUP BY a.store_code,REPLACE(a.dish_unicode,'pg_',''),a.dish_code,a.adb_time,a.version,a.ds
                ) AS a   
            LEFT JOIN alg_prd.ads_pot_dish_month_ratio_di AS gd --锅底口味销量表
                ON a.store_code = gd.store_code
                AND a.dish_unicode = gd.dish_unicode
                AND gd.practice_all <> '00' --口味锅底 只把有口味配置的取出
                AND gd.ds = MAX_PT('alg_prd.ads_pot_dish_month_ratio_di')        
            ) AS a --主要作用是 取出口味预测销量 和 口味关联id
    LEFT JOIN tb --拿到之前的 门店 菜品(dish_code) 物料编码(material_code) 物料集编码(materia_relate_id) 关联口味id(taste_relate_id) 关联信息
    ON a.dish_unicode = tb.dish_unicode
        AND a.id = tb.taste_relate_id
        AND a.store_code = tb.store_code
    LEFT JOIN loss --拿到损耗率
        ON loss.dish_code = a.dish_code
        AND loss.material_code = tb.material_code
    JOIN (SELECT forecast_date,ds
                FROM (SELECT forecast_date,ds,ROW_NUMBER() OVER(PARTITION BY forecast_date ORDER BY ds DESC) rn1
                    FROM alg_prd.dws_forecast_dish_sale_result_di
                    WHERE ds = MAX_PT('alg_prd.dws_forecast_dish_sale_result_di')
                    AND forecast_date > '${bizdate}'
                    AND forecast_date <= '${bizdate_8}'
                    group by forecast_date,ds)
                WHERE rn1 = 1) AS j --主要为取出最新版的预测数据 没有其他功能
        ON j.forecast_date = a.ds
    JOIN edw_prd.dws_itm_scm_material_unit_conversion_df AS c --基本单位 功能为用于基本单位转换
        ON tb.material_code = c.material_code
        AND tb.stock_unit_code = c.material_unit_code --物料单位code关联
        AND c.ds = max_pt('edw_prd.dws_itm_scm_material_unit_conversion_df') 
    --WHERE a.store_code in ('101299','109581','101275','108350')
    --AND tb.stock_unit is null
    --AND a.dish_type_children_code IN ('4567','19999') --目前只看酒水和锅底
    --AND a.dish_type_children_code IN ('4567','1301') --目前只看酒水和饮料
    --WHERE a.store_code = '120441'
    AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb.stock_usage,0) AS FLOAT) >= 0
    JOIN 
        priority e --优先级表
    ON  tb.material_code = e.material_code AND a.store_code = e.store_code
    AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb.materia_relate_id = e.materia_relate_id
    AND a.id = e.taste_relate_id
    -- WHERE a.store_code = '100668' AND e.material_code = '71033';
