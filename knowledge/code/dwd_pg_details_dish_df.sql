--@exclude_input=cmdm.dim_pub_store_basic_lite
--odps sql 
--********************************************************************--
--创建时间:2023-08-18 14:35:52
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（套餐内菜品明细）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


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
                  ,a.combo_for_psnnum
            FROM (SELECT shop_id,dish_id,dish_standard_relate_id,standard_relate_id,group_relate_id,max_num
                    FROM udi.ods_ipms_pro_dish_group_detail_df AS c
                    WHERE c.ds = '${bizdate}'
                    AND c.dr = 'N') AS c  ---套餐菜品明细
            JOIN (SELECT name,sort_no,relate_id,shop_id,dish_relate_id
                    FROM udi.ods_ipms_pro_dish_group_df 
                    WHERE ds = '${bizdate}'
                    AND dr = 'N') AS b  ---套餐分组
                ON b.relate_id = c.group_relate_id
                AND b.shop_id = c.shop_id
            JOIN (SELECT dish_code,dish_name,relate_id,shop_id,combo_for_psnnum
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
INSERT OVERWRITE TABLE alg_prd.dwd_pg_details_dish_df PARTITION (ds='${bizdate}')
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
      ,tb.combo_for_psnnum  --适合人数
FROM tb
LEFT JOIN gd_ro AS b
       ON tb.store_code = b.store_code
      AND tb.pg_dish_code = b.pg_dish_code
--WHERE tb.store_code = '100644'
;