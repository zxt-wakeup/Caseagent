--odps sql 
--********************************************************************--
--创建时间:2023-08-30 10:10:13
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with flow as (
  SELECT  sap_store_id,store_name
  ,material_code
,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
,SUM(change_amount) as change_amount
        ,SUM(ABS(if(change_amount<0,change_amount,0))) as out_amount
FROM    udi.ods_chain_scm_material_change_record_df t1
join store t2  on shop_id = t2.pos_store_id
WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
and change_time >='2023-07-31 23:00:00' and change_time <='2023-08-04 12:00:00'
GROUP BY sap_store_id,store_name
,material_code
,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
)
,tp AS
(
  SELECT t1.material_code,parent_category_name,material_name
  FROM udi.ods_chain_scm_material_category_rel_df t1
  join uds.ads_supply_scm_material_unit_conversion_view_df t2 on t1.material_code = t2.material_code and t2.ds=20230814
  WHERE t1.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
  AND parent_category_name IN ('酒水','火锅底料','冷冻','保鲜','果蔬','菜品','常温')
    group by t1.material_code,parent_category_name,material_name

),store AS 
(
    SELECT  store_code
            ,store_name
            ,sap_store_id
            ,code AS customer_code
            ,pos_store_id
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = '20230829'
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = '20230829'
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    AND     code IN (
                SELECT  customer_code
                FROM    order_by_day
            ) 
)
,order_by_day AS 
(
    SELECT 
    customer_code
FROM 
    (
SELECT 
    customer_code,order_date
FROM 
    (SELECT  customer_code,order_code,TO_CHAR(create_time,'yyyymmdd') AS order_date
    FROM    udi.ods_supc_gyl_t_hi_order_hh_df a 
    WHERE   ds = '20230829'
    AND     hh = '18'
    AND     TO_CHAR(create_time,'yyyymmdd') >= '20230701'
    AND     TO_CHAR(create_time,'yyyymmdd') <= '20230731'
    AND order_storage_type = 'RCKH'
    AND NVL(split_group,'X') <> 'ZS'
    ) a 
INNER JOIN 
    (SELECT  
           order_code,product_code
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE   ds = '20230829'
        AND     hh = '18'
    ) b 
ON a.order_code = b.order_code
GROUP BY 
    customer_code,order_date
HAVING COUNT(distinct product_code) > 20
    )
GROUP BY 
    customer_code
HAVING COUNT(distinct order_date) > 24  
)
SELECT sap_store_id,store_name,flow.material_code,material_name,parent_category_name,busi_date,change_amount,out_amount
,sum(change_amount) over(partition by store_name,flow.material_code order by busi_date) as sum_change_amount
FROM flow
JOIN tp
ON flow.material_code = tp.material_code
order by store_name,flow.material_code,busi_date