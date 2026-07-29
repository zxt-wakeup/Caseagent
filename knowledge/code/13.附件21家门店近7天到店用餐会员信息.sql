--odps sql 
--********************************************************************--
--创建时间:2023-07-14 16:47:14
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select count(distinct mbr.mbr_mobile)
from (select mbr_id,
             mbr_mobile
      from cmdm.dim_mbr_basic
      where ds = '20230713') mbr
         inner join
     (select distinct mbr_id
      from edw_prd.dwd_trd_pos_bill_di
      where ds between '20230707' and '20230713'
        AND pay_status = '2'
        AND store_type = '大陆' -- AND (mbr_id IS NOT NULL OR mbr_id != '')
        AND sales_mode = 1      -- '堂吃'
        AND is_empl_dining = 0  -- 非员工餐
        AND busi_table_cou > 0  -- 桌数大于0，也就是下了锅底的订单
        AND store_name in
            ('宜兴一店', '兴化一店', '溧阳一店', '泰兴一店', '江阴二店', '靖江一店', '江阴三店', '丹阳二店', '宜兴二店',
             '邳州一店', '高邮一店', '丹阳一店', '丰县一店', '宝应一店', '盱眙一店', '泗阳一店', '新沂一店', '仪征一店',
             '涟水一店', '扬中一店', '江阴一店')) pos
     on mbr.mbr_id = pos.mbr_id
;