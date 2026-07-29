--odps sql 
--********************************************************************--
--创建时间:2025-04-01 10:11:07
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
),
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
    GROUP BY t1.store_code,
        t1.material_code,
        t2.material_code
)
SELECT *
FROM 
dish_bom a
where a.bp_material_code='4052920' and a.store_code='117669'
;