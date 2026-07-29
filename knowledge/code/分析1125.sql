--- 
set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241102'
    and bill.ds<='20241108'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) IN (11,12,13,18,19,20)
    and HOUR(open_time) IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name in ('南京十七店','南京二十六店');

--- 
set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241109'
    and bill.ds<='20241115'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) IN (11,12,13,18,19,20)
    and HOUR(open_time) IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name in ('南京十七店','南京二十六店');
---

set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241102'
    and bill.ds<='20241108'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0

    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name in ('南京十七店','南京二十六店');

--- 
set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241109'
    and bill.ds<='20241115'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name in ('南京十七店','南京二十六店');





set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241102'
    and bill.ds<='20241108'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) not IN (11,12,13,18,19,20)
    and HOUR(open_time) not IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name in ('南京十七店','南京二十六店');

--- 
set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241109'
    and bill.ds<='20241115'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) not IN (11,12,13,18,19,20)
    and HOUR(open_time) not IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num)
SELECT * from ftl where store_name in ('南京十七店','南京二十六店');