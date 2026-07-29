--odps sql 
--********************************************************************--
--创建时间:2025-05-26 10:00:29
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM (
SELECT 
    *,ROW_NUMBER() OVER (PARTITION BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code ORDER BY ds desc) AS rn
FROM 
alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di t1
WHERE ds=MAX_PT('alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di')
)t where rn>1


SELECT reason_level_2,count(1)
FROM (
SELECT 
    *,ROW_NUMBER() OVER (PARTITION BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code ORDER BY ds desc) AS rn
FROM 
alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di t1
WHERE ds=MAX_PT('alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di')
)t 
GROUP BY reason_level_2


SELECT 
*
FROM 
alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di
WHERE ds=MAX_PT('alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di')
AND store_name='西安六十二店' AND material_code ='4028523'


SELECT 
FROM alg_prd.dwd_algo_material_grading_wi a 
GROUP BY 

SELECT *
FROM 
alg_prd.src_feishu_sellout_sealstock_attribution_config_df
WHERE ds =MAX_PT('alg_prd.src_feishu_sellout_sealstock_attribution_config_df')

SELECT *
FROM alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di
where ds>=20250529 
    AND store_name='安庆一店' and material_code='4030795'


select 
            REPLACE(matnr,'00000000000','') material_code ,mhdhb
        from 
        udi.src_chain_mara_df
        WHERE ds = MAX_PT('udi.src_chain_mara_df') and mhdhb<=3 and mandt = '800' and REPLACE(matnr,'00000000000','')='4501306'


SELECT *,DATEDIFF(TO_DATE(cancle_time,'yyyy-mm-dd hh:mi:ss'),TO_DATE(create_time,'yyyy-mm-dd hh:mi:ss'),'mi')
FROM alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di
where ds in (20250605,20250606,20250607)
 AND store_name='百色一店' AND material_code='4047572'

SELECT 
    *,
    TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')  date_str
    FROM 
    alg_prd.ads_scm_order_freq_conf_df a
    LEFT JOIN cmdm.dim_pub_store_basic AS st 
    on a.pos_store_id=st.pos_store_id
WHERE  st.ds= MAX_PT('cmdm.dim_pub_store_basic')
    and SUBSTR(hs,1,8) >= TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 14), 'yyyymmdd')  and SUBSTR(hs,9,2)='10'
    and TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')=SUBSTR(hs,1,8) 
    and store_name='百色一店'

SELECT 
    st.store_code,
    material_code,hs,
    TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')  date_str
    FROM 
    alg_prd.ads_scm_order_freq_conf_df a
    LEFT JOIN cmdm.dim_pub_store_basic AS st 
    on a.pos_store_id=st.pos_store_id
WHERE  st.ds= MAX_PT('cmdm.dim_pub_store_basic')
    and SUBSTR(hs,1,8) >= TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 14), 'yyyymmdd')  and SUBSTR(hs,9,2)='11'
    and TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')=SUBSTR(hs,1,8) 
    and store_name='百色一店' AND material_code='4047572'
GROUP BY st.store_code,
    material_code,hs,
    TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')


    AND store_name='安庆一店' and material_code='4030795'



SELECT adb_time,store_name,dish_code,dish_name,material_code,material_name,create_time,cancle_time,real_inventory_hc_adb_time,date_str,material_replace_code_hc_adb_time,reason_level_1,reason_level_2
FROM alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di
where ds=20250529 
ORDER BY store_name,material_code


SELECT 
FROM 
(
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY store_code,dish_code,adb_time ORDER BY adb_time DESC ) AS rn
    FROM alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di
    where ds>=20250530
)t1


SELECT *,
        DENSE_RANK() OVER (PARTITION BY store_name,dish_name,adb_time ORDER BY cancle_time DESC ) AS rn
    FROM alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di
    where ds>=20250530 and dish_code='90003728'


SELECT 
            *
        FROM alg_prd.ads_sellout_sealstock_index_di a
        WHERE ds in ('20250601','20250602') --ds='${t_2}' 
            AND igno_gongyinglian='不剔除' and shop_order_type!='无推荐' and dish_code='90003728' and store_name='广州三十六店'




DROP TABLE fy004;
CREATE TABLE fy004 LIFECYCLE 10 AS
SELECT 
a.*,
b.max_qty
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


SELECT 
    CASE WHEN 
        DATEDIFF(TO_DATE(cancle_time,'yyyy-mm-dd hh:mi:ss'),TO_DATE(create_time,'yyyy-mm-dd hh:mi:ss'),'mi')<=15 THEN '门店误操作'
    WHEN 
    ELSE '其他'
FROM fy004


SELECT 
* 
FROM alg_prd.src_feishu_sellout_sealstock_attribution_config_df
WHERE ds =MAX_PT('alg_prd.src_feishu_sellout_sealstock_attribution_config_df')


SELECT *
from cmdm.dim_itm_dish 
WHERE ds=MAX_PT('cmdm.dim_itm_dish') AND dish_code='90006249'



-- 1 剔除实时库存为0的物料
-- 2 多物料实时库存相同and实时库存大于0 只保留一条
-- 3 同一家门店，同一个菜品，同一个业务日期多次操作沽清 保留时间最晚的一条


WITH sellout AS (
    SELECT a.*,
        st.store_code,
        st.pos_store_id
    FROM 
    (
        SELECT *
        FROM 
        (
            SELECT *
            ,ROW_NUMBER() OVER (PARTITION BY store_name,dish_name,adb_time 
                        ORDER BY create_time DESC) AS rn_adb_time
            FROM 
            (
                SELECT *
                    ,ROW_NUMBER() OVER (PARTITION BY store_name,dish_name,material_code 
                        ORDER BY real_inventory DESC) AS rn_real_inventory
                FROM 
                alg_prd.ads_sellout_sealstock_index_di
                WHERE ds >=TO_CHAR(DATE_SUB(CURRENT_DATE(), 7), 'yyyymmdd')  
                  AND nvl(real_inventory,0)!=0
            )t1 WHERE rn_real_inventory=1
        )t2 WHERE rn_adb_time=1
    )a
    LEFT JOIN cmdm.dim_pub_store_basic AS st  
        ON a.store_name = st.store_name
    INNER JOIN 
    (
        SELECT shop_id 
        FROM alg_prd.src_scm_white_list_common_configuration_shop_df
        WHERE ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
            AND dr = 'N'
        GROUP BY shop_id
    )white ON st.pos_store_id=white.shop_id
    WHERE rn_real_inventory=1 AND rn_adb_time=1 and st.ds=MAX_PT('cmdm.dim_pub_store_basic')
)
SELECT adb_time AS "沽清日期",
    manager_region_name AS "大区经理",
    prov_name AS "省份",
    city_name AS "城市",
    store_name AS "门店名称",
    buss_status_descr AS "营业状态",
    dish_type_name1 AS "菜品大类",
    dish_type_name2 AS "菜品小类",
    dish_code AS "菜品编码",
    dish_name AS "菜品名称",
    employ_name AS "操作人",
    create_time AS "沽清时间",
    cancle_time AS "沽清结束时间",
    shop_close_pici AS "门店结束营业批次",
    igno_gongyinglian AS "进销存逻辑剔除",
    material_code AS "物料编码",
    material_name AS "物料名称",
    parent_category_name AS "物料分类",
    category_name AS "物料子类名称",
    storage_mode_label AS "温区",
    order_data AS "订单日期",
    order_date_recommend AS "订货日算法推荐量",
    order_date_recommend_byyy AS "订货日运营推荐量",
    order_date_real_order AS "订货日实际下单量",
    shop_order_type AS "门店操作分类",
    real_inventory AS "实时库存",
    sell_num_low AS "低峰销量",
    sell_num_hight AS "高峰销量",
    trans_inventory_all_real AS "实时在途",
    trans_inventory_today AS "今日在途",
    reduce_last1 AS "昨日出库",
    reduce_last1_sellout_time AS "业务日期实际出库",
    real_inventory_sellout_time AS "业务日期实时库存"
from sellout

-----------------------------------------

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
        AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd'),'yyyymmdd')
)
---------------- 门店物料无其他菜品
,material_code_dish_cnt as (
    SELECT a.material_code,SIZE(COLLECT_SET(b.dish_code)) AS dish_cnt
    FROM sellou a
    LEFT JOIN alg_prd.ads_alg_dish_bom b
        ON a.material_code = b.material_code 
            AND a.store_code=b.store_code AND a.dish_code!=b.dish_code
    WHERE b.ds = MAX_PT('alg_prd.ads_alg_dish_bom')
    GROUP BY a.material_code
    HAVING dish_cnt=0
)
------------------沽清时间对应的最近开货日
,order_freq as (
    WITH base AS (
        SELECT 
        pos_store_id,
        material_code,
        split(translate(order_date, '[]"', ''), ',') AS date_array,
        hs
        FROM 
        alg_prd.ads_scm_order_freq_conf_df
        WHERE hs = MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
    )
    ,exploded AS (
    SELECT 
        pos_store_id,
        material_code,
        pos,
        date_str
    FROM 
        base
    LATERAL VIEW posexplode(date_array) t AS pos, date_str
    )
    SELECT * from exploded
)
,safe_day as (
    SELECT material_code,MAX(safe_day) AS safe_day
    FROM alg_prd.ads_supply_scm_material_safe_day_view_df AS e   
    WHERE  e.ds = MAX_PT('alg_prd.ads_supply_scm_material_safe_day_view_df')
    GROUP BY material_code
)

SELECT
a.*,c.date_str
FROM sellou a 
LEFT JOIN order_freq b 
ON a.adb_time=b.date_str and a.pos_store_id = b.pos_store_id AND a.material_code = b.material_code
LEFT JOIN order_freq c 
ON (b.pos-1) = c.pos and a.pos_store_id = c.pos_store_id AND a.material_code = c.material_code

;







SELECT a.*
    ,b.dish_off_status
    ,if(b.dish_off_status IS NOT NULL,1,0) AS is_dish_off
    ,if(c.dish_cnt IS NOT NULL,1,0) AS material_no_other_dish
    ,d2.date_str as pre_date
FROM sellou a
LEFT JOIN dish_off b 
    ON a.store_code = b.store_code AND a.dish_code = b.dish_code AND a.adb_time>=create_time_dt
        AND create_time_dt<=TO_CHAR(DATEADD(TO_DATE(a.adb_time,'yyyymmdd'),7,'dd'),'yyyymmdd')
LEFT JOIN material_code_dish_cnt c
    ON a.material_code = c.material_code
LEFT JOIN order_freq d1
    ON a.pos_store_id = d1.pos_store_id AND a.material_code = d1.material_code
      AND a.adb_time=d1.date_str
LEFT JOIN order_freq d2 
    ON a.pos_store_id = d2.pos_store_id AND a.material_code = d2.material_code
      AND (d1.pos-1)=d2.pos
;



SELECT * FROM alg_prd.src_scm_white_list_common_configuration_shop_df
WHERE ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')