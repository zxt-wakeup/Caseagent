--odps sql 
--********************************************************************--
--创建时间:2025-02-20 17:19:32
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
select bill_times,COUNT(1) from (
select a.mbr_id,bill_times,c.decrypt_mobile from(
SELECT
  a.mbr_id,
  busi_date,
  belong_store_code,
  belong_city_name,
  belong_province_name,
  bill_cou,
  last_bill_time,
  belong_store_name,
  COUNT(b.bill_money) as bill_times
 FROM edw_prd.dws_mbr_belong_df a
LEFT JOIN (SELECT mbr_id,bill_money from edw_prd.dws_mbr_pos_bill_di a where a.ds >=20250101  AND account_money > 0) b 
            on a.mbr_id = b.mbr_id 
 WHERE a.ds = '20250219' and a.belong_store_name in (
    '南京二十一店', '宜兴一店', '泰州一店', '徐州十一店', '邳州一店', '无锡八店', 
    '睢宁一店', '常州二店', '无锡一店', '无锡新三店', '淮安三店', '扬州五店', 
    '宿迁二店', '宿迁一店', '南京二十店', '南京三十六店', '常州八店', '扬州四店', 
    '高邮一店', '泰州二店', '靖江一店', '沛县新一店', '无锡二店', '宝应一店', 
    '南京十一店', '徐州五店', '泰州五店', '南京二十四店', '常州四店', '南京二十六店', 
    '泗阳一店', '丹阳一店', '南京九店', '南京三十三店', '无锡九店', '淮安四店', 
    '淮安二店', '徐州三店', '无锡七店', '宜兴二店', '南京一店', '徐州一店', 
    '涟水一店', '南京十二店', '无锡五店', '南京二十九店', '扬州新一店', '扬中一店', 
    '常州六店'
) GROUP BY   a.mbr_id,
  busi_date,
  belong_store_code,
  belong_city_name,
  belong_province_name,
  bill_cou,
  last_bill_time,
  belong_store_name) a 
  left JOIN (SELECT   ds
            ,mbr_id
            ,reg_time --注册时间
            ,mbr_mobile --注册渠道(参考枚举值)
            ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
            ,mbr_level_name
            FROM    cmdm.dim_mbr_basic --会员基础信息表
            WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
            AND     mbr_country = 'CN') c
            on a.mbr_id = c.mbr_id
    where c.decrypt_mobile is not null) GROUP BY bill_times
  ;
---
SELECT
  COUNT(DISTINCT mbr_id)
 FROM edw_prd.dws_mbr_belong_df a
 WHERE a.ds = '20250219' and a.belong_store_name in (
    '南京二十一店', '宜兴一店', '泰州一店', '徐州十一店', '邳州一店', '无锡八店', 
    '睢宁一店', '常州二店', '无锡一店', '无锡新三店', '淮安三店', '扬州五店', 
    '宿迁二店', '宿迁一店', '南京二十店', '南京三十六店', '常州八店', '扬州四店', 
    '高邮一店', '泰州二店', '靖江一店', '沛县新一店', '无锡二店', '宝应一店', 
    '南京十一店', '徐州五店', '泰州五店', '南京二十四店', '常州四店', '南京二十六店', 
    '泗阳一店', '丹阳一店', '南京九店', '南京三十三店', '无锡九店', '淮安四店', 
    '淮安二店', '徐州三店', '无锡七店', '宜兴二店', '南京一店', '徐州一店', 
    '涟水一店', '南京十二店', '无锡五店', '南京二十九店', '扬州新一店', '扬中一店', 
    '常州六店'
);

---
SELECT
  bill_money,bill_origin_money,account_money,reduce_money
 FROM edw_prd.dws_mbr_pos_bill_di
 WHERE ds = '20250304';