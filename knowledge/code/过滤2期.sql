SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = '${todayhh}'
        AND b.ds = '${todayhh}'
        AND c.ds = '${todayhh}'
         AND a.status = 0
;


---
SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag_init
 WHERE ds = '2025090917';

 --
 INSERT OVERWRITE TABLE udi_dev.dwd_muti_cdp_package_filter_flag PARTITION(ds)
 SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag
 WHERE ds = '2025090917';
 ---
 select * from udi_dev.dwd_muti_cdp_package_filter_flag where ds='2025090917';

 --

 SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag
 WHERE ds = '2025090918';

 --
  SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091018
        AND b.ds = 2025091018
        AND c.ds = 2025091018
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250910', 1, 4),
            '-',
            SUBSTR('20250910', 5, 2),
            '-',
            SUBSTR('20250910', 7, 2)
         )
        ;


---
SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091108
        AND b.ds = 2025091108
        AND c.ds = 2025091108
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250911', 1, 4),
            '-',
            SUBSTR('20250911', 5, 2),
            '-',
            SUBSTR('20250911', 7, 2)
         )
        ;

---
SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag
 WHERE ds = '2025091108';


 --
 select store_name,ds as 日期,COUNT(1) as 桌数
 from  edw_prd.dws_mbr_pos_bill_di where ds>=20250811 and store_name in('杭州十七店','深圳三十六店') GROUP BY store_name,ds;

 --
 SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag
 WHERE ds = '2025091112';

 ---
 SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091308
        AND b.ds = 2025091308
        AND c.ds = 2025091308
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250913', 1, 4),
            '-',
            SUBSTR('20250913', 5, 2),
            '-',
            SUBSTR('20250913', 7, 2)
         )
         and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        ;

--
  SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091312
        AND b.ds = 2025091312
        AND c.ds = 2025091312
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250913', 1, 4),
            '-',
            SUBSTR('20250913', 5, 2),
            '-',
            SUBSTR('20250913', 7, 2)
         )
        and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        ;
---
 SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091218
        AND b.ds = 2025091218
        AND c.ds = 2025091218
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250912', 1, 4),
            '-',
            SUBSTR('20250912', 5, 2),
            '-',
            SUBSTR('20250912', 7, 2)
         )
        and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        and marketing_detail not like "%MKax%"
        ;

---
SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091317
        AND b.ds = 2025091317
        AND c.ds = 2025091317
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250913', 1, 4),
            '-',
            SUBSTR('20250913', 5, 2),
            '-',
            SUBSTR('20250913', 7, 2)
         )
        and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        and marketing_detail not like "%MKax%"
        ;
---

       SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091414
        AND b.ds = 2025091414
        AND c.ds = 2025091414
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250914', 1, 4),
            '-',
            SUBSTR('20250914', 5, 2),
            '-',
            SUBSTR('20250914', 7, 2)
         )
        and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        and marketing_detail not like "%MKax%"
        and filename is not NULL 
        ;
--
SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag
 WHERE ds = '2025091414';

 --
 SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag
 WHERE ds = '2025091415';

 ---
--  CREATE TABLE IF NOT EXISTS uat.belong_store_name_1 LIFECYCLE 30 as 
-- select 
    
--   belong_store_name,
  
--  FROM edw_prd.dws_mbr_belong_df
--  WHERE ds = '20250914';
 
--- 
SELECT COUNT(1) from cmdm.dim_mbr_private_basic 
WHERE ds=20250901  and unionid!='';

--
     SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091413
        AND b.ds = 2025091413
        AND c.ds = 2025091413
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250914', 1, 4),
            '-',
            SUBSTR('20250914', 5, 2),
            '-',
            SUBSTR('20250914', 7, 2)
         )
        and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        and marketing_detail not like "%MKax%"
        and filename is not NULL 
        ;

--
SELECT
  filter_config_id,
  config_detail_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_muti_cdp_package_filter_flag_init
 WHERE ds = '2025091517' and filter_config_id='100298';

 ---
     SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091608
        AND b.ds = 2025091608
        AND c.ds = 2025091608
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250916', 1, 4),
            '-',
            SUBSTR('20250916', 5, 2),
            '-',
            SUBSTR('20250916', 7, 2)
         )
        and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        and marketing_detail not like "%MKax%"
        and filename is not NULL 
        and output_package_name not like "%/%"
        and marketing_detail not like "%null%"
        ;

---
 ---
     SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091518
        AND b.ds = 2025091518
        AND c.ds = 2025091518
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250915', 1, 4),
            '-',
            SUBSTR('20250915', 5, 2),
            '-',
            SUBSTR('20250915', 7, 2)
         )
        and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        and marketing_detail not like "%MKax%"
        and filename is not NULL 
        and output_package_name not like "%/%"
        and marketing_detail not like "%null%"
        ;


---
select * from alg_prd.dws_mbr_belong_df_alg
where ds=20250827 and mbr_id in ('n-75382337553024',
 '1-10285254164',
 'n-55612058',
 '1-16303569797',
 '0300000057096153',
 'n-114311919095072',
 '1-10147426133',
 'n-63572284',
 '0100000058337770',
 '0100000057691688',
 '1-18574514707',
 'n-33355648');

 ---
 SELECT
    cast(store_code as string),
    store_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds =MAX_PT('cmdm.dim_pub_store_basic') 
    and store_name in ('北京一店','北京四十三店','北京五十一店');

    
--
select * from alg_prd.dws_mbr_belong_df_alg
where ds=20250827 and belong_store_name='北京一店';

---

       SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091712
        AND b.ds = 2025091712
        AND c.ds = 2025091712
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250917', 1, 4),
            '-',
            SUBSTR('20250917', 5, 2),
            '-',
            SUBSTR('20250917', 7, 2)
         )
        and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        and marketing_detail not like "%MKax%"
        and filename is not NULL 
        and output_package_name not like "%/%"
        and marketing_detail not like "%null%"
        ;


--
select * from udi.src_multi_cdp_config_detail c WHERE ds = 2025091712 and id in (
    select filter_config_id from udi.src_multi_cdp_package_filter_queen c WHERE ds = 2025091712 and status = 0
);

---
       SELECT
        a.filter_config_id AS config_id,
        a.filename,
        a.status,
        a.config_detail_id,
        a.filter_date,
        b.filter_method_type,
        b.filter_ratio,
        c.algorithm_model_code as model_id,
        c.scene,
        c.status,
        c.marketing_type,
        c.marketing_detail,
        c.output_package_name,
        c.store_id
    FROM
        udi.src_multi_cdp_package_filter_queen a
    LEFT JOIN
        udi.src_multi_cdp_algorithm_filter_config b
    ON
        a.filter_config_id = b.id
    LEFT JOIN
        udi.src_multi_cdp_config_detail c
    ON
        a.filter_config_id = c.filter_config_id and a.config_detail_id = c.id
    WHERE
        a.ds = 2025091718
        AND b.ds = 2025091718
        AND c.ds = 2025091718
         AND a.status = 0
        AND a.filter_date = CONCAT(
            SUBSTR('20250917', 1, 4),
            '-',
            SUBSTR('20250917', 5, 2),
            '-',
            SUBSTR('20250917', 7, 2)
         )
        and ((c.algorithm_model_code in (1,2) and marketing_type like "%券%")
                OR  (c.algorithm_model_code in (3) and marketing_type like "%文案%"))
        and marketing_detail not like "%MKax%"
        and filename is not NULL 
        and output_package_name not like "%/%"
        and marketing_detail not like "%null%"
        ;

---
select * from  udi.src_multi_cdp_package_filter_queen a
where a.ds = 2025091718 and filter_config_id = 100064;



---
 SELECT
  store_code,
  store_name
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20250901' and store_name like "%品牌%";


 ---
 SELECT
    a.filter_config_id AS config_id,
    a.file_name,
    b.algorithm_model_code,
    b.filter_method_type,
    b.filter_ratio,
    c.discount_condition_type,
    c.discount_condition_value,
    c.discount_value,
    c.coupon_type,
    a.batch_num
FROM
    udi.src_cdp_package_filter_queen a
LEFT JOIN
    udi.src_cdp_algorithm_filter_config b
ON
    a.filter_config_id = b.id
LEFT JOIN
    udi.src_cdp_coupon_rule_config c
ON
    a.filter_config_id = c.filter_config_id
WHERE
    a.ds = '2025091908'
    AND b.ds = '2025091908'
    AND c.ds = '2025091908'
    AND a.status = 0
    AND a.filter_date = CONCAT(
        SUBSTR('20250919', 1, 4),
        '-',
        SUBSTR('20250919', 5, 2),
        '-',
        SUBSTR('20250919', 7, 2)
    );

---
SELECT
  filter_config_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_cdp_package_filter_flag
 WHERE ds = '2025091908';