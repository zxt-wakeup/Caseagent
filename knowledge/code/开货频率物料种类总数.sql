--odps sql 
--********************************************************************--
--创建时间:2025-04-15 17:33:03
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--读取开货频率的店物料
with table1 as (SELECT
  pos_store_id,
  material_code
 FROM alg_prd.ads_scm_order_freq_conf_df
 WHERE hs = '2025050811'
 GROUP BY pos_store_id,
  material_code)

-- 过滤黑名单的数据
,table2 as (select 
    a.pos_store_id
    ,a.material_code 
    from table1 a
WHERE   
NOT EXISTS(
            SELECT  1
            FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df Y
            where   ds=MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
            and     a.pos_store_id = y.shop_id
            AND     a.material_code = y.material_code
            AND     y.black_list_status = 1
            AND     y.deleted = 0)
)
,table3 as (
SELECT
  shopid,
  materia_relate_id,
  bom_name,
  material_code,
  material_name,
  dish_list,
  ds
 FROM alg_prd.ads_alg_materia_relate_di
 WHERE ds = '2025050811'
)
,table4 as 
(
    SELECT a.pos_store_id,
        a.material_code,
        COALESCE(b.materia_relate_id, a.material_code) AS materia_relate_id
from table2 a
LEFT join table3 b
ON a.pos_store_id = b.shopid
AND a.material_code = b.material_code
),
table5 as (
    select a.pos_store_id,
    a.materia_relate_id,
    a.material_code,
    b.parent_category_id,
    b.parent_category_name

    from table4 a
    left join (                            
                SELECT  material_code
                    ,category_id
                    ,category_name
                    ,parent_category_id
                    ,parent_category_name
                    ,creator
                    ,create_time
                    ,last_modifier
                    ,last_modify_time
                    ,ds
            FROM    alg_prd.src_jxc_scm_material_category_rel_df
            WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')
            ) b
    on a.material_code = b.material_code
    GROUP BY a.pos_store_id,
    a.materia_relate_id,
    a.material_code,
    b.parent_category_id,
    b.parent_category_name
    --a.group_name
)
,store AS 
(
    SELECT  pos_store_id
            ,store_code
            ,sap_store_id
            ,store_name
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    --and store_name = '三亚三店'
)

,result as (
    select pos_store_id, parent_category_id,
        parent_category_name,count(*) as materia_group_code_num from (
select pos_store_id,materia_relate_id,parent_category_id,parent_category_name from table5
GROUP BY pos_store_id,materia_relate_id,parent_category_id,
        parent_category_name
 ) GROUP BY pos_store_id,parent_category_id,
        parent_category_name
 )

--INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_yy_config_category_num PARTITION (ds = '${todayhh}')
 select r.pos_store_id,r.parent_category_id,
        r.parent_category_name,r.materia_group_code_num,s.store_code,s.store_name
 from result r
 left join store s
 on r.pos_store_id = s.pos_store_id
 GROUP BY r.pos_store_id,r.parent_category_id,
        r.parent_category_name,r.materia_group_code_num,s.store_code,s.store_name
;
