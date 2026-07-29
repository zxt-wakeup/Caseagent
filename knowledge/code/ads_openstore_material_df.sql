--odps sql 
--********************************************************************--
--创建时间:2025-03-11 15:56:48
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_openstore_material_df PARTITION (ds = '${todayhh}')
SELECT  x.pos_store_id
        ,x.shop_name
        ,x.material_code
        ,max(z.material_name) as material_name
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
INNER JOIN  (
                SELECT  *
                FROM    alg_prd.ads_scm_order_freq_conf_df
                WHERE hs = MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
            ) q
ON      x.pos_store_id = q.pos_store_id
AND     x.material_code = q.material_code
LEFT JOIN 
(
    select * from alg_prd.src_jxc_scm_material_unit_conversion_df
 where ds = MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df')
 ) as z 
-- seal_stock.scm_material_unit_conversion Z
ON      x.material_code = z.material_code
LEFT JOIN 
(
    select * from alg_prd.src_jxc_scm_unit_df
where ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
) as w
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
         --,z.material_name
         ,category_id
         ,x.category_name
         ,x.parent_category_id
         ,x.parent_category_name
         ,z.material_base_unit_code
         ,w.unit_name
         ,stock_days
         ,work_time
;

