--odps sql 
--********************************************************************--
--创建时间:2025-04-17 15:08:36
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
    SELECT  x.pos_store_id
        ,x.shop_name
        ,x.material_code
        ,z.material_name
        ,IF(category_id IS NULL,9999,category_id) AS category_id
        ,x.category_name
        ,x.parent_category_id
        ,x.parent_category_name
        ,z.material_base_unit_code
        ,w.unit_name AS material_base_unit_name
        ,stock_days
        ,work_time
FROM    (
            SELECT  a.shop_id AS pos_store_id
                    ,a.shop_name
                    ,a.material_code
                    ,b.category_id
                    ,b.category_name
                    ,b.parent_category_id
                    ,b.parent_category_name
                    ,a.stock_days
                    ,a.work_time
            FROM    (
                        SELECT  shop_id
                                ,shop_name
                                ,material_code
                                ,stock_days
                                ,work_time
                                ,deleted
                        FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df
                        WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                    ) AS a
            LEFT JOIN   (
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
                        ) AS b
            ON      a.material_code = b.material_code
            WHERE   a.deleted = 0
            UNION
            SELECT  c.shop_id
                    ,c.shop_name
                    ,d.material_code
                    ,c.category_id
                    ,d.category_name
                    ,d.parent_category_id
                    ,d.parent_category_name
                    ,c.stock_days
                    ,c.work_time
            from ( 
            select shop_id,shop_name,category_id,stock_days,work_time,deleted,type
            FROM  alg_prd.src_jxc_scm_open_goods_shop_category_df
            where ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')) as c
            INNER JOIN 
            (
                select material_code,category_id,category_name,parent_category_id,parent_category_name  
            from alg_prd.src_jxc_scm_material_category_rel_df 
            where ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')) as d
            ON      c.category_id = d.category_id
            WHERE   c.deleted = 0
            AND     c.type = 0
            AND     NOT 
                exists(
                        SELECT  1
                        FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df m
                        WHERE   ds=MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                        and     c.shop_id = m.shop_id
                        AND     d.material_code = m.material_code
                        AND     m.deleted = 0
                    ) 
        ) X
-- INNER JOIN  (
--                 SELECT  *
--                 FROM    alg_prd.ads_scm_order_freq_conf_df
--                 WHERE hs = MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
--             ) q
-- ON      x.pos_store_id = q.pos_store_id
-- AND     x.material_code = q.material_code
LEFT JOIN 
(
    select * from udi.src_scm_material_unit_conversion_df 
 where ds = MAX_PT('udi.src_scm_material_unit_conversion_df')
 ) as z 
-- seal_stock.scm_material_unit_conversion Z
ON      x.material_code = z.material_code
LEFT JOIN 
(
    select * from alg_prd.src_jxc_scm_unit_df
where ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
) as w
-- seal_stock.scm_unit w
ON      z.material_base_unit_code = w.unit_code
WHERE   
NOT EXISTS(
            SELECT  1
            FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df Y
            where   ds=MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
            and     x.pos_store_id = y.shop_id
            AND     x.material_code = y.material_code
            AND     y.black_list_status = 1
            AND     y.deleted = 0
        ) 
GROUP BY x.pos_store_id
         ,x.shop_name
         ,x.material_code
         ,z.material_name
         ,category_id
         ,x.category_name
         ,x.parent_category_id
         ,x.parent_category_name
         ,z.material_base_unit_code
         ,w.unit_name
         ,stock_days
         ,work_time
)
,table2 as (
SELECT
  a.id,
  a.material_group_id,
  a.material_id,
  b.group_code,
  b.group_name,
  a.sap_unit_name,
  a.sap_unit_code,
  a.material_code,
  a.material_name,
  a.ds
 FROM alg_prd.src_jxc_scm_material_group_relation_df a
 left join 
 (select *
from alg_prd.src_jxc_scm_material_group_df
where ds='20250508') b
on a.material_group_id=b.id
 WHERE a.ds = '20250508' 
)
,table3 as 
(
    SELECT a.pos_store_id,
        a.shop_name,
        a.material_code,
        a.parent_category_id,
        a.parent_category_name,
        COALESCE(b.group_code, a.material_code) AS materia_group_code
from table1 a
LEFT join table2 b
on a.material_code = b.material_code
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
select pos_store_id,materia_group_code,parent_category_id,parent_category_name from table3
GROUP BY pos_store_id,materia_group_code,parent_category_id,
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




