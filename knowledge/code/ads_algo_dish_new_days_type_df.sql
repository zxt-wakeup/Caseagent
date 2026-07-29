--odps sql 
--********************************************************************--
--创建时间:2025-03-19 15:47:16
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH store AS 
(
SELECT 
        a.store_code,a.store_name,a.pos_store_id,
        NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id
        ,code
        ,a.city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b 
    ON NVL(s.sap_new_code,a.sap_store_id) = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,material AS 
(
    SELECT   a.pos_store_id
            ,a.shop_name
            ,a.material_code
            ,a.material_name
            ,b.store_code
            ,b.code as customer_code
    FROM    alg_prd.ads_openstore_material_df A
    left JOIN store b
    ON      a.pos_store_id = b.pos_store_id
    WHERE   ds = MAX_PT('alg_prd.ads_openstore_material_df') 
    GROUP BY a.pos_store_id,a.shop_name,a.material_code,a.material_name,b.store_code,b.code
),
 table1 AS 
(
    SELECT  dish_updown_type
            ,updown_time
            ,process_type
            ,store_code 
            ,store_name 
            ,dish_code 
            ,dish_name 
            ,material_code
            ,material_name
            ,SUBSTRING(ds, 1, 8)
    FROM    alg_prd.ads_open_dish_off_di
    where SUBSTRING(ds, 1, 8) >=  TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-14,'dd'),'yyyymmdd')
    --select   TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), -5,'dd'),'yyyymmdd')
    AND     dish_updown_type = '门店上架'
)
,ranked AS (
    SELECT 
        *,
        ROW_NUMBER() OVER (
            PARTITION BY store_code, material_code
            ORDER BY updown_time DESC
        ) as rn
    FROM 
        table1
)
,rank1 as (
    select * from ranked where rn = 1
    )
,
table_day AS  -- 售卖天数
(
    SELECT  store_code
            ,store_name
            ,dish_code
            ,dish_name
            ,dish_dd
    FROM    alg_prd.src_feishu_dwd_dish_new_df
    WHERE   ds = MAX_PT('alg_prd.src_feishu_dwd_dish_new_df')
)
------门店区域BOM
, md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,st AS (
    SELECT --门店
        md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_code = md.pos_store_id
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
) 
,dish_material as (SELECT store_code,dish_code,material_code
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom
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
                AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1
GROUP BY store_code,dish_code,material_code)
,table2 as (SELECT sub.store_code,
       sub.store_name,
       sub.dish_code,
       sub.dish_name,
       sub.dish_dd,
       sub.material_code
FROM (
    SELECT a.store_code,
           a.store_name,
           a.dish_code,
           a.dish_name,
           a.dish_dd,
           b.material_code,
           ROW_NUMBER() OVER (PARTITION BY a.store_code, b.material_code ORDER BY a.dish_dd ASC) AS rn
    FROM table_day a
    LEFT JOIN dish_material b
    ON a.dish_code = b.dish_code
       AND a.store_code = b.store_code
) AS sub
WHERE sub.rn = 1)


---------------
,result as  (select 
        a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,b.dish_updown_type
        ,b.updown_time
        ,b.process_type
        ,b.store_name 
        ,b.dish_code 
        ,b.dish_name 
from material a
left join rank1 b
on a.store_code = b.store_code
and a.material_code = b.material_code
)

,result1 as(
    select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,a.dish_updown_type
        ,a.updown_time
        ,a.process_type
        ,t2.dish_dd
        ,a.dish_code
        ,a.dish_name
from result a
left join table2 t2
on a.store_code = t2.store_code
and a.material_code = t2.material_code
)
 ,result2 as (
    SELECT 
    r.dish_updown_type,
    r.updown_time,
    r.process_type,
    r.pos_store_id,
    r.shop_name,
    r.dish_name,
    r.dish_code,
    r.material_code,
    r.material_name,
    r.store_code,
    r.dish_dd,
    CASE 
        when DATEDIFF(
            TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
            TO_DATE(updown_time)) < 0 THEN '未上架'
        when DATEDIFF(
            TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
            TO_DATE(updown_time)) BETWEEN 0 AND 3 THEN '0-3天'
        when DATEDIFF(
            TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
            TO_DATE(updown_time)) BETWEEN 3 AND 7 THEN '3-7天'
        when DATEDIFF(
            TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
            TO_DATE(updown_time)) BETWEEN 7 AND 14 THEN '7-14天'
        when DATEDIFF(
            TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
            TO_DATE(updown_time)) >= 15 THEN '>=15天'
        ELSE NULL
    END AS dish_new_online_dd
FROM 
    result1 r   
  )
  
INSERT OVERWRITE TABLE alg_prd.ads_algo_dish_new_days_type_df PARTITION (ds = '${todayhh}')
  select a.pos_store_id,
        a.store_code,
        a.material_code,
        a.material_name,
        a.updown_time,
        a.dish_updown_type,
        a.dish_dd,                  --新品已售天数
        a.dish_new_online_dd,       --新品上线天数
        b.is_new_type                --新品类型：1有销售记录，2有对标品，3纯新品
        from result2 a
        left join (
                select store_code,material_code,material_name,is_type as is_new_type,if_buffer
                from alg_prd.dwd_dishnew_bom_material_df
                where ds=MAX_PT('alg_prd.dwd_dishnew_bom_material_df')
                ) b
        on a.store_code=b.store_code
        and a.material_code=b.material_code
;


