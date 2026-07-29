--odps sql 
--********************************************************************--
--创建时间:2023-09-20 16:52:55
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dim_pub_store_basic_simple_0920 PARTITION (ds='${bizdate}' )
SELECT  
     t_org.org_id               AS store_code       --店铺ID          
    ,t_org.org_name             AS store_name       --店铺名称
    ,replace(t_org.store_type,'火锅店','')      AS store_type      --门店类别（大陆非大陆）
    ,t_org.zone_id              AS zone_id          --PS片区ID
    ,t_org.zone_name            AS zone_name        --PS片区名称
    ,t_org.org_country_name     AS country_name     --国家
    ,IF(t_org.store_type like '大陆%', t_org.org_province_name,t_org.store_city_name)     AS province_name    --省份
    ,IF(t_org.store_type like '大陆%', t_org.org_city_name,t_org.store_city_name)       AS city_name      --城市
    ,t_tydc.store_nickname          AS store_nickname   --门店别名
    ,NVL(t_pos.shop_no,t_yes_store.store_no)              AS store_no         --店铺ID
    ,NVL(t_pos.id,t_yes_store.pos_store_id)               AS pos_store_id     --pos系统的门店id
    ,t_zh.id                    AS wis_store_id     --智慧运营系统的shop_id
    ,t_mj.id                    AS mj_store_id      --美甲系统的shop_id
    ,t_yes_store.dw_store_id      AS dw_store_id      --数据中台shop_id
    ,to_char(getdate(),'yyyy-mm-dd hh:mi:ss')        AS etl_date            --清洗日期
    ,t_tydc.latitude            AS latitude         --纬度
    ,t_tydc.longitude           AS longitude        --经度
    ,t_pos.time_zone            AS time_zone        --时区
    ,case when t_pos.time_zone = 'GMT+8:00' then 0 else 1 end AS is_time_diff   --是否有时差：0-没有，1-有时差  
    ,t_gp.gp_paygroup           AS paygroup_code    --薪资组编码
    ,t_tydc.store_telephone     AS store_telephone  --订餐电话
    ,t_mail.store_email         AS store_email      --门店邮箱
    ,t_coach.manager_id         AS coach_id         --统筹教练id
    ,t_coach_name.name          AS coach_name       --统筹教练姓名
    ,t_area.manager_id          AS manager_id       --门店经理id  
    ,t_area.manager_name        AS manager_name     --门店经理名称
    ,t_area.manager_phone       AS manager_phone    --店经理电话
    ,NULL                       AS seat_num         --昨日座位数 
    ,NULL                       AS tabs_num         --昨日店桌子数                                                                 
    ,trim(replace(t_old_name.descr,t_org.org_name,''))          AS store_old_name       --曾用名
    ,trim(replace(trim(t_old_name.descr),' ',','))              AS store_all_name       --历史所有名称
    ,t_date.oa_trial_date                                       AS oa_trial_date        --OA试营业日期
    ,t_date.oa_formal_date                                      AS oa_formal_date       --OA正式营业日期
    ,t_bustime.bus_open_date                                    AS bus_open_date        --营业时间(hh:mi-hh:mi)
    ,NULL                                                       AS formal_open_date     --门店开业时间
    ,NULL                                                       AS bak_1   --备用字段1
    ,NULL                                                       AS bak_2   --备用字段2
    ,NULL                                                       AS bak_3   --备用字段3
    ,NULL                                                       AS bak_4   --备用字段4
    ,NULL                                                       AS bak_5   --备用字段5
    ,NULL                                                       AS bak_6   --备用字段6
    ,NULL                                                       AS bak_7   --备用字段7
    ,NULL                                                       AS bak_8   --备用字段8
    ,NULL                                                       AS bak_9   --备用字段9
    ,t_tydc.store_address                                        AS store_address        --详细地址
    ,NULL                                                       AS store_area_size      --合同面积
    ,t_bjx.area_level                                           AS area_level           --城市级别
    ,NVL(t_bjx.store_city_name,t_org.store_city_name)           AS store_city_name      --门店名称中城市
    ,t_pos.ip                                                   AS store_ip             --门店IP
    ,t_bjx.sap_store_id                                         AS sap_store_id         --SAP门店主键ID
    ,t_org.org_name                                             AS sap_store_name       --SAP门店主键名称
    ,concat(substr(t_org.org_name,1,2)     --替换店名中数字“三亚三店”特殊处理
            ,REPLACE(substr(t_org.org_name,3,length(t_org.org_name))
                            ,t_enum.enum_name    --数字文字
                            ,t_enum.enum_code    --替换为阿拉伯数字
                    )
            )                        AS store_number         --营业名称（数字）
    ,NULL                            AS store_status_code    --营业状态编码
    ,NULL                            AS store_status_name    --营业状态名称
    ,NULL                            AS pos_first_date       --首次有营业桌数日期
    ,NULL                            AS store_close_date        --闭店日期
    ,NVL(t_area.manager_region_id,t_yes_store.manager_region_id)     AS manager_region_id       --管理大区经理ID
    ,NVL(t_area.manager_region_name,t_yes_store.manager_region_name) AS manager_region_name     --管理大区经理姓名
    ,NVL(t_area.manager_fmy_id,t_yes_store.manager_fmy_id)           AS manager_fmy_id          --管理家族长ID
    ,NVL(t_area.manager_fmy_name,t_yes_store.manager_fmy_name)       AS manager_fmy_name        --管理家族长姓名
    ,t_curr.enum_name                AS curr_code               --币种编码
    ,NVL(t_sjbm.zsjbm,t_yes_store.sap_store_code)                    AS sap_store_code          --SAP门店编码
    ,NULL                            AS bak2                    --备用字段2
    ,NULL                            AS real_seat_num           --实际座位数
    ,NULL                            AS real_tabs_num           --实际桌子数
    ,t_bednum.bed_num                AS bed_num                 --门店床位数
    ,t_bednum.znrs_store_id          AS znrs_store_id           --智能人事门店ID
    ,t_bjx.pro_id                    AS pro_id                  --省份ID
    ,t_bjx.pro_name                  AS pro_name                --省份
    ,t_bjx.area_city_id              AS area_city_id            --地级市ID
    ,t_bjx.area_city_name            AS area_city_name          --地级市
    ,t_coucode.enum_name             AS country_code            --国家编码
FROM 
( SELECT org_id,org_name,store_type ,zone_id ,zone_name             
        ,org_country_name,org_province_name,org_city_name,store_city_name
   FROM cmdm.dim_pub_org_level
   WHERE ds='${bizdate}' 
        --AND store_type in ('大陆火锅店','非大陆火锅店') 
        AND is_used=1
        AND org_name IN ('嗨捞火锅北京一店','嗨捞火锅北京二店')
    --  AND org_name not like '%测试%'
) t_org
LEFT JOIN 
(   --POS门店
    SELECT shop_no,id,time_zone,shop_address,ip,out_code,row_number() OVER (PARTITION BY out_code ORDER BY ts DESC) AS rn
    FROM udi.ods_pos_pro_shop_df t 
    WHERE ds='${bizdate}'  AND  remark = '门店' AND dr = 'N'
) t_pos
ON t_org.org_id = t_pos.out_code and rn=1
LEFT JOIN 
(   --智慧运营
        SELECT t.out_code,t.id,row_number() OVER (PARTITION BY out_code ORDER BY ts DESC) AS rn
        FROM udi.ods_zhyy_pro_shop_df  t 
        WHERE ds='${bizdate}'  AND  remark = '门店' AND dr = 'N'
) t_zh
ON t_org.org_id =t_zh.out_code AND t_zh.rn=1
LEFT JOIN 
(   --美甲门店
    SELECT t.out_code,t.id,row_number() OVER (PARTITION BY out_code ORDER BY ts DESC) AS rn
    FROM udi.ods_meijia_pro_shop_df t 
    WHERE ds='${bizdate}'  AND  remark = '门店' AND dr = 'N'
) t_mj
ON t_org.org_id =t_mj.out_code AND t_mj.rn=1
--统一订餐
LEFT JOIN edw_prd.dwd_pub_change_tydc_df  t_tydc
ON t_org.org_id = t_tydc.store_code
  AND t_tydc.ds ='${bizdate}'  
-- LEFT JOIN  udi.ods_tydc_store_basic_df t_tydc
-- ON t_pos.shop_no = t_tydc.store_id
--      AND LENGTH(t_tydc.store_id) in (6,7)
--      AND t_tydc.status = '1'
--      AND t_tydc.ds ='${bizdate}'  
-- --数据中台   
-- LEFT JOIN  prd_dataphin_ods.dwd_organization_df_pre t_dw
-- ON t_org.org_id  =t_dw.ps_store_id AND t_dw.ds='${yesterday}'  
-- --SAP门店编码    
-- LEFT JOIN  udi.manual_caiwu_sapid t_sap
-- ON t_org.org_id  =t_sap.store_id AND t_sap.ds='19700101' 
LEFT JOIN 
( --财务三级部门编码
    SELECT DISTINCT
         zsjbm --三级部门编码
        ,zshopid --POS编码
        ,zbmms
    FROM udi.ods_caiwu_view_ztbpc_041_mi
    WHERE ms=MAX_PT("udi.ods_caiwu_view_ztbpc_041_mi")  AND LENGTH(zshopid)>1
)t_sjbm
ON  t_pos.id=t_sjbm.zshopid
-- --城市编码 
-- LEFT JOIN  cmdm.dim_pub_area_code t_city
-- ON t_org.store_city_name =t_city.area_name AND t_city.ds='19700101' 
--门店中的数字转换枚举值
LEFT JOIN  cmdm.dim_enum_code t_enum
ON t1.regexp_replace(t_org.org_name,concat(t_org.store_city_name,'|新|店'),'') =t_enum.enum_name
  AND t_enum.ds='19700101' AND t_enum.enum_class='number'
--门店营业日期
LEFT JOIN   cmdm.dim_pub_store_date t_date
ON t_org.org_id =t_date.store_id AND t_date.ds='${bizdate}'
--门店邮箱
LEFT OUTER JOIN (
    SELECT 
         deptid 
        ,c_email_descr1
        ,CONCAT(REPLACE(LOWER(c_email_descr1),'@haidilao.com',''),'@haidilao.com') as store_email
  FROM udi.ods_ps_ps_c_dept_tbl_df --PS门店信息
 WHERE ds = '${bizdate}'      
) t_mail
ON t_org.org_id  = t_mail.deptid
--统筹教练信息
LEFT JOIN  udi.ods_ps_ps_c_dept_train_vw_df  t_coach--门店分公司划分及负责人
ON t_org.org_id=t_coach.deptid
    AND t_coach.ds='${bizdate}'  
    AND substr(t_org.org_name,1,2)=substr(t_coach.city,1,2)  
--教练姓名
LEFT JOIN  udi.ods_ps_ps_c_name_vw_df t_coach_name--员工姓名表
ON t_coach.manager_id=t_coach_name.emplid
    AND t_coach_name.ds='${bizdate}'    

LEFT JOIN 
--曾用名
(
    SELECT
        deptid_cf 
        ,wm_concat(distinct ' ',replace(trim(descr),'​',''))  as descr 
     FROM udi.ods_ps_ps_dept_all_vw_df
     WHERE ds >= 0  AND ds <='${bizdate}'
     and (descr<>'庐江一店' and etl_date<>'20210422') --操作员误操作  
     and (descr<>'长春四店（架构停用）' and etl_date<>'20211231') --操作员误操作  
     group by deptid_cf
 
) t_old_name
ON t_old_name.deptid_cf=t_org.org_id

--大小区信息
LEFT JOIN   
 (
    SELECT
         manager_region_id    --管理大区经理ID
        ,manager_region_name --管理大区经理姓名
        ,manager_fmy_id      --管理家族长ID
        ,manager_fmy_name    --管理家族长姓名
        ,manager_id          --店经理ID
        ,manager_name        --店经理姓名
        ,store_code          --门店ID
        ,manager_phone       --店经理手机号码
        ,ROW_NUMBER() OVER(PARTITION BY store_code ) AS rk 
    FROM cmdm.dim_pub_store_family
    WHERE ds ='${bizdate}'
)t_area
ON t_org.org_id=t_area.store_code AND t_area.rk=1


LEFT JOIN 
(
-- 门店营业时间规则（取自统一订餐）：
-- 1、取字段time_morning~time_night_end
-- 2、截取hh:mm，当mm＜10时，令mm=00且hh不变；当mm>50时，令mm=00且hh+1
select distinct
    store_id  --门店ID
    ,concat(
        case when cast(substr(time_morning,4,2) as bigint)<10
                    then concat(substr(time_morning,1,2) ,':00')
            when cast(substr(time_morning,4,2) as bigint)>50
                    then concat(lpad(cast(substr(time_morning,1,2) as bigint)+1,2,'0'),':00')
            else 
                    substr(time_morning,1,5)    
        end   --开始时间
        ,'~'
        ,case when substr(time_night_end,1,2)='00'
                    then '24:00'
            when cast(substr(time_night_end,4,2) as bigint)<10
                    then concat(substr(time_night_end,1,2) ,':00')
            when cast(substr(time_night_end,4,2) as bigint)>50
                    then concat(lpad(cast(substr(time_night_end,1,2) as bigint)+1,2,'0'),':00') 
            else 
                    substr(time_night_end,1,5) 
        end  --结束时间
    ) as bus_open_date --营业时间
from udi.ods_tydc_store_table_market_cfg_df  
where ds='${bizdate}'
) t_bustime
ON t_pos.shop_no = t_bustime.store_id
LEFT JOIN 
( --昨日门店信息
    SELECT  
         store_code
        ,manager_region_id              --管理大区经理ID
        ,manager_region_name                --管理大区经理姓名
        ,manager_fmy_id                 --管理家族长ID
        ,manager_fmy_name               --管理家族长姓名
        ,sap_store_code
        ,pos_store_id
        ,store_no
        ,dw_store_id
    FROM alg_prd.dim_pub_store_basic_simple_0920
    WHERE ds='${yesterday}'  --取出昨日的餐位数信息做更新补充
) t_yes_store
ON t_org.org_id=t_yes_store.store_code
LEFT JOIN
(  --薪资组编码
    SELECT gp_paygroup,descr as store_name
        ,ROW_NUMBER() OVER(PARTITION BY descr ORDER BY gp_paygroup) AS rk 
    FROM udi.ods_ps_ps_gp_pygrp_df
    WHERE ds='${bizdate}'
)t_gp --薪资组
ON t_org.org_name=t_gp.store_name AND t_gp.rk=1
LEFT JOIN
(   --币种信息  
    SELECT enum_code,enum_name 
    FROM cmdm.dim_pub_enum_code
    WHERE enum_class='curr_country'
) t_curr
on t_org.org_country_name=t_curr.enum_code
LEFT JOIN
(   --国家编码 
    SELECT enum_code,enum_name 
    FROM cmdm.dim_pub_enum_code
    WHERE enum_class='country_code'
) t_coucode
on t_org.org_country_name=t_coucode.enum_code
--门店床位数
LEFT JOIN
(
     --预防数据重复，一个门店只能有一条记录
    SELECT t_zn.out_code,MAX(CAST(t_bed.bed_num AS BIGINT)) AS bed_num,MAX(t_zn.id) AS znrs_store_id
    FROM udi.ods_znrs_pro_shop_df t_zn 
    LEFT JOIN udi.ods_zhyy_pro_shop_bed_df t_bed 
    ON t_bed.ds=t_zn.ds AND t_zn.id=t_bed.shop_id
    WHERE t_zn.ds='${bizdate}'
    GROUP BY t_zn.out_code
)t_bednum
ON t_org.org_id=t_bednum.out_code 
--北极星SAP编码和城市等级
LEFT JOIN 
(
    SELECT 
        '126970' AS store_code 
        ,'一线城市' AS area_level
        ,'6801' AS sap_store_id 
        ,'110000' AS pro_id          --省份ID
        ,'北京市' AS pro_name        --省份
        ,'110000' AS area_city_id    --地级市ID
        ,'北京市' AS area_city_name  --地级市
        ,'北京' AS store_city_name --城市
UNION 
SELECT 
        '127000' AS store_code  
        ,'一线城市' AS area_level
        ,'6802' AS sap_store_id 
        ,'110000' AS pro_id          --省份ID
        ,'北京市' AS pro_name        --省份
        ,'110000' AS area_city_id    --地级市ID
        ,'北京市' AS area_city_name  --地级市
        ,'北京' AS store_city_name --城市
)t_bjx
ON t_org.org_id=t_bjx.store_code 


;
 
--补录前一天有门店
INSERT INTO TABLE alg_prd.dim_pub_store_basic_simple_0920 PARTITION (ds='${bizdate}' )
SELECT  
     t_yes.store_code
    ,t_yes.store_name
    ,t_yes.store_type
    ,t_yes.zone_id
    ,t_yes.zone_name
    ,t_yes.country_name
    ,t_yes.province_name
    ,t_yes.city_name
    ,t_tydc.store_nickname
    ,t_yes.store_no
    ,t_yes.pos_store_id
    ,t_yes.wis_store_id
    ,t_yes.mj_store_id
    ,t_yes.dw_store_id
    ,t_yes.etl_date      
    ,t_tydc.latitude
    ,t_tydc.longitude
    ,t_yes.time_zone
    ,t_yes.is_time_diff
    ,t_yes.paygroup_code   
    ,t_tydc.store_telephone
    ,t_yes.store_email
    ,t_yes.coach_id
    ,t_yes.coach_name
    ,t_yes.manager_id
    ,t_yes.manager_name
    ,t_yes.manager_phone
    ,t_yes.seat_num   
    ,t_yes.tabs_num
    ,t_yes.store_old_name
    ,t_yes.store_all_name
    ,t_yes.oa_trial_date
    ,t_yes.oa_formal_date
    ,t_yes.bus_open_date
    ,t_yes.formal_open_date
    ,t_yes.bak_1
    ,t_yes.bak_2
    ,t_yes.bak_3
    ,t_yes.bak_4
    ,t_yes.bak_5
    ,t_yes.bak_6
    ,t_yes.bak_7
    ,t_yes.bak_8
    ,t_yes.bak_9
    ,t_tydc.store_address
    ,t_yes.store_area_size
    ,t_bjx.area_level
    ,t_bjx.store_city_name
    ,t_yes.store_ip
    ,t_bjx.sap_store_id
    ,t_yes.sap_store_name
    ,t_yes.store_number
    ,t_yes.store_status_code
    ,t_yes.store_status_name
    ,t_yes.pos_first_date 
    ,t_yes.store_close_date 
    ,t_area.manager_region_id        AS manager_region_id       --管理大区经理ID
    ,t_area.manager_region_name      AS manager_region_name     --管理大区经理姓名
    ,t_area.manager_fmy_id           AS manager_fmy_id          --管理家族长ID
    ,t_area.manager_fmy_name         AS manager_fmy_name        --管理家族长姓名
    ,t_yes.curr_code                --币种编码
    ,NVL(t_sjbm.zsjbm,t_yes.sap_store_code)   AS sap_store_code           --SAP门店编码
    ,t_yes.bak2                     --备用字段2
    ,t_yes.real_seat_num            --实际座位数
    ,t_yes.real_tabs_num            --实际桌子数
    ,t_yes.bed_num                  --门店床位数
    ,t_yes.znrs_store_id            --智能人事门店ID
    ,t_bjx.pro_id                   --省份ID
    ,t_bjx.pro_name                 --省份
    ,t_bjx.area_city_id             --地级市ID
    ,t_bjx.area_city_name           --地级市
    ,t_yes.country_code             --国家编码
FROM alg_prd.dim_pub_store_basic_simple_0920 t_yes 
LEFT JOIN alg_prd.dim_pub_store_basic_simple_0920 t_cur
ON t_yes.store_code=t_cur.store_code AND t_cur.ds='${bizdate}'
--大小区信息
LEFT JOIN   
 (
    SELECT
         manager_region_id    --管理大区经理ID
        ,manager_region_name --管理大区经理姓名
        ,manager_fmy_id      --管理家族长ID
        ,manager_fmy_name    --管理家族长姓名
        ,manager_id          --店经理ID
        ,manager_name        --店经理姓名
        ,store_code          --门店ID
        ,manager_phone       --店经理手机号码
        ,ROW_NUMBER() OVER(PARTITION BY store_code ) AS rk 
    FROM cmdm.dim_pub_store_family
    WHERE ds ='${bizdate}'
)t_area
ON t_yes.store_code=t_area.store_code AND t_area.rk=1
--统一订餐
LEFT JOIN edw_prd.dwd_pub_change_tydc_df  t_tydc
ON t_yes.store_code = t_tydc.store_code
  AND t_tydc.ds ='${bizdate}' 
LEFT JOIN 
( --财务三级部门编码
    SELECT DISTINCT
         zsjbm --三级部门编码
        ,zshopid --POS编码
        ,zbmms
    FROM udi.ods_caiwu_view_ztbpc_041_mi
    WHERE ms=MAX_PT("udi.ods_caiwu_view_ztbpc_041_mi")  AND LENGTH(zshopid)>1
)t_sjbm
ON  t_yes.pos_store_id=t_sjbm.zshopid  
--北极星SAP编码和城市等级
LEFT JOIN 
(
    SELECT 
        '126970' AS store_code 
        ,'一线城市' AS area_level
        ,'6801' AS sap_store_id 
        ,'110000' AS pro_id          --省份ID
        ,'北京市' AS pro_name        --省份
        ,'110000' AS area_city_id    --地级市ID
        ,'北京市' AS area_city_name  --地级市
        ,'北京' AS store_city_name --城市
UNION 
SELECT 
        '127000' AS store_code  
        ,'一线城市' AS area_level
        ,'6802' AS sap_store_id 
        ,'110000' AS pro_id          --省份ID
        ,'北京市' AS pro_name        --省份
        ,'110000' AS area_city_id    --地级市ID
        ,'北京市' AS area_city_name  --地级市
        ,'北京' AS store_city_name --城市
)t_bjx
ON t_yes.store_code=t_bjx.store_code 
WHERE t_yes.ds='${yesterday}' 
    AND t_cur.store_code is null
    ;



INSERT INTO TABLE alg_prd.ads_jxc_td_shop_df PARTITION (ds='${bizdate}' )
SELECT 
  '' AS id --'主键',
  ,nvl(dw_store_id,store_code) AS stand_store_id  --'标准门店ID',
  ,store_name  --'门店名称',
  ,pro_id AS prov_id  --'省份ID',
  ,pro_name AS prov_name  --'省份名称',
  ,area_city_id AS city_id  --'城市ID',
  ,area_city_name AS city_name  --'城市名称',
  ,'' AS logistic_code  --'门店对应的物流中心id',
  ,'' AS store_owner  --'店经理',
  ,'' AS manager_id  --'店经理职员编码',
  ,'' AS manager_phone  --'店经理联系电话',
  ,'大陆' AS store_type  --'门店类型',
  ,'0' AS del_flag  --'删除标识 1删除，0未删除',
  ,'' AS version --'版本',
  ,'' AS created_by --'创建人',
  ,'' AS created_time --'创建时间',
  ,'' AS updated_by --'更新人',
  ,'' AS updated_time --'更新时间',
  ,'' AS logistic_name  --'物流区域名称',
  ,sap_store_id AS sap_shop_code  --'sap门店编码',
  ,store_code AS ps_code  --'ps编码',
  ,'0' AS sale_status --'营业状态：0营业，1暂停营业（含翻新及其他原因），2永久停业（搬迁），3未开业',
  ,'营业' AS sale_status_name  --'营业状态名称',
  ,country_name AS nation_name  --'国家',
  ,'' AS nation_code  --'国家编码',
  ,'' AS overall_dept  --'教练大区',
  ,'' AS coach_id  --'教练id',
  ,'' AS coach_name  --'教练名',
  ,pos_store_id AS shop_id  --'pos门店ID',
  ,'' AS store_email  --'邮箱',
  ,'' AS store_ip  --'门店IP'
FROM alg_prd.dim_pub_store_basic_simple_0920
WHERE ds = '${bizdate}'
;

SELECT *
FROM cmdm.dim_pub_store_basic_simple 
WHERE ds = 20230919
;