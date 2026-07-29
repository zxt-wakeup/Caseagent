

------物料集
SELECT * FROM udi.src_ipms_pro_bom_material_df WHERE ds = 20230517
GROUP BY deduct_id
AND taste_relate_id = 'C315576168000000800000000016E000'  --对应下边 t_taste.id

--菜品数据
SELECT t_dish.bill_no
      ,t_dish.dish_name
      ,t_dish.practice
      ,t_dish.practice_all
      ,t_dish.quantity
      ,t_dish.is_diy                        --是否私人定制
    ,t_taste.id                             --口味ID
    ,t_taste.taste_type_id                  --口味类型ID
    ,t_taste.taste_name                     --口味名称 
    ,t_taste.dr             AS tase_dr      --口味是否删除
FROM (SELECT t_dish.bill_no
            ,t_dish.dish_name
            ,t_dish.practice
            ,t_dish.quantity
            ,t_dish.is_diy
            ,t_dish.dish_id
            ,t_dish.pos_store_id
            ,practice_all
            ,ds
        FROM edw_prd.dwd_trd_order_di AS t_dish
        LATERAL VIEW explode(split(t_dish.practice, '\\|')) t_dish_exploded AS practice_all
        WHERE t_dish.ds = '${bizdate}'
          --AND dish_unicode = '86562'
          --AND t_dish.dish_code = '70002027'
          AND t_dish.store_code = '100644'
          --AND t_dish.bill_no = '2023051700145'
        ) AS t_dish
JOIN udi.ods_pcm_pro_dish_df t_pcm --菜品关联ID
  ON t_dish.dish_id=t_pcm.id
 AND t_dish.ds=t_pcm.ds
LEFT JOIN udi.ods_pos_pro_dish_taste_relate_df t_tasterel --菜品口味信息
ON   t_pcm.relate_id =t_tasterel.dish_relate_id
    AND t_tasterel.ds='${bizdate}'
    AND t_dish.pos_store_id =t_tasterel.shop_id

LEFT JOIN udi.ods_pos_pro_dish_taste_relate_df t_tasterel2 --菜品口味信息
ON   t_pcm.relate_id =t_tasterel2.dish_relate_id
    AND t_tasterel2.ds='${bizdate}'
    AND  t_tasterel2.shop_id IS NULL
    AND t_tasterel.taste_name_relate_id IS NULL     

JOIN udi.ods_pos_pro_taste_name_df  t_taste --口味名称
ON NVL(t_tasterel.taste_name_relate_id,t_tasterel2.taste_name_relate_id) = t_taste.relate_id
    AND t_taste.ds='${bizdate}'
    AND t_dish.practice_all = t_taste.taste_name
    --AND t_taste.taste_name NOT LIKE '%边%'


GROUP BY t_dish.bill_no
        ,t_dish.dish_name
        ,t_dish.practice
        ,t_dish.practice_all
        ,t_dish.quantity
        ,t_dish.is_diy          --是否私人定制
        ,t_taste.id             --口味ID
        ,t_taste.taste_type_id  --口味类型ID
        ,t_taste.taste_name     --口味名称 
        ,t_taste.dr             --口味是否删除
;




--物料数据
SELECT 1
FROM
        (SELECT 
            bom_relate_id,dish_code
            ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
        FROM 
            udi.src_aidish_pro_bom_area_df --BOM区域
        WHERE
            ds = '${bizdate}' AND change_status = "1" AND dr ='N' 
            AND dish_code = '70002027'
        ) a
    INNER JOIN 
        (SELECT 
            bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df 
        WHERE 
            ds = '${bizdate}' AND status = 'Y' AND dr ='N'
          --AND bom_relate_id = '5BB140B873BC754D000163E2C3110000'
        ) b
    ON  a.bom_relate_id = b.bom_relate_id
    AND a.rn = 1

;


----0521工作
---先判断bom区域和物料集表关系
WITH tb AS (SELECT 
            bom_relate_id,dish_code
        FROM 
            udi.src_aidish_pro_bom_area_df --BOM区域
        WHERE
            ds = '${bizdate}' AND change_status = "1" AND dr ='N' 
            --AND dish_code = '70002027'
            )
,tb2 AS (SELECT id,
                relate_id,
                bom_relate_id,
                material_name,
                material_code,
                updated_name,
                updated_time,
                updated_code,
                dr,
                change_status,
                channel_code,
                taste_relate_id,
                bom_material_type,
                deduct_id
        FROM udi.src_ipms_pro_bom_material_df WHERE ds = 20230515)
SELECT COUNT(1),SUM(IF(tb2.bom_relate_id is not null,1,0))
FROM tb 
left join tb2
       ON tb.bom_relate_id = tb2.bom_relate_id