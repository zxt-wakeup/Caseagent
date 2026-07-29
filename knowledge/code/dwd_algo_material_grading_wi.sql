--odps sql 
--********************************************************************--
--创建时间:2023-02-15 18:40:27
--创建者:孙文润 
--所属主题：算法域
--功能说明：物料出库ABC品计算
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


------abc品
WITH tb AS 
    (SELECT 
         f.parent_category_id --物料分类
        ,a.shop_id            --POS门店ID
        ,max(a.shop_name) as shop_name         --门店名称
        ,a.material_code      --物料编码
        ,a.material_name      --物料名称
        ,a.material_unit_code --物料单位编码
        ,a.material_unit      --物料单位
        ,ROUND(SUM(NVL(ABS(a.change_amount),0)),2) AS sale_quantity  --dish_num
    FROM udi.ods_chain_scm_material_change_record_df AS a
    JOIN udi.ods_chain_scm_material_category_rel_df AS f 
          ON f.ds = '${yestday}'
         AND a.material_code = f.material_code
    WHERE a.ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
    AND a.change_type = 'REDUCE_SALE' 
    AND a.change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        f.parent_category_id
        ,a.shop_id
        -- ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.material_unit_code
        ,a.material_unit
    )
,qty_sp AS (SELECT 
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
            LEFT JOIN (SELECT parent_category_id
                            ,shop_id
                            ,SUM(CAST (sale_quantity AS DOUBLE)) AS qty_total
                    FROM tb
                    GROUP BY parent_category_id
                            ,shop_id) AS t_2
                ON tb.parent_category_id = t_2.parent_category_id
                AND tb.shop_id = t_2.shop_id
            --WHERE tb.shop_id IN ('C1335267BC000000A60000000016E000')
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
,sp AS (
    SELECT   parent_category_id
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
                ,GETDATE() AS etl_time
            FROM qty_sp
            WHERE sale_quantity/qty_total >= 0.3 
)
,qty_s AS (SELECT 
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
            LEFT JOIN (SELECT parent_category_id
                            ,shop_id
                            ,SUM(CAST (sale_quantity AS DOUBLE)) AS qty_total
                    FROM tb
                    GROUP BY parent_category_id
                            ,shop_id) AS t_2
                ON tb.parent_category_id = t_2.parent_category_id
                AND tb.shop_id = t_2.shop_id
            --WHERE tb.shop_id IN ('C1335267BC000000A60000000016E000')
            WHERE NOT EXISTS(SELECT 1
                               FROM sp
                               WHERE tb.material_code = sp.material_code
                                 AND tb.shop_id = sp.shop_id
                            )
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
INSERT OVERWRITE TABLE alg_prd.dwd_algo_material_grading_wi PARTITION (ws='${bizdate}')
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
      ,GETDATE() AS etl_time
  FROM qty_s
--WHERE shop_name = '北京新四店'
UNION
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
      ,GETDATE() AS etl_time
  FROM sp
--WHERE shop_name = '北京新四店'
;