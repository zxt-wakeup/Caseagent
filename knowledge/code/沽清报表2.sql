--odps sql 
--********************************************************************--
--创建时间:2025-06-03 16:19:07
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
DROP TABLE fy004;
CREATE TABLE fy004 LIFECYCLE 10 AS
SELECT 
a.*
,b.max_qty
,b.beginning_inventory
,b.recommendnum_hc
,c.trans_inventory_all
FROM 
( 
    SELECT 
    * 
    FROM alg_prd.ads_sellout_sealstock_index_di
    WHERE ds >=TO_CHAR(DATE_SUB(CURRENT_DATE(), 7), 'yyyymmdd')  
) a 
INNER JOIN alg_prd.ads_algo_material_recommend_check_df b 
ON a.material_code = b.material_code AND a.store_code = b.store_code AND a.adb_time = substr(b.ds, 1, 8)
 and substr(b.ds, 9, 2) = '11'
LEFT JOIN alg_prd.ads_algo_material_recommend_check_df c
ON a.material_code = c.material_code AND a.store_code = c.store_code AND a.adb_time = TO_CHAR(DATE_ADD(TO_DATE(substr(c.ds, 1, 8), 'yyyymmdd'), 1), 'yyyymmdd')
 AND substr(c.ds, 9, 2) = '11';

WITH 
sellout as (
    SELECT *
    FROM fy004
)
------菜品下架
,dish_off AS (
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
)
---------------- 门店物料无其他菜品
,material_code_dish_cnt as (
    SELECT a.store_code,a.material_code,COLLECT_SET(b.dish_code) dish_list,SIZE(COLLECT_SET(b.dish_code)) AS dish_cnt
    FROM sellout a
    LEFT JOIN alg_prd.ads_alg_dish_bom b
        ON a.material_code = b.material_code 
            AND a.store_code=b.store_code AND a.dish_code!=b.dish_code
    WHERE b.ds = MAX_PT('alg_prd.ads_alg_dish_bom')
    GROUP BY a.material_code,a.store_code
    HAVING dish_cnt=0
)
,safe_day as (
    select 
        REPLACE(matnr,'00000000000','') material_code ,mhdhb
    from 
    udi.src_chain_mara_df
    WHERE ds = MAX_PT('udi.src_chain_mara_df') and mhdhb<=3 and mandt = '800'
)
,dish_on as (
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
                    AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-3,'dd'),'yyyymmdd')
)
,change_record as (
    SELECT 
        st.store_code,a.material_code,ds,ROUND(SUM(ABS(NVL(change_amount,0))),2) AS qty
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a
    LEFT JOIN cmdm.dim_pub_store_basic AS st on a.shop_id=st.pos_store_id
    WHERE a.ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df') and st.ds= MAX_PT('cmdm.dim_pub_store_basic')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-7,'dd')
    GROUP BY 
        a.shop_id,a.material_code,ds
)
,reason_7 as (
    with order_freq as (
        SELECT 
        store_code,
        material_code,
        date_str,
        ROW_NUMBER() OVER(PARTITION BY store_code,material_code ORDER BY date_str) AS pos
        FROM 
        (
            SELECT 
                st.store_code,
                material_code,
                TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')  date_str
                FROM 
                alg_prd.ads_scm_order_freq_conf_df a
                LEFT JOIN cmdm.dim_pub_store_basic AS st 
                on a.pos_store_id=st.pos_store_id
            WHERE  st.ds= MAX_PT('cmdm.dim_pub_store_basic')
                and SUBSTR(hs,1,8) >= TO_CHAR(DATE_SUB(CURRENT_DATE(), 14), 'yyyymmdd')  and SUBSTR(hs,9,2)='11'
            GROUP BY st.store_code,
                material_code,
                TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')
        )t
    )

    SELECT 
        a.store_code,a.material_code
    FROM 
    change_record a
    INNER JOIN 
    (
        SELECT 
        *
        FROM (
            SELECT adb_time,a.store_name,a.store_code,a.dish_code,a.dish_name,a.material_name,a.material_code,a.max_qty,a.sell_num_hight,b.date_str,
                ROW_NUMBER() OVER (PARTITION BY a.store_code,a.material_code ORDER BY b.date_str desc) AS rn
            FROM fy004 a 
            LEFT JOIN order_freq b 
            ON a.store_code = b.store_code AND a.material_code = b.material_code
            where a.adb_time>b.date_str
        )t 
        where rn=1
    ) b ON  a.store_code=b.store_code and a.material_code=b.material_code and a.date_str=b.ds
    where (qty > 1.5 * a.sell_num_hight) or qty>max_qty
    GROUP BY  a.store_code,a.material_code
)

SELECT 
    adb_time,
    t1.store_code,
    t1.dish_code,
    t1.material_code,
    CASE WHEN 
        DATEDIFF(TO_DATE(cancle_time,'yyyy-mm-dd hh:mi:ss'),TO_DATE(create_time,'yyyy-mm-dd hh:mi:ss'),'mi')<=15 THEN '门店误操作'
    WHEN t2.dish_code is not null and t3.dish_list is not null THEN '售完下架'
    WHEN t4.material_code is not null THEN '日清菜品'
    WHEN t1.sell_num_low=t1.sell_num_high AND t5.dish_code is not null THEN '门店-延迟上架'
    WHEN t1.shop_order_type='门店减量' and (t1.beginning_inventory+t1.recommendnum_hc)>t6.qty and ((t1.beginning_inventory+t1.trans_inventory_all)<=t6.qty) THEN '门店-门店减量'
    WHEN t7.material_code is not null THEN '正向销售波动'
    ELSE '其他' END AS reason
FROM fy004 t1 
LEFT JOIN dish_off t2 ON t1.store_code=t2.store_code AND t1.dish_code=t2.dish_code AND t1.adb_time<=t2.create_time_dt
LEFT JOIN material_code_dish_cnt t3 ON t1.store_code=t3.store_code AND t1.material_code=t3.material_code
LEFT JOIN safe_day t4 ON t1.material_code=t4.material_code
LEFT JOIN dish_on t5 ON t1.store_code=t5.store_code AND t1.dish_code=t5.dish_code AND t1.adb_time>=t5.create_time_dt
LEFT JOIN change_record t6 ON t1.store_code=t6.store_code AND t1.material_code=t6.material_code AND t1.adb_time=t6.ds
LEFT JOIN reason_7 t7 ON t1.store_code=t7.store_code AND t1.material_code=t7.material_code



-- SELECT material_name,material_base_unit_name,recommendnum,recommendnum_hc,recommendnum_1
-- FROM  alg_prd.ads_algo_material_recommend_check_df
-- WHERE ds=MAX_PT('alg_prd.ads_algo_material_recommend_check_df')



            



SELECT 
            st.store_code,
            material_code,
            TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')  date_str
            FROM 
            alg_prd.ads_scm_order_freq_conf_df a
            LEFT JOIN cmdm.dim_pub_store_basic AS st 
            on a.pos_store_id=st.pos_store_id
        WHERE  st.ds= MAX_PT('cmdm.dim_pub_store_basic')
            and SUBSTR(hs,1,8) >= TO_CHAR(DATE_SUB(CURRENT_DATE(), 14), 'yyyymmdd')  and SUBSTR(hs,9,2)='11'
            and st.store_code='100716' and material_code='1013257'