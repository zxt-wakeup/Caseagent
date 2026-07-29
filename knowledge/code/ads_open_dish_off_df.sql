--odps sql 
--********************************************************************--
--创建时间:2025-11-24 18:49:15
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

----------下架
WITH md AS (SELECT store_code,store_old_code,pos_store_id,store_name,NVL(city_code,1) AS city_id,1 AS cou
         FROM argo_2.ads_algo_gyl_base_organization_day_df
         where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
         and nation_code = 'CHN'
)
,st AS (
    SELECT --门店
        md.pos_store_id,md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_code = md.pos_store_id
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code IN ('SFWM','POS','315')
    AND a.dr ='N')
,ct AS (SELECT --城市
        md.pos_store_id,md.store_code,bom_relate_id,dish_code,md.store_name
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code IN ('SFWM','POS','315')
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.pos_store_id,md.store_code,bom_relate_id,dish_code,md.store_name
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code IN ('SFWM','POS','315')
    AND a.dr ='N')
,d_bom AS (
    SELECT pos_store_id,store_code,store_name,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT pos_store_id,store_code,store_name,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT pos_store_id,store_code,store_name,bom_relate_id,dish_code,rn FROM cou
)

SELECT * FROM d_bom
group by store_name
,
tb_fgd AS (
    SELECT pos_store_id,dish_code,material_code,material_name,standard_name,stock_usage
        ,stock_unit_code,stock_unit --物料单位
        ,dish_unicode,standard_relate_id,materia_relate_id,priority
        ,re_name
    FROM (
        SELECT a.pos_store_id,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,c.re_name
                    ,ROW_NUMBER() OVER(PARTITION BY a.pos_store_id,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
        FROM (
            SELECT 
                pos_store_id,bom_relate_id,dish_code
                ,ROW_NUMBER() OVER(PARTITION BY pos_store_id,dish_code ORDER BY rn DESC) rn 
            FROM d_bom
        ) a 
        INNER JOIN (
            SELECT 
                bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                ,priority
            FROM udi.src_aidish_pro_bom_stock_consume_df 
            WHERE ds =  MAX_PT ( 'udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
        ) b
        ON  a.bom_relate_id = b.bom_relate_id
        LEFT JOIN (
            SELECT 
                bom_relate_id,relate_id,WM_CONCAT(DISTINCT ',',material_name) AS re_name
            FROM udi.src_ipms_pro_bom_material_df
            WHERE ds =  MAX_PT ( 'udi.src_ipms_pro_bom_material_df') 
                AND dr ='N'
            GROUP BY bom_relate_id,relate_id
        ) c
        ON  a.bom_relate_id = c.bom_relate_id
            AND b.materia_relate_id = c.relate_id
        WHERE a.rn = 1
            -- AND b.rn = 1
    )
    WHERE rn1 = 1
)


,
-----开货配置店物料
tb AS (
    select pos_store_id,material_code
    from argo_2.dwd_jxc_store_material_base_df
    where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
    group by pos_store_id,material_code
)
