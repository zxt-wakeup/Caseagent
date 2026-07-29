#!/usr/bin/env python3
"""Select the smallest HDL attribution route from the local route registry."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any


REGISTRY_PATH = Path(__file__).with_name("resources") / "specialized_route_registry.json"


def _normalize(value: str) -> str:
    return " ".join(value.lower().split())


def _matched_terms(prompt: str, terms: list[str]) -> list[str]:
    normalized = _normalize(prompt)
    return [term for term in terms if _normalize(term) in normalized]


ACTUAL_SHORTAGE_TERMS = (
    "实际缺货",
    "真实缺货",
    "现场缺货",
    "门店缺货",
    "发生缺货",
    "销售缺货",
    "库存耗尽",
    "库存不足",
    "无货可售",
    "现场无货",
    "断货",
)


def has_actual_shortage_fact(prompt: str) -> bool:
    """Return whether the prompt asserts a physical/operational shortage fact."""

    normalized = _normalize(prompt)
    return any(_normalize(term) in normalized for term in ACTUAL_SHORTAGE_TERMS)


def map_to_initial_route(prompt: str, followup_route_id: str) -> dict[str, str]:
    """Map the follow-up registry vocabulary to the fixed initial executor."""

    normalized = _normalize(prompt)
    if any(term in normalized for term in ("过期", "临期", "效期")):
        return {
            "followup_route_id": followup_route_id,
            "initial_route_id": "ops_expiry",
            "case_type": "expiry",
            "case_family": "expiry",
            "mapping_reason": "用户陈述物料过期/效期事实，首轮使用过期路由。",
        }
    if any(term in normalized for term in ("积压", "库存过高", "订多了")):
        return {
            "followup_route_id": followup_route_id,
            "initial_route_id": "ops_backlog",
            "case_type": "backlog",
            "case_family": "backlog",
            "mapping_reason": "用户陈述库存积压事实，首轮使用积压路由。",
        }
    if followup_route_id == "ordinary_replenishment":
        return {
            "followup_route_id": followup_route_id,
            "initial_route_id": "unsupported",
            "case_type": "unsupported",
            "case_family": "recommendation_anomaly",
            "mapping_reason": (
                "普通推荐/状态变化属于推荐异常；没有实际缺货事实，"
                "首轮使用 unsupported 四查，不能使用 ops_shortage。"
            ),
        }
    if followup_route_id == "ops_open_goods" and has_actual_shortage_fact(prompt):
        return {
            "followup_route_id": followup_route_id,
            "initial_route_id": "ops_shortage",
            "case_type": "shortage",
            "case_family": "actual_shortage",
            "mapping_reason": "用户明确陈述实际缺货事实，首轮增加缺货归因主表。",
        }
    return {
        "followup_route_id": followup_route_id,
        "initial_route_id": "unsupported",
        "case_type": "unsupported",
        "case_family": "recommendation_anomaly",
        "mapping_reason": (
            "当前路由没有可确认的实际缺货事实；首轮保守映射到 unsupported。"
        ),
    }


def select_routes(prompt: str, registry: dict[str, Any]) -> dict[str, Any]:
    """Return one main route and at most one auxiliary route."""

    ordinary = registry["ordinary_route"]
    ordinary_matches = _matched_terms(prompt, registry["ordinary_signals"])
    candidates: list[tuple[int, int, dict[str, Any], list[str], list[str]]] = []

    for route in registry["routes"]:
        exact = _matched_terms(prompt, route.get("exact_terms", []))
        keywords = _matched_terms(prompt, route.get("keywords", []))
        if not exact and not keywords:
            continue
        score = (1000 if exact else 0) + len(exact) * 20 + len(keywords) * 5
        candidates.append((score, route["priority"], route, exact, keywords))

    candidates.sort(key=lambda item: (item[0], item[1]), reverse=True)
    exact_candidates = [item for item in candidates if item[3]]
    decisive = [item for item in candidates if item[2]["kind"] != "sub_chain"]

    if exact_candidates or decisive:
        # An explicit task/result object proves chain identity more strongly than
        # a generic consumer- or side-chain keyword, even for a narrow sub-chain.
        selected = (exact_candidates or decisive)[0]
        auxiliary = next(
            (item for item in candidates if item[2]["id"] != selected[2]["id"]),
            None,
        )
        main_route = selected[2]
        main_matches = selected[3] + selected[4]
    elif ordinary_matches:
        main_route = ordinary
        main_matches = ordinary_matches
        auxiliary = candidates[0] if candidates else None
    elif candidates:
        selected = candidates[0]
        main_route = selected[2]
        main_matches = selected[3] + selected[4]
        auxiliary = candidates[1] if len(candidates) > 1 else None
    else:
        main_route = ordinary
        main_matches = []
        auxiliary = None

    result: dict[str, Any] = {
        "registry_version": registry["version"],
        "main_route": {**main_route, "matched_terms": main_matches},
        "auxiliary_route": None,
        "routing_note": (
            "显式任务/结果对象优先；明确侧链路/消费链触发时优先专项结果表；"
            "否则普通推荐默认走普通智能开货，"
            "BOM、盘点、预测、单位等只保留一个最相关辅助分支。"
            "route_hint 只决定首查入口；对象值、状态文案或代码证据可以且必须"
            "修订路由与对象粒度。"
        ),
    }
    result["initial_route_mapping"] = map_to_initial_route(
        prompt, str(main_route["id"])
    )
    if auxiliary:
        result["auxiliary_route"] = {
            **auxiliary[2],
            "matched_terms": auxiliary[3] + auxiliary[4],
        }
    return result


def _format_markdown(result: dict[str, Any]) -> str:
    lines = ["route_hint:"]
    for title, route in (
        ("main_route", result["main_route"]),
        ("auxiliary_route", result["auxiliary_route"]),
    ):
        if route is None:
            continue
        lines.extend(
            [
                f"- role: {title}",
                f"  route_id: {route['id']}",
                f"  label: {route['label']}",
                f"  route_kind: {route['kind']}",
                f"  matched_terms: {', '.join(route['matched_terms']) or 'default'}",
                f"  first_check_layer: {route['first_check_layer']}",
                f"  first_tasks: {', '.join(route['first_tasks'])}",
                f"  local_docs: {', '.join(route['local_docs'])}",
                f"  object_grain: {route['object_grain']}",
                f"  date_semantics: {route['date_semantics']}",
                f"  first_question: {route['first_question']}",
                f"  next_hop: {route['next_hop']}",
                f"  stop_boundary: {route['stop_boundary']}",
            ]
        )
    lines.append(f"routing_note: {result['routing_note']}")
    return "\n".join(lines)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Return a bounded local route hint for one HDL attribution case."
    )
    parser.add_argument("--prompt", required=True, help="Original user case text")
    parser.add_argument(
        "--format", choices=("json", "markdown"), default="markdown"
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    registry = json.loads(REGISTRY_PATH.read_text(encoding="utf-8"))
    result = select_routes(args.prompt, registry)
    if args.format == "json":
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        print(_format_markdown(result))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
