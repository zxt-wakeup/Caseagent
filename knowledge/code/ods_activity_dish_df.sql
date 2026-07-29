--odps sql 
--********************************************************************--
--创建时间:2023-03-16 15:43:22
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（获取活动数据）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-----菜品数据
WITH tb AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_activity_dish_df 
             WHERE ds = '${bizdate}')
INSERT OVERWRITE TABLE alg_prd.ods_activity_dish_df PARTITION (ds = '${bizdate}')
SELECT split_part(txzt_text,',',1)   AS package_dish_code
      ,split_part(txzt_text,',',2,2) AS package_dish_name
      ,split_part(txzt_text,',',3,3) AS type_name
      ,split_part(txzt_text,',',4,4) AS dish_code
      ,split_part(txzt_text,',',5,5) AS dish_name
      ,split_part(txzt_text,',',6,6) AS standard_name
      ,split_part(txzt_text,',',7,7) AS dish_unicode
      ,split_part(txzt_text,',',8,8) AS act_dish_type
      ,split_part(txzt_text,',',9,9) AS act_dish_class
      ,split_part(txzt_text,',',10,10) AS act_dish_pro
FROM tb
;
-----活动数据
WITH tb AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_activity_package_df 
             WHERE ds = '${bizdate}')
INSERT OVERWRITE TABLE alg_prd.ods_activity_package_df PARTITION (ds = '${bizdate}')
SELECT split_part(txzt_text,',',1)   AS activity_name
      ,split_part(txzt_text,',',2,2) AS package_dish_code
      ,split_part(txzt_text,',',3,3) AS package_dish_name
      ,split_part(txzt_text,',',4,4) AS start_time
      ,split_part(txzt_text,',',5,5) AS end_time
      ,split_part(txzt_text,',',6,6) AS discount
FROM tb
;


WITH tb AS (SELECT st.store_code
                  ,st.store_name
                  ,max_num   --最大点餐数量
                  ,c.shop_id --门店id
                  ,NVL(m.dish_unicode,m2.dish_unicode) AS dish_unicode  --关联菜品信息
                  ,dh.dish_code
                  ,dh.dish_name
                  ,dh.dish_type_children_code
                  ,dh.dish_type_children_name
                  ,b.name    --菜品类别
                  ,b.sort_no --关联菜品分组
                  ,a.dish_code AS pg_dish_code
                  ,a.dish_name AS pg_dish_name
            FROM (SELECT shop_id,dish_id,dish_standard_relate_id,standard_relate_id,group_relate_id,max_num
                    FROM udi.ods_ipms_pro_dish_group_detail_df AS c
                    WHERE c.ds = '${bizdate}'
                    AND c.dr = 'N') AS c  ---套餐菜品明细
            JOIN (SELECT name,sort_no,id,shop_id,dish_relate_id
                    FROM udi.ods_ipms_pro_dish_group_df 
                    WHERE ds = '${bizdate}'
                    AND dr = 'N') AS b  ---套餐分组
                ON b.id = c.group_relate_id
                AND b.shop_id = c.shop_id
            JOIN (SELECT dish_code,dish_name,relate_id,shop_id
                    FROM udi.ods_pcm_pro_dish_df
                    WHERE ds = '${bizdate}' 
                    AND dr = 'N'
                    AND dish_type = '4') AS a  ---套餐信息
                ON b.dish_relate_id = a.relate_id
                AND b.shop_id = a.shop_id
            LEFT JOIN (SELECT pos_store_id,dish_id,dish_unicode,standard_id
                        FROM cmdm.dim_itm_dish
                        WHERE ds = '${bizdate}' 
                        --AND dish_id = '478506704066BDE5000163E06011D000'
                        GROUP BY pos_store_id,dish_id,dish_code,dish_unicode,standard_id) AS m 
                ON c.shop_id = m.pos_store_id
                AND c.dish_id = m.dish_id
                AND c.dish_standard_relate_id = m.standard_id
            LEFT JOIN (SELECT shop_id,dish_unicode,relate_id
                        FROM udi.ods_pcm_pro_dish_standard_di
                        WHERE ds = '${bizdate}' 
                        --AND dish_id = '478506704066BDE5000163E06011D000'
                        GROUP BY shop_id,dish_unicode,relate_id) AS m2
                ON c.shop_id = m2.shop_id
                AND c.dish_standard_relate_id = m2.relate_id
            LEFT JOIN (SELECT store_code,store_name,pos_store_id
                        FROM cmdm.dim_pub_store_basic_lite
                        WHERE ds = max_pt('cmdm.dim_pub_store_basic_lite')
                        ) AS st
                ON c.shop_id = st.pos_store_id
            LEFT JOIN (SELECT pos_store_id,dish_code,dish_unicode,MAX(dish_name) AS dish_name
                            ,dish_type_children_code,dish_type_children_name
                        FROM cmdm.dim_itm_dish
                        WHERE ds = '${bizdate}' 
                        AND is_sale = 'Y'
                        AND is_delete = 'N'
                        --AND dish_id = '478506704066BDE5000163E06011D000'
                        GROUP BY pos_store_id,dish_code,dish_unicode,dish_type_children_code,dish_type_children_name
                        ) AS dh
                ON c.shop_id = dh.pos_store_id
                AND NVL(m.dish_unicode,m2.dish_unicode) = dh.dish_unicode
            --WHERE c.shop_id = 'E66F7658D00000008A0000000014B00C'
            --WHERE st.store_name = '北京新四店'
            )
,gd_qs AS (SELECT store_code,pg_dish_code,4 - max(max_num) AS gd,'qs' AS tp
            FROM tb
            WHERE dish_type_children_code = '-888'
            AND dish_unicode = '13127' --清水锅
            GROUP BY store_code,pg_dish_code
        ) --清水锅数量
,gd_qt AS (SELECT store_code,pg_dish_code,COUNT(1) AS gd_qt,'qt' AS tp
            FROM tb
            WHERE dish_type_children_code = '-888'
            AND dish_unicode <> '13127' --非清水锅
            GROUP BY store_code,pg_dish_code) --非清水锅数量
,gd_ro AS (SELECT gd_qt.store_code,gd_qt.pg_dish_code,gd/gd_qt AS gd_ri
            FROM gd_qt
            JOIN gd_qs
            ON gd_qt.store_code = gd_qs.store_code
            AND gd_qt.pg_dish_code = gd_qs.pg_dish_code) --非清水锅占比
INSERT OVERWRITE TABLE alg_prd.ods_activity_dish_pg_df PARTITION (ds='${bizdate}')
SELECT tb.pg_dish_code AS package_dish_code
      ,tb.pg_dish_name AS package_dish_name   
      ,tb.store_code
      ,tb.store_name
      ,CASE WHEN dish_type_children_code = '-888' THEN b.gd_ri ELSE tb.max_num END AS max_num --最大点餐数量
      ,tb.shop_id       --门店id
      ,tb.dish_unicode  --关联菜品信息
      ,tb.dish_code
      ,tb.dish_name
      ,tb.dish_type_children_code
      ,tb.dish_type_children_name
      ,tb.name AS type_name --菜品类别
      ,tb.sort_no           --关联菜品分组
      ,CASE WHEN tb.pg_dish_name LIKE '%双人%' THEN 'c02'
            WHEN tb.pg_dish_name LIKE '%四人%' THEN 'c04'
       ELSE NULL END AS act_dish_type      --关联菜品分组
FROM tb
LEFT JOIN gd_ro AS b
       ON tb.store_code = b.store_code
      AND tb.pg_dish_code = b.pg_dish_code
WHERE tb.pg_dish_code IN (SELECT package_dish_code 
                            FROM alg_prd.ods_activity_package_df 
                           WHERE ds = '${bizdate}'
                             AND end_time >= '${bizdate}')
;




-------套餐和套餐内菜品的对应关系
--SELECT t_parent.dish_code AS act_dish_code
--      ,t_child.dish_code
--      ,t_child.dish_name
--      ,t_child.dish_unicode
--      ,t_child.saleQuantity
--FROM (SELECT order_dish_id -- parent_id
--            ,store_code -- 门店编码
--            ,dish_code -- 菜品编码
--            ,dish_name -- 菜品名称
--            ,pos_id
--            ,ds
--        FROM edw_prd.dwd_trd_order_di 
--        WHERE ds = '${bizdate}'
--          AND dish_type = '4'
--          AND dish_code IN ('1000000145',
--                              '1000000146')) AS t_parent
--INNER JOIN(SELECT a.parent_id -- 父类id
--                 ,a.dish_connect_stan_id
--                 ,a.ds
--                 ,b.dish_unicode
--                 ,a.dish_name -- 菜品名称
--                 ,a.dish_code -- 菜品编码
--                 ,a.quantity AS saleQuantity -- 出品数量
--                FROM edw_prd.dwd_trd_order_di AS a
--                LEFT JOIN cmdm.dim_itm_dish AS b
--                       ON a.dish_connect_stan_id = b.mdm_dish_id
--                      AND a.ds = b.ds
--                      AND b.ds = '${bizdate}'
--                WHERE a.ds = '${bizdate}'
--                    AND a.dish_type = '1'
--                    AND a.parent_id IS NOT NULL -- 只要套餐明细菜品
--            )t_child
--     ON t_parent.order_dish_id = t_child.parent_id
--    AND t_parent.ds = t_child.ds
--    ;
