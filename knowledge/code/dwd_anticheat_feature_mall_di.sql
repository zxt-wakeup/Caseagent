--@exclude_input=udi.ods_himall_per_customer_receive_di
--@exclude_output=alg_prd.dwd_anticheat_feature_di

WITH  mall_address AS(
  SELECT mobile,address,cnt
  FROM
  (
    SELECT mobile,address,cnt
    ,ROW_NUMBER() OVER (PARTITION BY mobile ORDER BY cnt desc) as rn
    FROM
    (
      SELECT
      mobile
      ,CONCAT(province_name,"_",city_name,"_",address,"_",receiver) as address
      ,COUNT(1) as cnt
      FROM
      udi.ods_himall_per_customer_receive_di
      WHERE ds>=20221228 and ds<='${bizdate}'
      and length(mobile)=11 and length(address)>=5
      GROUP BY mobile,CONCAT(province_name,"_",city_name,"_",address,"_",receiver)
    ) a
  ) b where rn = 1
),
  mobile_mbr AS (
    SELECT
         mobile,
         customer_id as mbr_id
    FROM
    udi.ods_himall_per_customer_receive_di
    WHERE ds>=20221228 and ds<='${bizdate}'
    and length(mobile)=11 and substr(mobile,1,3) in ('193', '170', '172', '177', '171', '191', '180', '156', '136', '176', '130', '185', '198', '155', '196', '157', '166', '183', '186', '153', '141', '173', '134', '195', '135', '162', '140', '145', '158', '178', '132', '181', '199', '184', '131', '167', '175', '138', '149', '139', '190', '137', '187', '189', '159', '182', '165', '148', '188', '174', '197', '144', '146', '147', '152', '151', '133', '150')
    GROUP BY mobile,customer_id
  ),
 order AS (
       SELECT
  mbr_id,pay_score,pay_money
  FROM
  edw_prd.dwd_himall_order_df
  WHERE ds=${bizdate}
  AND is_after_sale = 0
 ),
  order_stat AS (
    SELECT
     mobile
    ,COUNT(distinct mbr_id) as mall_order_mbr_cnt
     ,COUNT(1) as mall_order_cnt
     ,SUM(pay_score) as pay_score
      ,SUM(pay_money) as pay_money
      ,SUM(if(pay_score>0,1,0)) as mall_score_order_cnt
     ,SUM(if(pay_money>0,1,0)) as mall_money_order_cnt
    FROM
    (
    select
    mobile_mbr.mobile
    ,mobile_mbr.mbr_id
    ,order.pay_score
    ,order.pay_money
    FROM mobile_mbr JOIN order on mobile_mbr.mbr_id = order.mbr_id
    ) a group by mobile
  ),
  rslt AS (
    SELECT
        a.mobile
        ,a.mbr_cnt
        ,mall_order_mbr_cnt
        ,mall_order_cnt
        ,pay_score
        ,pay_money
        ,mall_score_order_cnt
        ,mall_money_order_cnt
        ,address
    FROM
    (
      SELECT
          mobile,count(distinct mbr_id) as mbr_cnt
      FROM
      mobile_mbr group by mobile
    ) a LEFT OUTER JOIN order_stat on a.mobile = order_stat.mobile
    LEFT OUTER JOIN mall_address on a.mobile = mall_address.mobile
  )
  INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_feature_di
PARTITION (ds='${bizdate}',type='mall_mobile')
  SELECT 
    mobile
    ,CONCAT_WS("|",mbr_cnt -- 1
,nvl(rslt.mall_order_mbr_cnt,0)  -- 2
,nvl(rslt.mall_order_cnt,0) -- 3
,nvl(rslt.pay_score,0)  -- 4
,nvl(rslt.pay_money,0) -- 5
,nvl(rslt.mall_score_order_cnt,0) -- 6
,nvl(rslt.mall_money_order_cnt,0) -- 7
,nvl(rslt.address,0) -- 8
),"0" AS code
,"" AS rule_code
FROM 
rslt