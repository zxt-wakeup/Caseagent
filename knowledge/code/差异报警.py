import json
import time
import requests
import pandas as pd

from datetime import datetime, timedelta
from odps import ODPS, options


API_URL = "https://ipms-uat.hdltest.com/hdl/app/seal/stock/ieos/order/recommend/check/api/insert"
API_TOKEN = "00000da07d3c430e83ad98d8b799000f"

FEISHU_WEBHOOK_URL = "https://open.feishu.cn/open-apis/bot/v2/hook/c2403d9e-fe89-412a-8c59-63fc00ef1e40"


def get_odps_client():
    options.tunnel.use_instance_tunnel = True
    options.tunnel.limit_instance_tunnel = False

    return ODPS(
        access_id="LTAI5tHR2kA15sReE43dyBzd",
        secret_access_key="ivet83K57dGWyulGw2bbmtXb7HdGFB",
        project="uat",
        endpoint="http://service.cn-beijing.maxcompute.aliyun.com/api"
    )


def process_time_for(ds, s1, is_early=False):
    year, month, day = int(ds[:4]), int(ds[4:6]), int(ds[6:8])
    hour, minute = map(int, s1.split(":"))

    dt = datetime(year, month, day, hour, minute)

    if is_early:
        dt += timedelta(days=1)

    return dt.strftime("%Y-%m-%d %H:%M:%S")


def build_check_group_id(start_time):
    return (
        start_time
        .replace("-", "")
        .replace(":", "")
        .replace(" ", "")
    )


def fetch(ds):
    o = get_odps_client()

    sql = f"""
        select version, ds
        from argo_2.ads_algo_material_recommend_check_df
        where ds = {ds}
        group by version, ds
    """

    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()

    return pd.DataFrame(data)


def check_num(ds):
    o = get_odps_client()

    sql = f"""
        select count(1) as cnt
        from argo_2.ads_algo_material_recommend_check_df
        where ds = {ds}
    """

    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()

    return int(data.loc[0, "cnt"])


def call_api(check_group_id, version, check_type):
    headers = {
        "token": API_TOKEN,
        "Content-Type": "application/json"
    }

    payload = {
        "checkGroupId": check_group_id,
        "version": version,
        "checkType": check_type,
        "replace": True
    }

    response = requests.post(
        API_URL,
        headers=headers,
        json=payload,
        timeout=30
    )

    try:
        return response.json()
    except Exception:
        return {
            "code": response.status_code,
            "msg": response.text,
            "data": 0
        }


class sendMsg:
    def __init__(self):
        pass

    def send_feishu_group(self, data, url):
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self, title, row):
        current_time_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

        list_data = [
            [
                {
                    "tag": "text",
                    "text": row
                },
                {
                    "tag": "text",
                    "text": f"\n推送完成时间：{current_time_str}"
                }
            ]
        ]

        data = {
            "msg_type": "post",
            "content": {
                "post": {
                    "zh_cn": {
                        "title": title,
                        "content": list_data
                    }
                }
            }
        }

        return json.dumps(data, ensure_ascii=False).encode("utf-8")

    def send_feishu_msg(self, title, row):
        json_data = self.gen_feishu_msg(title, row)
        self.send_feishu_group(json_data, FEISHU_WEBHOOK_URL)


def main():
    str_calc_date = args["today"]
    hh = args["hh"]

    ds = str(str_calc_date) + str(hh)

    cnt = check_num(ds)
    print(f"当前 ds={ds} 的数据条目数为：{cnt}")

    t1 = time.time()
    b = fetch(ds)
    t2 = time.time()

    print(f"get data cost {t2 - t1}")

    if b.shape[0] != 1:
        raise Exception("版本号不唯一或不存在，请检查，不向后端传数据")

    version = b.loc[0, "version"]
    ds = str(b.loc[0, "ds"])
    hh = int(ds[8:10])

    if hh == 11:
        start_time = process_time_for(ds, "16:30")
        check_type = "NORMAL_ORDER"
    else:
        raise Exception(f"当前小时为{hh}")

    check_group_id = build_check_group_id(start_time)

    result = call_api(
        check_group_id=check_group_id,
        version=version,
        check_type=check_type
    )

    print(json.dumps(result, ensure_ascii=False))

    msg_sender = sendMsg()

    if result.get("code") != 200:
        msg_sender.send_feishu_msg(
            "核查表接后端口调用失败"
        )
        raise Exception("核查表后端接口调用失败")

    data = int(result.get("data", 0))
    fail_cnt = cnt - data

    success_msg = (
        f"接口调用成功\n"
        f"算法推送数量：{cnt}\n"
        f"后端接口调用获取接受数量：{data}\n"
        f"推送失败数量：{fail_cnt}"
    )

    print(success_msg)

    msg_sender.send_feishu_msg(
        "核查数据推送算法--后端数据量diff",
        success_msg
    )


if __name__ == "__main__":
    main()
