--odps sql 
--********************************************************************--
--创建时间:2023-06-14 15:51:42
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--edw_prd.dwd_mbr_coupon_record_df--券核销明细
SELECT
CASE
       WHEN activity_type1 in ("MALL","EQUITY") THEN activity_type1
       WHEN (remark LIKE '%抖音%' OR remark LIKE '%美团%' OR remark LIKE '%点评%' OR remark LIKE '%招行%' ) THEN 'THIRD'
       WHEN (remark LIKE '%私域%' OR remark like '%社群%') THEN 'PRIVATE_DOMAIN'
       WHEN remark LIKE '%嗨捞卡%' THEN 'HILAO'
       WHEN (remark LIKE '%弥补%' OR remark LIKE '维护') THEN 'MAKE_UP'
       WHEN remark LIKE '%门店%' THEN 'STORE'
       WHEN remark LIKE '%会员部%' THEN 'MBR'
       ELSE 'OTHER' END AS activity_type2
    from
    (
      select *,
      CASE WHEN channel = '捞币商城' THEN 'MALL' -- 捞币兑换
            WHEN (remark not like '%私域%' AND remark not like '%入群礼%' AND remark not like '%抖音%' AND remark not like '%美团%' AND remark not like '%点评%' AND remark not like '%招行%' AND (remark LIKE '%新人%' OR remark LIKE '%常客%' OR remark LIKE '%升级%' OR remark LIKE '%生日%' OR remark LIKE '%转赠%')) THEN 'EQUITY' -- 会员权益
            ELSE 'ACTIVITY'
      END AS activity_type1,
      row_number() OVER (partition by check_code ORDER BY coupon_price desc,verifi_time asc) rn 
      from edw_prd.dwd_mbr_coupon_record_df
      where is_hx='Y' and ds='${bizdate}'
    ) a where rn = 1
),