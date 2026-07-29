--odps sql 
--********************************************************************--
--创建时间:2025-08-18 13:57:29
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with relate_id AS 
(SELECT 
    store_code
    ,relate.bom_relate_id_b bom_relate_id
    ,relate.material_code
    ,relate.dish_unicode
FROM
    (SELECT 
        b.store_code,a.bom_relate_id,a.dish_code,a.area_type
        ,ROW_NUMBER() OVER(PARTITION BY b.store_code,a.dish_code ORDER BY a.area_type DESC) rn 
    FROM 
        (SELECT 
            area_code,area_name,bom_relate_id,dish_code,area_type,'X' AS flag
        FROM 
            udi.src_aidish_pro_bom_area_df b
        WHERE 
            ds = MAX_PT ('udi.src_aidish_pro_bom_area_df')
        AND change_status = "1" AND channel_code IN ('SFWM','POS') AND dr ='N'
        AND      NOT EXISTS (
        SELECT 'X'
        FROM 
            (SELECT dish_code FROM cmdm.dim_itm_dish WHERE ds = MAX_PT('cmdm.dim_itm_dish') AND dish_name LIKE '%测试%' GROUP BY dish_code) a
        WHERE a.dish_code = b.dish_code) 
        ) a 
    INNER JOIN 
        (SELECT 
            a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou,'X' AS flag
        FROM 
            cmdm.dim_pub_store_basic_lite a
        LEFT JOIN 
            udi.ods_supply_td_shop_df AS b
        ON a.store_name = b.store_name
        AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
        WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
        AND a.store_type = '大陆'
        ) b 
    ON a.flag = b.flag
    AND ((a.area_code = b.pos_store_id AND a.area_type = 3) OR (a.area_code = b.city_id AND a.area_type = 2) OR (IF(a.area_code = '',1,1) = b.cou AND a.area_type = 1) )
    ) bom_relate
INNER JOIN 
    (SELECT a.bom_relate_id,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id 
            ,a.bom_relate_id_b
            ,a.materia_relate_id
            ,a.material_code
            ,a.material_name_b
            ,a.standard_name
            ,a.standard_relate_id
            ,a.stock_usage
            ,a.stock_unit
            ,a.stock_unit_code
            ,a.dish_unicode
            ,a.priority
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df as a
    WHERE ds='${todayhh}'
    ) relate
ON  bom_relate.bom_relate_id = relate.bom_relate_id
WHERE bom_relate.rn = 1
)
SELECT a.*,dish_code,dish_name from relate_id a
INNER JOIN 
        (
            SELECT dish_unicode,b.store_code,dish_code,dish_name
            from cmdm.dim_itm_dish a 
            LEFT JOIN cmdm.dim_pub_store_basic b on a.pos_store_id = b.pos_store_id
            where a.ds=MAX_PT('cmdm.dim_itm_dish') and b.ds=MAX_PT('cmdm.dim_pub_store_basic') 
            and b.store_code is not null and a.dish_unicode is not null and a.dish_unicode<>''
            and a.is_delete='N' and dish_name NOT  LIKE '%测试%' AND a.is_sale='Y'
            GROUP BY dish_unicode,b.store_code,dish_code,dish_name
        ) b ON a.dish_unicode = b.dish_unicode and a.store_code = b.store_code
where material_code='4003280' and a.store_code='101936'

,
dish_bom as (
    SELECT 
        t1.store_code,
        t1.material_code bp_material_code,
        t2.material_code relate_material_code
    FROM 
    (
        SELECT 
        a.store_code,a.bom_relate_id,a.material_code,a.dish_unicode
        FROM relate_id a 
        INNER JOIN 
        (
            SELECT dish_unicode,b.store_code
            from cmdm.dim_itm_dish a 
            LEFT JOIN cmdm.dim_pub_store_basic b on a.pos_store_id = b.pos_store_id
            where a.ds=MAX_PT('cmdm.dim_itm_dish') and b.ds=MAX_PT('cmdm.dim_pub_store_basic') 
            and b.store_code is not null and a.dish_unicode is not null and a.dish_unicode<>''
            and a.is_delete='N' and dish_name NOT  LIKE '%测试%' AND a.is_sale='Y'
            GROUP BY dish_unicode,b.store_code
        ) b ON a.dish_unicode = b.dish_unicode and a.store_code = b.store_code
    )t1
    LEFT JOIN 
    (
    SELECT 
        a.store_code,a.bom_relate_id,a.material_code,a.dish_unicode
        FROM relate_id a 
        INNER JOIN 
        (
            SELECT dish_unicode,b.store_code
            from cmdm.dim_itm_dish a 
            LEFT JOIN cmdm.dim_pub_store_basic b on a.pos_store_id = b.pos_store_id
            where a.ds=MAX_PT('cmdm.dim_itm_dish') and b.ds=MAX_PT('cmdm.dim_pub_store_basic') 
            and b.store_code is not null and a.dish_unicode is not null and a.dish_unicode<>''
            and a.is_delete='N' and dish_name NOT  LIKE '%测试%' AND a.is_sale='Y'
            GROUP BY dish_unicode,b.store_code
        ) b ON a.dish_unicode = b.dish_unicode and a.store_code = b.store_code
    )t2 ON t1.bom_relate_id = t2.bom_relate_id AND t1.store_code = t2.store_code
        AND t1.material_code <> t2.material_code
    WHERE t2.material_code IS NOT NULL
    GROUP BY t1.store_code,
        t1.material_code,
        t2.material_code
)

SELECT *
    -- a.store_code,bp_material_code,
    -- count(distinct case when b.status=0 then b.material_code end) AS type_1,
    -- count(distinct case when b.status=1 then b.material_code end) AS type_2,
    -- SUM(case when b.material_code is null then 1 else 0 end) AS type_3,
    -- case when count(distinct case when b.status=0 then b.material_code end)>0 then 'bom物料集下的其他物料开货'
    --     when count(distinct case when b.status in (1,2) then b.material_code end)>0 then 'bom物料集下的其他物料未正常开货'
    --     when SUM(case when b.material_code is null then 1 else 0 end)>0 then 'bom物料集下的其他物料未配置智能开货'
    -- else '替换物料的其他状态' END data_status
FROM 
    dish_bom a
INNER JOIN 
(
    SELECT store_code,material_code,status
    FROM  alg_prd.ads_material_recommend_num_di AS a
    WHERE a.ds = 'result'
)b ON a.relate_material_code = b.material_code AND a.store_code = b.store_code
where bp_material_code='4003280' and a.store_code='101936'
-- GROUP BY a.store_code,bp_material_code
;



select material_code,material_name
from alg_prd.ads_algo_material_recommend_check_df
WHERE ds >= 2025081611
and material_code in ('4000629','1000407','4001249','4019793')
GROUP BY material_code,material_name


select ds,material_code,material_name,store_name,data_status,replace_material_status
from alg_prd.ads_algo_material_recommend_check_df
WHERE ds >= 2025081611
and material_code='4003280' and store_name='郑州新一店'



SELECT use_date
FROM alg_prd.ads_alg_ieos_marketing_calendar_item_di
WHERE ds=MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_item_di')
GROUP BY use_date


select version,recommendnum,err_log,status
from alg_prd.ads_material_recommend_num_di
WHERE ds >= 20250816
and material_code='4003280' and shopname='郑州新一店'

select ds,fc_list
from alg_prd.dwd_strategy_inputdata_merge_di
WHERE ds >= 2025081611
and material_code='4003280' and shop_name='郑州新一店'


select ds,fc_list
from alg_prd.dwd_strategy_inputdata_remake
WHERE ds >= 2025081611
and material_code='4003280' and pos_store_id='C13352A7D4000000A60000000016E000'


SELECT 
    store_code,
    material_code,
    fc_list ,ds 
FROM alg_prd.ads_forecast_data_fusion_std_fix_di 
WHERE ds >= 20250816 and material_code='4003280' and store_code='101936'

WITH replace_material AS 
(   SELECT
    material_code,MAX(material_group_id) AS material_replace_code
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    GROUP BY material_code
) ,
result AS (
    SELECT * FROM 
    alg_prd.ads_material_recommend_num_di AS a
    WHERE
    ds=20250816 and material_code='4003280' and shopname='郑州新一店'
    limit 100
)
SELECT 
    c1.store_code ,c2.material_replace_code
    ,CASE
        when  SUM(IF(c1.status IN ('0','3'),1,0)) = 1 THEN '正常'
        WHEN SUM(IF(c1.status IN ('0','3'),1,0)) > 1 THEN '替换物料集下多款物料开货'
        WHEN SUM(IF(c1.status IN ('0','3'),1,0)) = 0 AND SUM(c1.material_dish_status) = 0 THEN '正常(菜品下架)'
        ELSE '异常'
    END replace_material_status
FROM result c1 INNER JOIN replace_material c2 ON c1.material_code = c2.material_code
GROUP BY c1.store_code ,c2.material_replace_code


SELECT * from alg_prd.ads_forecast_dish_sale_data_di a 
where store_code='101936' and material_code='4003280' 
and ds>= 20250816

SELECT * from
alg_prd_dev.dwd_material_relate_priority_df
WHERE ds ='2025081611' and material_code='4003280' and store_code='101936'

SELECT * from alg_prd_dev.dwd_forecast_dish_sale_data_di a 
where store_code='101936' and material_code='4003280' and type='dish'
and ds>= 2025081811

SELECT * from
alg_prd.dwd_forecast_dish_sale_data_di
WHERE ds >= 20250818 and type='dish'
and material_code='4003280' and store_code='101936'


SELECT store_code,material_code,dish_unicode,materia_relate_id 
    FROM alg_prd.dwd_material_relate_priority_df
WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
AND rn = 1 and material_code='4003280' and store_code='101936'

SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a 
                    WHERE ds > '${bizdate}'
                    AND ds <= '${bizdate_8}'
                    AND model = 'final' and store_code='101936' and dish_code='10020051'

alg_prd.dwd_forecast_dish_sale_data_di

dwd_forecast_dish_sale_data_di












