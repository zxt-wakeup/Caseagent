
SELECT
    c.dish_code,
    c.dish_unicode,
    dish_name,
    busi_date,
    CASE
        WHEN SUBSTR(open_time_ex, 12, 2) >= '09'
         AND SUBSTR(open_time_ex, 12, 2) < '22'
            THEN '白班'
        ELSE '夜班'
    END AS work_shift,
    SUM(quantity) AS dish_sales
FROM edw_prd.dwd_trd_order_di AS a
left join (
	select mdm_dish_id,dish_code,standard_id,standard_name,dish_unicode
        ,CASE
            WHEN store_name RLIKE '香港|澳门' THEN 0
            WHEN store_name RLIKE '台湾' THEN 5
            ELSE consumption_rate
        END AS consumption_rate
		,ds
    from cmdm.dim_itm_dish
    -- where ds='${bizdate}'
	where substr(ds,1,6)=substr('${bizdate}',1,6)
) c
on a.dish_connect_stan_id=c.mdm_dish_id
and a.ds = c.ds
    WHERE SUBSTR(a.ds,1,6)=SUBSTR('${bizdate}',1,6)
	    AND (is_combo_detail IS NULL OR is_combo_detail = 'N') --剔除套餐明细数据
	    AND dish_type IN ('1', '3', '4') --
		AND store_name = '北京八十三店'
        AND c.dish_code = '90000100'
        AND NVL(dish_abnormal_status,'') NOT IN ('retreat','freeBenefit')
GROUP BY
    c.dish_code,
    c.dish_unicode,
    dish_name,
    busi_date,
    CASE
        WHEN SUBSTR(open_time_ex, 12, 2) >= '09'
         AND SUBSTR(open_time_ex, 12, 2) < '22'
            THEN '白班'
        ELSE '夜班'
    END
;
