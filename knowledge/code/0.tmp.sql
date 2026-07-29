        select remark
                ,DATE_FORMAT(FROM_UNIXTIME(data_time),'%Y%m%d') as data_time
                ,DATE_FORMAT(FROM_UNIXTIME(data_time),'%Y%m')  as verifi_month 
                ,bill_origin_money
                ,actual_bill_money
                ,verify
                ,coupon_code
                ,sys_name
                ,pos_id
                ,mbr_id
                ,store_name
        from uds_dev.ads_mbr_coupon_hx_total_df
        where DATE_FORMAT(FROM_UNIXTIME(data_time),'%Y%m%d') >='20231001'
        and ((remark like '%客户服务部-总部发起-黑金排号挽留人群包CL%'
            or remark like '%客户服务部-总部发起-红银排号挽留人群包CL%'
            or remark like '%客户服务部-总部发起-黑金订餐挽留人群包CL%'
            or remark like '%客户服务部-总部发起-红银订餐挽留人群包CL%'
            or remark like '%客户服务部-总部发起-候补挽留人群包CL%'
            or remark like '%客户服务部-总部发起-订餐成功后取消人群包CL%'
            or remark like '%客户服务部-总部发起-差评投诉人群包CL%'
            or remark like '%客户服务部-总部发起-排号挽留人群包CL%'
            or remark like '%客户服务部-总部发起-候补挽留人群包CL%'
            or remark like '%客户服务部-总部发起-订餐成功后取消人群包CL%'
            or remark like '%客户服务部-总部发起-差评投诉人群包CL%'
            or remark like '%客户服务部-总部发起-订餐挽留人群包CL%'
            or remark like '%客户服务部-总部发起-私域客诉%'
            or remark like '%客户服务部-总部发起-排号客诉%'
            or remark like '%客户服务部-总部发起-订餐客诉%'
            or remark like '%客户服务部-总部发起-订餐弥补%'
            or remark like '%客户服务部-总部发起-订餐跨店%'
            or remark like '%客户服务部_短信_人群投放_评价挽留%'
            or remark like '%客户服务部_短信_人群投放_订餐挽留%'
            or remark like '%客户服务部_短信_人群投放_订座成功但取消挽留%'
            or remark like '%客户服务部_短信_人群投放_订餐候补挽留%'
            or remark like '%客户服务部_短信_人群投放_神秘嘉宾感恩活动%'
            or remark like '%客服部_短信_人群投放_跨店导流%'
            or remark like '%客服部_短信_人群投放_订餐失败%'
            or remark like '%客服部_短信_人群投放_排号失败%'
            or remark like '%138订餐弥补券包-方案1%'
            or remark like '%138订餐弥补券包-方案2%'
            or remark like '%138订餐弥补券包-方案3%'
            or remark like '%138订餐弥补券包-方案4%'
            
            or remark like '%客户服务部-总部发起-排号挽留人群包%'
            or remark like '%客户服务部-总部发起-候补挽留人群包%'
            or remark like '%客户服务部-总部发起-订餐成功后取消人群包%'
            or remark like '%客户服务部-总部发起-差评投诉人群包%'
            or remark like '%客户服务部-总部发起-订餐挽留人群包%'
                )
            or (remark like '%权益发放%' and sys_name in ('贺亚婷','亢亚飞','廖永凯')))
       group by  remark
            ,DATE_FORMAT(FROM_UNIXTIME(data_time), '%Y%m%d') 
            ,DATE_FORMAT(FROM_UNIXTIME(data_time),'%Y%m')
            ,bill_origin_money
            ,actual_bill_money
            ,verify
            ,coupon_code
            ,sys_name
            ,pos_id
            ,mbr_id
            ,store_name
;



SELECT  *
FROM    uds.ads_mbr_coupon_record_di
WHERE   ds = 20231226
;

SELECT  *
FROM    uds_dev.ads_mbr_coupon_hx_total_df
WHERE   ds = 20231226
;


SELECT * from edw_prd.dwd_trd_pos_bill_di WHERE ds = 20231226 and pos_id='60913C101512E16F034735A990320000';


SELECT * FROM edw_prd.dwd_mbr_new_coupon_record_df WHERE ds = 20231226 and  check_code='60913C101512E16F034735A990320000';



SELECT * FROM uds.ads_mbr_coupon_record_di WHERE ds = 20231226 and  pos_id='60913C101512E16F034735A990320000';



