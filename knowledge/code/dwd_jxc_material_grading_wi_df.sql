--odps sql 
--********************************************************************--
--create time:2025-10-11 10:58:55
--********************************************************************--
--物料分级
create table if not EXISTS argo_2.dwd_jxc_material_grading_wi_df(
    parent_category_id string comment '物料父类编码',
    pos_store_id string comment 'POS门店编码',
    shop_name string comment '门店名称',
    material_name string comment '物料名称',
    material_code string comment '物料编码',
    sale_quantity string comment '物料销量',
    qty_sum string comment '物料销量累加',         --累加值
    qty_total string comment '物料大类总销量',       --总销量
    qty_tag string comment '累加占大类销量比例',         --占总类别累加比例
    is_abc string comment 'SABC品',
    material_unit_name string comment '物料单位名称',
    material_unit_code string comment '物料单位编码'
)
COMMENT '物料出库分级'
PARTITIONED BY
(
  ds string comment '日期'
);



WITH tb AS (
    select parent_category_id,shop_id,material_code,material_name,material_unit_code,material_unit,sale_quantity,
        shop_name
    from (
        SELECT 
            f.parent_category_id --物料分类
            ,a.shop_id            --POS门店ID
            -- ,a.shop_name          --门店名称
            ,a.material_code      --物料编码
            ,a.material_name      --物料名称
            ,a.material_unit_code --物料单位编码
            ,a.material_unit      --物料单位
            ,ROUND(SUM(NVL(ABS(a.change_amount),0)),2) AS sale_quantity  --变更数量
        FROM 
        (
            select *
            from udi.ods_chain_scm_material_change_record_df
            where ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
                and change_type = 'REDUCE_SALE'
                and change_time 
                    BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
        ) AS a
        JOIN 
        (
            select *
            from argo_2.src_jxc_scm_material_category_rel_df
            where ds = max_pt('argo_2.src_jxc_scm_material_category_rel_df')
        ) AS f 
        ON a.material_code = f.material_code
        GROUP BY 
            f.parent_category_id
            ,a.shop_id
            -- ,a.shop_name
            ,a.material_code
            ,a.material_name
            ,a.material_unit_code
            ,a.material_unit
    ) t1
    left join (
        select pos_store_id,store_name as shop_name
        from argo_2.ads_algo_gyl_base_organization_day_df
        where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    ) as t2
    on t1.shop_id = t2.pos_store_id
),
qty_total as (
    SELECT 
            parent_category_id
            ,shop_id
            ,SUM(CAST (sale_quantity AS DOUBLE)) AS qty_total
        FROM tb
        GROUP BY parent_category_id
            ,shop_id
),
qty_sp AS (
    SELECT 
        tb.parent_category_id
        ,tb.shop_id
        ,tb.shop_name
        ,tb.material_name
        ,tb.material_code
        ,SUM(CAST (tb.sale_quantity AS DOUBLE)) AS sale_quantity
        ,sum(CAST (tb.sale_quantity AS DOUBLE)) over(partition by tb.parent_category_id,tb.shop_id order by CAST (tb.sale_quantity AS DOUBLE) desc) qty_sum
        ,t_2.qty_total
        ,SUM(CAST (tb.sale_quantity AS DOUBLE)) over(partition by tb.parent_category_id,tb.shop_id order by CAST (tb.sale_quantity AS DOUBLE) desc)/t_2.qty_total AS qty_tag
        ,tb.material_unit
        ,tb.material_unit_code
    FROM    
        tb
    LEFT JOIN qty_total AS t_2
    ON tb.parent_category_id = t_2.parent_category_id
        AND tb.shop_id = t_2.shop_id
    GROUP BY 
        tb.parent_category_id
        ,tb.shop_id
        ,tb.shop_name
        ,tb.material_code
        ,tb.material_name
        ,tb.material_unit_code
        ,tb.material_unit
        ,tb.sale_quantity
        ,t_2.qty_total
),
sp AS (
    SELECT   
        parent_category_id
        ,shop_id
        ,shop_name
        ,material_name
        ,material_code
        ,sale_quantity
        ,qty_sum
        ,qty_total
        ,sale_quantity/qty_total AS zb
        ,'S' AS is_abc
        ,material_unit
        ,material_unit_code
    FROM qty_sp
    WHERE sale_quantity/qty_total >= 0.3 
),
qty_s AS (
    SELECT 
        tb.parent_category_id
        ,tb.shop_id
        ,tb.shop_name
        ,tb.material_name
        ,tb.material_code
        ,SUM(CAST (tb.sale_quantity AS DOUBLE)) AS sale_quantity
        ,sum(CAST (tb.sale_quantity AS DOUBLE)) over(partition by tb.parent_category_id,tb.shop_id order by CAST (tb.sale_quantity AS DOUBLE) desc) qty_sum
        ,t_2.qty_total
        ,SUM(CAST (tb.sale_quantity AS DOUBLE)) over(partition by tb.parent_category_id,tb.shop_id order by CAST (tb.sale_quantity AS DOUBLE) desc)/t_2.qty_total AS qty_tag
        ,tb.material_unit
        ,tb.material_unit_code
    FROM (
        select *   
        from tb
        WHERE NOT EXISTS(
            SELECT 1
                FROM sp
                WHERE tb.material_code = sp.material_code
                    AND tb.shop_id = sp.shop_id
        )
    ) AS tb
    LEFT JOIN qty_total AS t_2
    ON tb.parent_category_id = t_2.parent_category_id
        AND tb.shop_id = t_2.shop_id      
    GROUP BY 
        tb.parent_category_id
        ,tb.shop_id
        ,tb.shop_name
        ,tb.material_code
        ,tb.material_name
        ,tb.material_unit_code
        ,tb.material_unit
        ,tb.sale_quantity
        ,t_2.qty_total
)

insert overwrite table argo_2.dwd_jxc_material_grading_wi_df partition(ds='${bizdate}')
--S品
SELECT parent_category_id
    ,shop_id
    ,shop_name
    ,material_name
    ,material_code
    ,sale_quantity
    ,qty_sum
    ,qty_total
    ,zb
    ,'S' AS is_abc
    ,material_unit
    ,material_unit_code
FROM sp
union
--ABC品
SELECT parent_category_id
    ,shop_id
    ,shop_name
    ,material_name
    ,material_code
    ,sale_quantity    --物料销量
    ,qty_sum          --累加值
    ,qty_total        --总销量
    ,qty_tag          --占总类别累加比例
    ,CASE
        WHEN qty_sum/qty_total <= 0.6 THEN 'A'
        WHEN qty_sum/qty_total > 0.6 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.6 THEN 'A' --判断跨临界点的情况
        WHEN qty_sum/qty_total <= 0.9 THEN 'B'
        WHEN qty_sum/qty_total > 0.9 AND qty_sum/qty_total - sale_quantity/qty_total <= 0.9 THEN 'B' --判断跨临界点的情况
    ELSE 'C'
    END AS is_abc
    ,material_unit
    ,material_unit_code
FROM qty_s
;
