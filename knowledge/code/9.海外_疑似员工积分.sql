SELECT  *
FROM    uds.ads_pub_grant_store_df
WHERE   ds = '${bizdate}'
AND     store_no IN ('380109','400107','400110','140205','420108','420102','470104','380105','140213','140213','150407','380110','380110')
;

SELECT  DISTINCT store_code
        ,store_no
        ,store_number
FROM    uds.ads_pub_grant_store_df
WHERE   ds = '${bizdate}'
;

-- uds.ads_mbr_abnormal_operator_mi :
SELECT  account_emp_id
        ,mbr_id
        ,pos_id
        ,store_code
FROM    edw_prd.dwd_trd_pos_bill_di
;

-- edw_prd.dwd_trd_pos_bill_di:
SELECT  t_emp_bill.employee_code AS account_emp_id --结账服务员ID
FROM    udi.ods_pos_pro_table_bill_df t_pos --账单表								
LEFT JOIN udi.ods_pos_pro_employee_df t_emp_bill
ON      t_pos.close_bill_waiter_id = t_emp_bill.id
AND     t_emp_bill.ds = '${bizdate}'


-- 海外将 ods_pos_pro_employee_df 接入