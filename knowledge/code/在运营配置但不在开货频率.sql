--odps sql 
--********************************************************************--
--创建时间:2025-04-18 16:51:27
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- table1运营配置
INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_notin_freq_in_yyconf_df PARTITION (ds = '${todayhh}')
-- with table1 as (
    SELECT
  a.pos_store_id,
  a.store_code,
  a.store_name,
  a.material_code,
  a.parent_category_name,
  a.materia_group_code,
  a.group_name
 FROM alg_prd_dev.ads_algo_yy_config_category_details a
 where not EXISTS (
     select 1
     from alg_prd_dev.ads_algo_freq_store_category_detail b
     where b.ds = '2025042411'
     and a.pos_store_id = b.pos_store_id
     and a.material_code = b.material_code
     
 )
and  a.ds = '2025042411' 
-- and a.store_code='118215'
 and a.parent_category_name not in ('火锅底料','酒水','员工餐','成品菜')
 ;
 )
 select count(*) from table1
 
 ;
,store_attribute AS 
    (SELECT  pos_store_id
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')

    
    )
--蜀海可开货物料
,customer_product AS 
    (SELECT 
        customer_code,sap_code 
        FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))

    GROUP BY 
        customer_code,sap_code
    )
,kc AS 
    (SELECT shopid AS pos_store_id
        ,material_code
    FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
    WHERE ds = MAX_PT('alg_prd.dws_stock_goods_ontheway_snapshot_hh_df')
    AND NVL(onthewaynum,0) > 0
    UNION
    SELECT shop_id AS pos_store_id
        ,material_code
    FROM alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df
    WHERE ds = MAX_PT('alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df')
    AND NVL(surplus_available_stock,0) > 0)
,table2 as (
    select   
  a.pos_store_id,
  a.store_code,
  a.store_name,
  a.material_code,
  a.parent_category_name,
  a.materia_group_code,
  a.group_name,
  b.code
from table1 a
join store_attribute b
on a.pos_store_id = b.pos_store_id
)
select * from table2
where  EXISTS (
select 1
from customer_product c
where table2.code = c.customer_code
and table2.material_code = c.sap_code
)
or EXISTS (
select 1
from kc d
where table2.pos_store_id = d.pos_store_id
and table2.material_code = d.material_code
)
;

select count(*) from (
SELECT
  store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum,
  recommendunit,
  recommendunitcode,
  turnunitcode,
  turnunitname,
  sourcecode,
  unitdenominator,
  unitmolecule,
  orderdate,
  currentdate,
  version,
  calc_log,
  err_log,
  status,
  business_type,
  ds
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = '20250420'
  and version='20250420110000'
 );




with table1 as (
select store_code,store_name,material_code,material_name,
recommendunit,source_code,recommendunitcode
from alg_prd.ads_algo_material_recommend_check_df
where ds = '2025042111'
and source_code='')
, replace_material AS 
    (SELECT
    material_code,MAX(material_group_id) AS material_replace_code
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    GROUP BY material_code
    ) 
,unit_source AS (
    SELECT customer_code
          ,sap_code as material_code
          ,source_code
        ,unit_code
          ,unit_name
    FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
      AND corp_code = '0N10000001' 
      --and sap_code='4028518'
)

,relate_source as (
    select a.material_code,a.unit_code,a.unit_name,a.source_code,
    COALESCE(b.material_replace_code,a.material_code) as materia_relate_id,
        ROW_NUMBER() OVER (PARTITION BY COALESCE(b.material_replace_code,a.material_code) 
        ORDER BY a.source_code ) AS rn
from unit_source a
left join replace_material b
on a.material_code = b.material_code
--where a.material_code ='4028518'
GROUP BY a.material_code,a.unit_code,a.unit_name,a.source_code,
    COALESCE(b.material_replace_code,a.material_code)
)
,only_unit_source as (
   select a.source_code,a.unit_code,a.unit_name,a.materia_relate_id,b.material_code
from relate_source a
left join (
    select material_code,materia_relate_id
    from relate_source
    GROUP BY material_code,materia_relate_id
) b
on a.materia_relate_id = b.materia_relate_id
where a.rn = 1
) 
,result as (
    select a.store_code,
    a.store_name,
    a.material_code,
    a.material_name,
    nvl(CASE WHEN TRIM(a.recommendunit) = '' THEN NULL ELSE a.recommendunit END,
        CASE WHEN TRIM(b.unit_name) = '' THEN NULL ELSE b.unit_name END) as recommendunit,
    nvl(CASE WHEN TRIM(a.source_code) = '' THEN NULL ELSE a.source_code END,
        CASE WHEN TRIM(b.source_code) = '' THEN NULL ELSE b.source_code END) as source_code,
    nvl(CASE WHEN TRIM(a.recommendunitcode) = '' THEN NULL ELSE a.recommendunitcode END,
        CASE WHEN TRIM(b.unit_code) = '' THEN NULL ELSE b.unit_code END) as recommendunitcode,
    b.materia_relate_id
from table1 a 
left join only_unit_source b
on a.material_code = b.material_code
)
select material_code
from result a
where source_code is null
and not EXISTS (
    select 1 from unit_source b
    where a.material_code = b.material_code
   )
GROUP BY material_code
;








with replace_material AS 
    (SELECT
    material_code,MAX(material_group_id) AS material_replace_code
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    --and material_code='1000008'
    GROUP BY material_code
    ) 
,unit_source AS (
    SELECT customer_code
          ,sap_code as material_code
          ,source_code
        ,unit_code
          ,unit_name
    FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
      AND corp_code = '0N10000001' 
      --and sap_code='1000008'
)
,relate_source as (
    select a.material_code,a.unit_code,a.unit_name,a.source_code,
    COALESCE(b.material_replace_code,a.material_code) as materia_relate_id,
        ROW_NUMBER() OVER (PARTITION BY COALESCE(b.material_replace_code,a.material_code) 
        ORDER BY a.source_code ) AS rn
from unit_source a
left join replace_material b
on a.material_code = b.material_code
--where a.material_code ='1000008'
GROUP BY a.material_code,a.unit_code,a.unit_name,a.source_code,
    COALESCE(b.material_replace_code,a.material_code)
)
,only_unit_source as (
   select a.source_code,a.unit_code,a.unit_name,a.materia_relate_id,b.material_code
from relate_source a
left join (
    select material_code,materia_relate_id
    from relate_source
    GROUP BY material_code,materia_relate_id
) b
on a.materia_relate_id = b.materia_relate_id
where a.rn = 1
--and b.material_code='1000008'
)
select * from only_unit_source
where material_code='1012505';




select count(*) from(
select store_code,store_name,material_code,material_name,material_replace_code,
recommendunit,source_code,recommendunitcode
from alg_prd.ads_algo_material_recommend_check_df
where ds = '2025040911'
and store_name = '重庆二十三店' 
and material_code='4028220'
);


select * 
from alg_prd.ads_algo_material_recommend_check_df
where ds = '2025042111'
and material_code='1012505';


select store_code,material_code,replace_material_status,material_replace_code,source_code
from alg_prd.ads_algo_material_recommend_check_df
where ds = '2025042111'
--and source_code=''
--and replace_material_status<>'正常' 
and material_replace_code='40116';


SELECT 
    a.store_code,
    a.material_code,
    a.replace_material_status,
    a.material_replace_code,
    a.source_code
FROM 
    alg_prd.ads_algo_material_recommend_check_df a
JOIN (
    -- 子查询，找出满足条件的 material_replace_code
    SELECT 
        material_replace_code,store_code
    FROM 
        alg_prd.ads_algo_material_recommend_check_df
    WHERE 
        ds = '2025042211'

    HAVING 
        SUM(CASE WHEN source_code='' AND replace_material_status<>'正常' THEN 1 ELSE 0 END) = COUNT(*)
) b ON a.material_replace_code = b.material_replace_code
WHERE 
    a.ds = '2025042211'
    AND a.source_code = ''
    AND a.replace_material_status <> '正常'
    GROUP BY     a.store_code,
    a.material_code,
    a.replace_material_status,
    a.material_replace_code,
    a.source_code;

select *
from alg_prd.ads_algo_material_recommend_check_df
where ds='2025042311'
and material_replace_code='40151';
and store_code ='4027373';

SELECT customer_code
        ,sap_code as material_code
        ,source_code
    ,unit_code
        ,unit_name
FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
WHERE ds = '20250423'
    AND corp_code = '0N10000001' 
    and sap_code='4027373';




--with table1 as (
    SELECT 
    a.store_code,
    a.material_code,
    a.order_type,a.material_name,
    a.replace_material_status,
    a.material_replace_code,
    a.source_code,
    a.status
FROM 
    alg_prd.ads_algo_material_recommend_check_df a
JOIN (
    SELECT DISTINCT 
        material_replace_code,
        store_code
    FROM 
        alg_prd.ads_algo_material_recommend_check_df a1
    WHERE 
        ds = '2025042311'
        AND NOT EXISTS (
            SELECT 1
            FROM alg_prd.ads_algo_material_recommend_check_df a2
            WHERE 
                a2.ds = '2025042311'
                AND a2.material_replace_code = a1.material_replace_code
                AND a2.store_code = a1.store_code
                AND (a2.source_code <> '' OR a2.replace_material_status = '正常') 
        )
) b ON a.material_replace_code = b.material_replace_code AND a.store_code = b.store_code
WHERE 
    a.ds = '2025042311'
    AND a.source_code = ''
    AND a.replace_material_status <> '正常'
    AND a.status in ('1','2')
GROUP BY 
    a.store_code,
    a.material_code,
    a.order_type,a.material_name,
    a.replace_material_status,
    a.material_replace_code,
    a.source_code,
    a.status;
),
table2 as (
    SELECT customer_code
        ,sap_code as material_code
        ,source_code
        ,unit_code
        ,unit_name
    FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
        AND corp_code = '0N10000001' 
)
SELECT material_code
FROM table1
WHERE EXISTS (
    SELECT 1
    FROM table2
    WHERE material_code = table1.material_code
)
GROUP BY material_code;




with unit_source AS (
    SELECT customer_code
          ,sap_code as material_code
          ,source_code
        ,unit_code
          ,unit_name
    FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
      AND corp_code = '0N10000001' 
      --and sap_code='4218600'
)
,replace_material AS 
    (SELECT
    material_code,MAX(material_group_id) AS material_replace_code
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    GROUP BY material_code
    ) 
,relate_source as (
    select a.material_code,a.unit_code,a.unit_name,a.source_code,
    COALESCE(b.material_replace_code,a.material_code) as materia_relate_id,
        ROW_NUMBER() OVER (PARTITION BY COALESCE(b.material_replace_code,a.material_code) 
        ORDER BY a.source_code ) AS rn
from unit_source a
left join replace_material b
on a.material_code = b.material_code
--where a.material_code ='4028518'
GROUP BY a.material_code,a.unit_code,a.unit_name,a.source_code,
    COALESCE(b.material_replace_code,a.material_code)
)

,only_unit_source as (
   select a.source_code,a.unit_code,a.unit_name,a.materia_relate_id,b.material_code
from relate_source a
left join (
    select material_code,materia_relate_id
    from relate_source
    GROUP BY material_code,materia_relate_id
) b
on a.materia_relate_id = b.materia_relate_id
where a.rn = 1
)
select * from only_unit_source where materia_relate_id = '40151';


select *
    FROM 
        alg_prd.ads_material_recommend_num_di
            WHERE
        ds = '20250423'
        and version = '20250423110000'
        limit 1000;

select order_type,COUNT(*)
from alg_prd.ads_algo_material_recommend_check_df
where ds = '2025042211'
GROUP BY order_type;