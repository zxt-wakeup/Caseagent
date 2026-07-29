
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
    a.ds = '${todayhh}'
    AND b.ds = '${todayhh}'
    AND c.ds = '${todayhh}'
    AND a.status = 0
    AND a.filter_date = CONCAT(
        SUBSTR('${today}', 1, 4),
        '-',
        SUBSTR('${today}', 5, 2),
        '-',
        SUBSTR('${today}', 7, 2)
    );

---
SELECT
  data_id,
  adb_time,
  mbr_id,
  tag_detail,
  double_map,
  string_map,
  bigint_map,
  etl_time,
  ds
 FROM uds.ads_mbr_cdp_tag_detail_df
 WHERE ds = '20251104' limit 100;