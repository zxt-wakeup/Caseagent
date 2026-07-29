import os
import time

BASE_URL = "https://ark.cn-beijing.volces.com/api/v3"
MODEL = os.environ.get("ARK_MODEL", "ep-20260724103451-qcdr8")
QUESTION = (
    "看一下北京七十五店的4732552 娃娃菜（小），这个物料20260628号还正常在推荐，"
    "20260629号就不给推荐了，状态变成了异常"
)
MESSAGES = [
    {"role": "system", "content": "你是人工智能助手"},
    {"role": "user", "content": QUESTION},
]


def print_metrics(elapsed: float, content: str, output_tokens: int | None = None) -> None:
    print(f"总耗时: {elapsed:.3f} 秒")
    print(f"响应字符数: {len(content)}")
    print(f"字符吞吐: {len(content) / elapsed:.2f} 字符/秒")
    if output_tokens is not None:
        print(f"输出 Token: {output_tokens}")
        print(f"Token 吞吐: {output_tokens / elapsed:.2f} Token/秒")


def main() -> None:
    try:
        from openai import OpenAI
    except ImportError:
        raise SystemExit("缺少 openai SDK，请先执行: uv pip install openai") from None

    api_key = os.environ.get("ARK_API_KEY")
    if not api_key:
        raise SystemExit("请先设置环境变量 ARK_API_KEY")

    client = OpenAI(base_url=BASE_URL, api_key=api_key, timeout=300.0)

    print("----- standard request -----")
    started_at = time.perf_counter()
    completion = client.chat.completions.create(model=MODEL, messages=MESSAGES)
    elapsed = time.perf_counter() - started_at
    content = completion.choices[0].message.content or ""
    print(content)
    output_tokens = completion.usage.completion_tokens if completion.usage else None
    print_metrics(elapsed, content, output_tokens)

    print("\n----- streaming request -----")
    started_at = time.perf_counter()
    first_content_at = None
    parts = []
    stream = client.chat.completions.create(
        model=MODEL,
        messages=MESSAGES,
        stream=True,
        stream_options={"include_usage": True},
    )
    stream_output_tokens = None
    for chunk in stream:
        if chunk.usage:
            stream_output_tokens = chunk.usage.completion_tokens
        if not chunk.choices:
            continue
        text = chunk.choices[0].delta.content or ""
        if not text:
            continue
        if first_content_at is None:
            first_content_at = time.perf_counter()
        parts.append(text)
        print(text, end="", flush=True)

    finished_at = time.perf_counter()
    print()
    if first_content_at is None:
        print("首字延迟: 未收到文本内容")
    else:
        print(f"首字延迟 (TTFT): {first_content_at - started_at:.3f} 秒")
    print_metrics(
        finished_at - started_at,
        "".join(parts),
        stream_output_tokens,
    )


if __name__ == "__main__":
    main()
