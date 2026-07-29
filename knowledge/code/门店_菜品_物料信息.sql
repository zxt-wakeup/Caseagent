--odps sql 
--********************************************************************--
--创建时间:2025-01-06 11:00:22
--创建者:侯明辉-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH st AS
 (SELECT a.store_code, a.store_name, b.city_id, 1 AS country
    FROM cmdm.dim_pub_store_basic_lite a
    LEFT JOIN udi.ods_supply_td_shop_df b
      ON b.ds = MAX_PT('udi.ods_supply_td_shop_df')
     AND b.store_name = a.store_name
   WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
     AND a.store_type = '大陆'),
st_ds AS
 (SELECT st.store_code,
         st.store_name,
         a.dish_code,
         a.bom_relate_id,
         1 AS prior
    FROM udi.src_aidish_pro_bom_area_df a
    JOIN st
      ON st.store_name = a.area_name
   WHERE a.ds = '${bizdate}'
     AND a.area_type = 3
     AND a.change_status = '1'
     AND a.dr = 'N'),
ct_ds AS
 (SELECT st.store_code,
         st.store_name,
         a.dish_code,
         a.bom_relate_id,
         2 AS prior
    FROM udi.src_aidish_pro_bom_area_df a
    JOIN st
      ON st.city_id = a.area_code
   WHERE a.ds = '${bizdate}'
     AND a.area_type = 2
     AND a.change_status = '1'
     AND a.dr = 'N'),
cnt_ds AS
 (SELECT st.store_code,
         st.store_name,
         a.dish_code,
         a.bom_relate_id,
         3 AS prior
    FROM udi.src_aidish_pro_bom_area_df a
    JOIN st
      ON st.country = IF(a.area_code = '', 1, 1)
   WHERE a.ds = '${bizdate}'
     AND a.area_type = 1
     AND a.change_status = '1'
     AND a.dr = 'N'),
ds_bom AS
 (SELECT tmp.store_code, tmp.store_name, tmp.dish_code, tmp.bom_relate_id
    FROM (SELECT t.store_code,
                 t.store_name,
                 t.dish_code,
                 t.bom_relate_id,
                 ROW_NUMBER() OVER(PARTITION BY t.store_code, t.store_name, t.dish_code ORDER BY t.prior) AS rn
            FROM (SELECT st_ds.store_code,
                         st_ds.store_name,
                         st_ds.dish_code,
                         st_ds.bom_relate_id,
                         st_ds.prior
                    FROM st_ds
                  UNION
                  SELECT ct_ds.store_code,
                         ct_ds.store_name,
                         ct_ds.dish_code,
                         ct_ds.bom_relate_id,
                         ct_ds.prior
                    FROM ct_ds
                  UNION
                  SELECT cnt_ds.store_code,
                         cnt_ds.store_name,
                         cnt_ds.dish_code,
                         cnt_ds.bom_relate_id,
                         cnt_ds.prior
                    FROM cnt_ds) t) tmp
   WHERE tmp.rn = 1)
SELECT a.store_code,
       a.store_name,
       c.dish_unicode,
       a.dish_code,
       d.dish_name,
       d.dish_type,
       d.dish_type_parent_name,
       d.dish_type_children_name,
       a.bom_relate_id,
       b.relate_id,
       b.bom_material_type,
       c.material_code,
       c.material_name,
       c.standard_name,
       c.priority
  FROM ds_bom a
 INNER JOIN udi.src_ipms_pro_bom_material_df b
    ON b.ds = '${bizdate}'
   AND b.dr = 'N'
   AND b.bom_relate_id = a.bom_relate_id
  LEFT JOIN udi.src_aidish_pro_bom_stock_consume_df c
    ON c.ds = b.ds
   AND c.materia_relate_id = b.relate_id
   AND c.status = 'Y'
   AND c.dr = 'N'
 INNER JOIN cmdm.dim_itm_dish d
    ON d.ds = '${bizdate}'
   AND d.is_sale = 'Y'
   AND d.is_delete = 'N'
   AND d.store_code = a.store_code
   AND d.dish_unicode = c.dish_unicode
 WHERE a.store_name = '安吉一店'
   AND c.material_code = '3010766'
