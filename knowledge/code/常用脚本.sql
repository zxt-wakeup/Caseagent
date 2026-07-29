--odps sql 
--********************************************************************--
--创建时间:2023-07-14 14:51:41
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--账单
SELECT account_emp_id
               ,mbr_id
			   ,pos_id,store_code ,store_type 
	   FROM    edw_prd.dwd_trd_pos_bill_di
       WHERE   ds >= concat(substring('${bizdate}', 1, 6), '01')
		 AND   ds <= '${bizdate}'
		 and   pay_status='2'
		 and   bill_origin_money>0                               --完全0账单不取。但是有一种情况是用了优惠券导致实付为0的但是点了菜的，这种取
         AND   mbr_id IS NOT NULL
         AND   account_emp_id IS NOT NULL   

--门店
SELECT  store_no
        ,store_code
        ,store_name
        ,city_name
FROM    cmdm.dim_pub_store_basic
WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")

--会员等级
SELECT  mbr_id
        ,mbr_level_name
        ,mbr_mobile
        ,mbr_name
        ,nick_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
AND     mbr_status_code = '0'

