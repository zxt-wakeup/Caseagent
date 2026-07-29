--odps sql 
--********************************************************************--
--创建时间:2025-04-23 16:25:26
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH dish_off as (
    with relate_id AS 
    (SELECT 
        store_code
        ,relate.material_code
        ,dish_code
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
        WHERE ds=MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        ) relate
    ON  bom_relate.bom_relate_id = relate.bom_relate_id
    GROUP BY 
     store_code,relate.material_code,dish_code)
    ,dish_bom as (
        SELECT 
            t1.store_code,
            t1.dish_code,
            t1.material_code,
            is_delete,is_sale
        FROM 
        (
            SELECT 
            a.store_code,a.material_code,a.dish_code,is_delete,is_sale
            FROM relate_id a 
            INNER JOIN 
            (
                SELECT b.store_code,dish_code,is_delete,is_sale
                from cmdm.dim_itm_dish a 
                LEFT JOIN cmdm.dim_pub_store_basic b on a.pos_store_id = b.pos_store_id
                where a.ds=MAX_PT('cmdm.dim_itm_dish') and b.ds=MAX_PT('cmdm.dim_pub_store_basic') 
                and b.store_code is not null and a.dish_unicode is not null and a.dish_unicode<>'' 
                and dish_name NOT LIKE '%测试%' 
                GROUP BY b.store_code,dish_code,is_delete,is_sale
            ) b ON a.dish_code = b.dish_code and a.store_code = b.store_code
        )t1
        GROUP BY t1.store_code,t1.material_code,t1.dish_code,is_delete,is_sale
    )
    ,task_record_detail_dish_off AS (
        SELECT 
            t1.dish_code,t1.shop_id,t2.store_code,t2.material_code,dish_off_status
        FROM 
        (
            SELECT a.dish_code
                ,a.shop_id
                ,st.store_code
                ,a.detail_type
                ,a.status
                ,case when status in (2,11,6) THEN '菜品下架完成'
                    when status in (21) THEN '菜品下架中' END dish_off_status
                ,create_time_dt
                FROM    (
                SELECT  shop_id
                        ,status
                        ,dish_code
                        ,dr
                        ,detail_type
                        ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                        ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
                FROM    udi.src_ipms_wf_task_record_detail_di 
                WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                AND     dr = 'N'
                AND     dish_code IS NOT NULL AND dish_code<>''
                ) AS a
                LEFT JOIN cmdm.dim_pub_store_basic AS st  
                    ON a.shop_id = st.pos_store_id
                WHERE rn=1 
                    and status in (2,11,6,21)
                    and detail_type IN ('SC23','21','08') and st.store_code is NOT NULL  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                    AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-7,'dd'),'yyyymmdd')
        )t1
        LEFT JOIN dish_bom t2 ON t1.dish_code=t2.dish_code and t1.store_code=t2.store_code
    )
    ,task_record_detail_dish_on AS (
        SELECT 
            t1.dish_code,t1.shop_id,t2.store_code,t2.material_code,dish_on_status
        FROM 
        (
            SELECT a.dish_code
                ,a.shop_id
                ,st.store_code
                ,a.detail_type
                ,a.status
                ,case when status in (2,11,6) THEN '菜品上架完成'
                    when status in (21) THEN '菜品上架中' END dish_on_status
                ,create_time_dt
                FROM    (
                SELECT  shop_id
                        ,status
                        ,dish_code
                        ,dr
                        ,detail_type
                        ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                        ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
                FROM    udi.src_ipms_wf_task_record_detail_di 
                WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                AND     dr = 'N'
                AND     dish_code IS NOT NULL AND dish_code<>''
                ) AS a
                LEFT JOIN cmdm.dim_pub_store_basic AS st  
                    ON a.shop_id = st.pos_store_id
                WHERE rn=1 
                    and status in (2,11,6,21)
                    and detail_type IN ('01','03','04','06','10','20','SC24') and st.store_code is NOT NULL  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                    AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
        )t1
        LEFT JOIN dish_bom t2 ON t1.dish_code=t2.dish_code and t1.store_code=t2.store_code
    )

    SELECT 
        a.store_code,a.material_code,a.dish_off_status,
        COLLECT_SET(b.dish_code) AS dish_code_list
    FROM 
    task_record_detail_dish_off a
    LEFT JOIN (
        SELECT store_code,material_code,dish_code 
        from
        (
            select store_code,material_code,dish_code 
            from dish_bom
            WHERE is_delete='N' and is_sale='Y'
            GROUP BY store_code,material_code,dish_code
            UNION 
            select store_code,material_code,dish_code 
            from task_record_detail_dish_on
            GROUP BY store_code,material_code,dish_code
        )t GROUP BY store_code,material_code,dish_code 
    ) b ON a.material_code=b.material_code and a.store_code=b.store_code and a.dish_code<>b.dish_code
    -- LEFT ANTI JOIN (select dish_code from task_record_detail_dish_off group by dish_code) c 
    -- ON c.dish_code=b.dish_code
    WHERE a.material_code IS NOT NULL 
    GROUP BY a.store_code,a.material_code,a.dish_off_status
    -- HAVING SIZE(dish_code_list)=0
)

SELECT * 
from dish_off
where material_code='4700060' and store_code='101665'

with relate_id AS 
    (SELECT 
        store_code
        ,relate.material_code
        ,dish_code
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
        WHERE ds=MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        ) relate
    ON  bom_relate.bom_relate_id = relate.bom_relate_id
    GROUP BY 
     store_code,relate.material_code,dish_code)
    ,dish_bom as (
        SELECT 
            t1.store_code,
            t1.dish_code,
            t1.material_code,
            is_delete,is_sale
        FROM 
        (
            SELECT 
            a.store_code,a.material_code,a.dish_code,is_delete,is_sale
            FROM relate_id a 
            INNER JOIN 
            (
                SELECT b.store_code,dish_code,is_delete,is_sale
                from cmdm.dim_itm_dish a 
                LEFT JOIN cmdm.dim_pub_store_basic b on a.pos_store_id = b.pos_store_id
                where a.ds=MAX_PT('cmdm.dim_itm_dish') and b.ds=MAX_PT('cmdm.dim_pub_store_basic') 
                and b.store_code is not null and a.dish_unicode is not null and a.dish_unicode<>'' 
                and dish_name NOT LIKE '%测试%' 
                GROUP BY b.store_code,dish_code,is_delete,is_sale
            ) b ON a.dish_code = b.dish_code and a.store_code = b.store_code
        )t1
        GROUP BY t1.store_code,t1.material_code,t1.dish_code,is_delete,is_sale
    )
    ,task_record_detail_dish_off AS (
        SELECT 
            t1.dish_code,t1.shop_id,t2.store_code,t2.material_code,dish_off_status
        FROM 
        (
            SELECT a.dish_code
                ,a.shop_id
                ,st.store_code
                ,a.detail_type
                ,a.status
                ,case when status in (2,11,6) THEN '菜品下架完成'
                    when status in (21) THEN '菜品下架中' END dish_off_status
                ,create_time_dt
                FROM    (
                SELECT  shop_id
                        ,status
                        ,dish_code
                        ,dr
                        ,detail_type
                        ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                        ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
                FROM    udi.src_ipms_wf_task_record_detail_di 
                WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                AND     dr = 'N'
                AND     dish_code IS NOT NULL AND dish_code<>''
                ) AS a
                LEFT JOIN cmdm.dim_pub_store_basic AS st  
                    ON a.shop_id = st.pos_store_id
                WHERE status in (2,11,6,21)
                    and detail_type IN ('SC23','21','08') and st.store_code is NOT NULL  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                    AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-7,'dd'),'yyyymmdd')
        )t1
        LEFT JOIN dish_bom t2 ON t1.dish_code=t2.dish_code and t1.store_code=t2.store_code
    )
    ,task_record_detail_dish_on AS (
        SELECT 
            t1.dish_code,t1.shop_id,t2.store_code,t2.material_code,dish_on_status
        FROM 
        (
            SELECT a.dish_code
                ,a.shop_id
                ,st.store_code
                ,a.detail_type
                ,a.status
                ,case when status in (2,11,6) THEN '菜品上架完成'
                    when status in (21) THEN '菜品上架中' END dish_on_status
                ,create_time_dt
                FROM    (
                SELECT  shop_id
                        ,status
                        ,dish_code
                        ,dr
                        ,detail_type
                        ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                        ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
                FROM    udi.src_ipms_wf_task_record_detail_di 
                WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                AND     dr = 'N'
                AND     dish_code IS NOT NULL AND dish_code<>''
                ) AS a
                LEFT JOIN cmdm.dim_pub_store_basic AS st  
                    ON a.shop_id = st.pos_store_id
                WHERE rn=1 
                    and status in (2,11,6,21)
                    and detail_type IN ('01','03','04','06','10','20','SC24') and st.store_code is NOT NULL  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                    AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
        )t1
        LEFT JOIN dish_bom t2 ON t1.dish_code=t2.dish_code and t1.store_code=t2.store_code
    )

SELECT 
from task_record_detail_dish_off


SELECT 
        a.store_code,a.material_code,a.dish_off_status,
        COLLECT_SET(b.dish_code) AS dish_code_list
    FROM 
    task_record_detail_dish_off a
    LEFT JOIN (
        SELECT store_code,material_code,dish_code 
        from
        (
            select store_code,material_code,dish_code 
            from dish_bom
            WHERE is_delete='N' and is_sale='Y'
            GROUP BY store_code,material_code,dish_code
            UNION 
            select store_code,material_code,dish_code 
            from task_record_detail_dish_on
            GROUP BY store_code,material_code,dish_code
        )t GROUP BY store_code,material_code,dish_code 
    ) b ON a.material_code=b.material_code and a.store_code=b.store_code and a.dish_code<>b.dish_code
    LEFT ANTI JOIN (select dish_code from task_record_detail_dish_off group by dish_code) c 
    ON c.dish_code=b.dish_code
    WHERE a.material_code IS NOT NULL 
    GROUP BY a.store_code,a.material_code,a.dish_off_status
    HAVING SIZE(dish_code_list)=0

SELECT 
* 
from task_record_detail_dish_off
where material_code='4700060' and store_code='101665'


10020069

SELECT  shop_id
        ,status
        ,dish_code
        ,dr
        ,detail_type
        ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
        ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
FROM    udi.src_ipms_wf_task_record_detail_di 
WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
AND     dr = 'N'
AND     dish_code IS NOT NULL AND dish_code<>'' and shop_id='C13353818C000000A60000000016E000'
and dish_code in ('03010184',
'10020069',
'14010031',
'14020218',
'14020218',
'90005518')


SELECT b.store_code,dish_code,is_delete,is_sale
from cmdm.dim_itm_dish a 
LEFT JOIN cmdm.dim_pub_store_basic b on a.pos_store_id = b.pos_store_id
where a.ds=MAX_PT('cmdm.dim_itm_dish') and b.ds=MAX_PT('cmdm.dim_pub_store_basic') 
and b.store_code is not null and a.dish_unicode is not null and a.dish_unicode<>'' 
and dish_name NOT LIKE '%测试%' and dish_code in ('14010031', '90005518') and store_code=''
GROUP BY b.store_code,dish_code,is_delete,is_sale