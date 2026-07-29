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
            FROM (SELECT *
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
--INSERT OVERWRITE TABLE alg_prd.ods_activity_dish_pg_df PARTITION (ds='${bizdate}')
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
WHERE tb.store_name = '北京四十五店'
;






WITH pg_tb AS (SELECT st.store_code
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
            FROM (SELECT *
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
                        GROUP BY pos_store_id,dish_id,dish_code,dish_unicode,standard_id) AS m 
                ON c.shop_id = m.pos_store_id
                AND c.dish_id = m.dish_id
                AND c.dish_standard_relate_id = m.standard_id
            LEFT JOIN (SELECT shop_id,dish_unicode,relate_id
                        FROM udi.ods_pcm_pro_dish_standard_di
                        WHERE ds = '${bizdate}'  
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
                        GROUP BY pos_store_id,dish_code,dish_unicode,dish_type_children_code,dish_type_children_name
                        ) AS dh
                ON c.shop_id = dh.pos_store_id
                AND NVL(m.dish_unicode,m2.dish_unicode) = dh.dish_unicode
            )

select config,begintime,endtime,typeone,timesnumber,tb.shop_id,tb.dish_unicode --添加了shop_id
     ,row_number() OVER (PARTITION BY tb.shop_id,tb.dish_unicode,typeone ORDER BY endtime DESC) AS rn
from (
SELECT GET_JSON_OBJECT(config_values_json,'$.configName') AS config --策略名称
        ,GET_JSON_OBJECT(config_values_json,'$.takeEffectBeginTime') AS begintime  --开始时间
        ,GET_JSON_OBJECT(config_values_json,'$.takeEffectEndTime') AS endtime  --结束时间
        ,GET_JSON_OBJECT(config_values_json,'$.typeOne') AS typeone  --类型
        ,GET_JSON_OBJECT(config_values_json,'$.timesNumber') AS timesnumber --倍数
        ,pg_dish_id AS pg_dish_id
    FROM argo_2_dev.src_scm_config_field_value_group_hf
    LATERAL VIEW EXPLODE(
        SPLIT(
            REGEXP_REPLACE(
                REGEXP_REPLACE(
                    GET_JSON_OBJECT(config_values_json, '$.combinationDishDtos'), ----------------------todo:换成套餐字段
                    '^\\[|\\]$',''),'\"',''),',')
    ) exploded_table AS pg_dish_id
    WHERE 
        ds = MAX_PT('argo_2_dev.src_scm_config_field_value_group_hf')
        AND config_values_json LIKE '%yxppzcs%'
        AND GET_JSON_OBJECT(config_values_json,'$.typeOne') = '2'
) a
left join pg_tb
on a.pg_dish_id = tb.pg_dish_code


SELECT tb.pg_dish_code AS package_dish_code
      ,tb.store_code
      ,tb.shop_id       --门店id
      ,tb.dish_unicode  --关联菜品信息
FROM tb 
WHERE tb.store_name = ' '




select *
from argo_2_dev.src_scm_config_field_value_group_hf
where ds = max_pt('argo_2_dev.src_scm_config_field_value_group_hf')
AND config_values_json LIKE '%yxppzcs%' and GET_JSON_OBJECT(config_values_json,'$.typeOne') = '2'
limit 100


SELECT dish_code,dish_name,relate_id,shop_id
                    FROM udi.ods_pcm_pro_dish_df
                    WHERE ds = '${bizdate}' 
                    -- AND dr = 'N'
                    -- AND dish_type = '4'
                    and dish_code like '%1000001376%'


select *
FROM cmdm.dim_itm_dish
                        WHERE ds = '${bizdate}' 
                        -- AND is_sale = 'Y'
                        -- AND is_delete = 'N'
                        and dish_unicode = '*'

                        select *
                        FROM udi.ods_pcm_pro_dish_standard_di
                        WHERE ds = '${bizdate}'
                        AND dish_unicode = '*'


select *
from (
SELECT st.store_code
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
            FROM (SELECT *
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
                        GROUP BY pos_store_id,dish_id,dish_code,dish_unicode,standard_id) AS m 
                ON c.shop_id = m.pos_store_id
                AND c.dish_id = m.dish_id
                AND c.dish_standard_relate_id = m.standard_id
            LEFT JOIN (SELECT shop_id,dish_unicode,relate_id
                        FROM udi.ods_pcm_pro_dish_standard_di
                        WHERE ds = '${bizdate}'  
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
                        GROUP BY pos_store_id,dish_code,dish_unicode,dish_type_children_code,dish_type_children_name
                        ) AS dh
                ON c.shop_id = dh.pos_store_id
                AND NVL(m.dish_unicode,m2.dish_unicode) = dh.dish_unicode
) where dish_unicode = '*'

pos_store_id,config,begintime,endtime,typeone,timesnumber,dish_unicode,lg

create table argo_2_dev.lj_test_package_gy_test (
    pos_store_id string,
    store_name string,
    config string,
    begintime string,
    endtime string,
    typeone string,
    timesnumber string,
    dish_unicode string,
    dish_name string
)

drop table argo_2_dev.lj_test_package_gy_test


select t1.*,t2.dish_name
from 
(
select *
from argo_2_dev.lj_test_package_gy_test
where  store_name = '北京新三十五店' and config='可口可乐营销套餐') t1
left join (
    select pos_store_id,dish_unicode,dish_name
    from cmdm.dim_itm_dish
    where ds = max_pt('cmdm.dim_itm_dish')
    group by pos_store_id,dish_unicode,dish_name
) t2
on t1.pos_store_id = t2.pos_store_id
and t1.dish_unicode = t2.dish_unicode




with pg_tb AS (SELECT st.store_code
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
            FROM (SELECT *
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
                        GROUP BY pos_store_id,dish_id,dish_code,dish_unicode,standard_id) AS m 
                ON c.shop_id = m.pos_store_id
                AND c.dish_id = m.dish_id
                AND c.dish_standard_relate_id = m.standard_id
            LEFT JOIN (SELECT shop_id,dish_unicode,relate_id
                        FROM udi.ods_pcm_pro_dish_standard_di
                        WHERE ds = '${bizdate}'  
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
                        GROUP BY pos_store_id,dish_code,dish_unicode,dish_type_children_code,dish_type_children_name
                        ) AS dh
                ON c.shop_id = dh.pos_store_id
                AND NVL(m.dish_unicode,m2.dish_unicode) = dh.dish_unicode
            )

            select *
            from pg_tb
            where shop_id = '6BE143F4EFB07B86000163E32A492012'


SELECT dish_code,dish_name,relate_id,shop_id
                    FROM udi.ods_pcm_pro_dish_df
                    WHERE ds = '${bizdate}' 
                    AND dr = 'N'
                    AND dish_type = '4'
                    and dish_code = '1000001359'
                    and shop_id = '6BE143F4EFB07B86000163E32A492012'

SELECT name,sort_no,id,shop_id,dish_relate_id,group_type
                    FROM udi.ods_ipms_pro_dish_group_df 
                    WHERE ds = '${bizdate}'
                    AND dr = 'N' 
                    and dish_relate_id='a0eb57f9445a4ab1bf06b4ec89940a4a' and shop_id = '6BE143F4EFB07B86000163E32A492012'

SELECT *
                    FROM udi.ods_ipms_pro_dish_group_detail_df AS c
                    WHERE c.ds = '${bizdate}'
                    AND c.dr = 'N'
                    AND group_relate_id in ('717B760309C121100019C0DBEABB7000','717B760309C121100019C0DBEABB7001','717B760309C121100019C0DBEABB7002','717B760309C121100019C0DBEABB7004','717B760309C121100019C0DBEABB7005','717B760309C121100019C0DBEABB7003')
                    and shop_id = '6BE143F4EFB07B86000163E32A492012'

SELECT pos_store_id,dish_id,dish_unicode,standard_id,mdm_dish_id,dish_name
                        FROM cmdm.dim_itm_dish
                        WHERE ds = '${bizdate}' 
                        GROUP BY pos_store_id,dish_id,dish_code,dish_unicode,standard_id,mdm_dish_id,dish_name
                        having pos_store_id='6BE143F4EFB07B86000163E32A492012' and dish_id in ('6C30EED83C7B11C600197D50949F6000','71731B7B25E98642000000001395C000','6C9C6DC05F8A1B290000000001F4C000','6CE9A44398A870530000000011A17000','6C68B4AAA6C2EAD00000000001FF2000','6C30EE8B1C7B11C600197D50949F6000','6C30EE93547B11C600197D50949F6000','6C30EE8EB87B11C600197D50949F6000','6C30EE8D8E7B11C600197D50949F6000','6C30EE66097B11C600197D50949F6000','6C30EE84557B11C600197D50949F6000','6C30EEE6EB7B11C600197D50949F6000','6C68B3EA6E633E8100000000115E1000','6C30EE5DFC7B11C600197D50949F6000','6C30EE64C17B11C600197D50949F6000','71E646AFB6D3FCB300000000125CE017','6C30EECE227B11C600197D50949F6000')
                        -- and mdm_dish_id in ('C27059F7600000008E0000000035700F','71731B7B3EE98642000000001395C000','6C9C6DC0768A1B290000000001F4C000','6CE9A443B0A870530000000011A17000','6C68B4AABBC2EAD00000000001FF2000','6C30EE8B447B11C600197D4BA8DB3001','E9313A283C0000008200000000140000','E973794D70000000FB0000000014B000','58BC387048E25C06000163E2C311002C','6C30EE66397B11C600197D4BA8DB3002','379e782d983c43d8835b598d88bb9825','E95FF69104000000C600000000140000','6C68B3EA85633E8100000000115E1000','E95A7DDE84000000C600000000140000','6C30EE64F17B11C600197D4BA8DB3002','71E646B0BAD3FCB300000000125CE000','6C30EECE4D7B11C600197D4BA8DB3002')
                        -- and standard_id in ('C2705950040000008E00000000357007','C270594F800000008E00000000357001','67A4F3C95E67BB67000000000C062000','67BEAFCE55C495010000000001C3C000','679691147027704300000000138F8000','C2A73EFA50000000AA90000000205000','C270594FCC0000008E00000000357003','C3F859BE28000000980000000035700B','C270594FBC0000008E00000000357008','C23FF73B78000000CE40000000205000','3d866f28ce8248a2ae7b6440c6c7909e','C3F859BE3C0000009800000000357007','692DEC8B9B4DB8AB0000000013CFD000','C3F859BEEC0000009800000000357000','C24027ED54000000D4C0000000205000','6EA946D7857F82C90000000013D65000','550F48012D686F59000163E163B6C000')

select shop_id,t1.dish_unicode,relate_id,dish_name
from (
SELECT shop_id,dish_unicode,relate_id
FROM udi.ods_pcm_pro_dish_standard_di
WHERE ds = '${bizdate}'  
and shop_id ='6BE143F4EFB07B86000163E32A492012'
and relate_id in ('C27059F7600000008E0000000035700F','71731B7B3EE98642000000001395C000','6C9C6DC0768A1B290000000001F4C000','6CE9A443B0A870530000000011A17000','6C68B4AABBC2EAD00000000001FF2000','6C30EE8B447B11C600197D4BA8DB3001','E9313A283C0000008200000000140000','E973794D70000000FB0000000014B000','58BC387048E25C06000163E2C311002C','6C30EE66397B11C600197D4BA8DB3002','379e782d983c43d8835b598d88bb9825','E95FF69104000000C600000000140000','6C68B3EA85633E8100000000115E1000','E95A7DDE84000000C600000000140000','6C30EE64F17B11C600197D4BA8DB3002','71E646B0BAD3FCB300000000125CE000','6C30EECE4D7B11C600197D4BA8DB3002')
GROUP BY shop_id,dish_unicode,relate_id
) t1 
left join (
    select pos_store_id,dish_unicode,dish_name
    from cmdm.dim_itm_dish
    where ds = max_pt('cmdm.dim_itm_dish')
    group by pos_store_id,dish_unicode,dish_name
) t2
on t1.shop_id = t2.pos_store_id and t1.dish_unicode = t2.dish_unicode


select shop_id,t2.dish_unicode,dish_standard_relate_id,dish_name
from (
SELECT shop_id,show_name,dish_standard_relate_id,dish_relate_id
FROM udi.ODS_IPMS_PRO_POT_DISH_DF
WHERE ds = '${bizdate}'  
and shop_id ='6BE143F4EFB07B86000163E32A492012'
and id in ('C27059F7600000008E0000000035700F','71731B7B3EE98642000000001395C000','6C9C6DC0768A1B290000000001F4C000','6CE9A443B0A870530000000011A17000','6C68B4AABBC2EAD00000000001FF2000','6C30EE8B447B11C600197D4BA8DB3001','E9313A283C0000008200000000140000','E973794D70000000FB0000000014B000','58BC387048E25C06000163E2C311002C','6C30EE66397B11C600197D4BA8DB3002','379e782d983c43d8835b598d88bb9825','E95FF69104000000C600000000140000','6C68B3EA85633E8100000000115E1000','E95A7DDE84000000C600000000140000','6C30EE64F17B11C600197D4BA8DB3002','71E646B0BAD3FCB300000000125CE000','6C30EECE4D7B11C600197D4BA8DB3002')
-- GROUP BY shop_id,show_name,dish_standard_relate_id
) t1 
left join (
    select pos_store_id,dish_unicode,dish_name,relate_id
    from cmdm.dim_itm_dish
    where ds = max_pt('cmdm.dim_itm_dish')
) t2
on t1.shop_id = t2.pos_store_id and t1.dish_relate_id = t2.relate_id

select t1.id,t1.shop_id,inner_code,mdm_dish_id,standard_id,standard_code,dish_standard_relate_id,pot_type_relate_id,price,dish_name
from
(
    SELECT id,shop_id,dish_relate_id,dish_standard_relate_id,pot_type_relate_id,price,inner_code
    FROM udi.ODS_IPMS_PRO_POT_DISH_DF
    WHERE ds = '${bizdate}'  
    and id in ('C27059F7600000008E0000000035700F','71731B7B3EE98642000000001395C000','6C9C6DC0768A1B290000000001F4C000','6CE9A443B0A870530000000011A17000','6C68B4AABBC2EAD00000000001FF2000','6C30EE8B447B11C600197D4BA8DB3001','E9313A283C0000008200000000140000','E973794D70000000FB0000000014B000','58BC387048E25C06000163E2C311002C','6C30EE66397B11C600197D4BA8DB3002','379e782d983c43d8835b598d88bb9825','E95FF69104000000C600000000140000','6C68B3EA85633E8100000000115E1000','E95A7DDE84000000C600000000140000','6C30EE64F17B11C600197D4BA8DB3002','71E646B0BAD3FCB300000000125CE000','6C30EECE4D7B11C600197D4BA8DB3002')
    -- group by id,shop_id,dish_relate_id,dish_standard_relate_id
) t1
left join (
    select pos_store_id,dish_unicode,relate_id,standard_code,mdm_dish_id,standard_id,dish_price,dish_name
    from cmdm.dim_itm_dish
    where ds = '${bizdate}'
    -- group by pos_store_id,dish_unicode,relate_id,standard_code
) t2
on t1.shop_id = t2.pos_store_id and t1.dish_relate_id = t2.relate_id AND T1.inner_code = T2.dish_unicode
WHeRE T1.SHOP_ID = '6BE143F4EFB07B86000163E32A492012'




select *
from cmdm.dim_itm_dish
    where ds = '${bizdate}'
    and pos_store_id='6BE143F4EFB07B86000163E32A492012' and 
    dish_unicode in ('13126',
'13127')

select *
FROM udi.ODS_IPMS_PRO_POT_DISH_DF
    WHERE ds = '${bizdate}' 
    and shop_id ='6BE143F4EFB07B86000163E32A492012'
    and dish_relate_id='6EA946D7857F82C90000000013D65000'


SELECT *
FROM udi.ods_pcm_pro_dish_standard_di
WHERE ds = '${bizdate}'  
and shop_id = '6BE143F4EFB07B86000163E32A492012'
01-0154-012003



select t1.shop_id,t2.dish_unicode,t3.dish_name,t3.standard_name
from
(
    SELECT id,shop_id,dish_relate_id,dish_standard_relate_id,pot_type_relate_id,price,inner_code
    FROM udi.ODS_IPMS_PRO_POT_DISH_DF
    WHERE ds = '${bizdate}'  
    and shop_id = '6BE143F4EFB07B86000163E32A492012'
    and id in ('C27059F7600000008E0000000035700F','71731B7B3EE98642000000001395C000','6C9C6DC0768A1B290000000001F4C000','6CE9A443B0A870530000000011A17000','6C68B4AABBC2EAD00000000001FF2000','6C30EE8B447B11C600197D4BA8DB3001','E9313A283C0000008200000000140000','E973794D70000000FB0000000014B000','58BC387048E25C06000163E2C311002C','6C30EE66397B11C600197D4BA8DB3002','379e782d983c43d8835b598d88bb9825','E95FF69104000000C600000000140000','6C68B3EA85633E8100000000115E1000','E95A7DDE84000000C600000000140000','6C30EE64F17B11C600197D4BA8DB3002','71E646B0BAD3FCB300000000125CE000','6C30EECE4D7B11C600197D4BA8DB3002')
    -- group by id,shop_id,dish_relate_id,dish_standard_relate_id
) t1
left join (
    SELECT shop_id,dish_unicode,relate_id
    FROM udi.ods_pcm_pro_dish_standard_di
    WHERE ds = '${bizdate}'  
) t2
on t1.shop_id = t2.shop_id
and t1.dish_standard_relate_id = t2.relate_id
left join (
    select pos_store_id,dish_unicode,relate_id,standard_code,mdm_dish_id,standard_id,dish_price,dish_name,standard_name
    from cmdm.dim_itm_dish
    where ds = '${bizdate}'
) t3
on t1.shop_id = t3.pos_store_id and t2.dish_unicode = t3.dish_unicode


select *
from (
select *,2 as flag
from argo_2_dev.dws_chain_scm_material_change_record_df
where ds = '20260510'
union all
select *,1 as flag
from argo_2.dws_chain_scm_material_change_record_df
where ds = '20260510'
)
order by shop_id,material_code,busi_date,flag
limit 5000