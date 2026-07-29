#!/usr/bin/env python3
"""Validate the Codex-authored case profile before a query executor can run."""

from __future__ import annotations

import argparse
import json
import re
import sys
from datetime import date, datetime, timedelta
from pathlib import Path
from typing import Any

from caseagent.attribution import route_hint


MODULE_ROOT = Path(__file__).resolve().parent
REPO_ROOT = MODULE_ROOT.parents[2]
RESOURCE_ROOT = MODULE_ROOT / "resources"
SCHEMA_PATH = RESOURCE_ROOT / "case_profile.schema.json"
ROUTE_CATALOG_PATH = RESOURCE_ROOT / "route_catalog.json"
CASE_ID_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_.-]{0,119}$")
MATERIAL_RE = re.compile(r"^\d{5,16}$")
COMPACT_DATE_RE = re.compile(r"(?<!\d)(20\d{6})(?!\d)")
ISO_DATE_RE = re.compile(r"(20\d{2})[-/.年](\d{1,2})[-/.月](\d{1,2})日?")
YEARLESS_CHINESE_DATE_RE = re.compile(
    r"(?<!\d)(\d{1,2})月(\d{1,2})日?(?!\d)"
)
YEARLESS_NUMERIC_DATE_RE = re.compile(
    r"(?<![\d.])(\d{1,2})([./-])(\d{1,2})(?:日|号)?(?![\d.])"
)
RECOMMENDATION_SEMANTIC_TERMS = ("推荐", "跑数", "核查", "策略", "状态")
DATE_CONTEXT_TERMS = (
    "日期",
    "时间",
    "问题日",
    "核查",
    "推荐",
    "订货",
    "收货",
    "库存",
    "盘点",
    "缺货",
    "过期",
    "积压",
    "状态",
    "发生",
    "当天",
)
QUANTITY_UNIT_RE = re.compile(
    r"^\s*(?:kg|KG|Kg|公斤|千克|斤|克|g|G|吨|件|箱|包|份|个|元|%)"
)


class ProfileError(ValueError):
    """The profile is structurally or semantically unsafe to dispatch."""


def read_json(path: Path) -> dict[str, Any]:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise ProfileError(f"无法读取 JSON：{path}") from exc
    if not isinstance(value, dict):
        raise ProfileError(f"{path} 必须是 JSON 对象。")
    return value


def _require(value: dict[str, Any], key: str, kind: type) -> Any:
    item = value.get(key)
    if not isinstance(item, kind):
        raise ProfileError(f"case_profile.{key} 类型错误。")
    return item


def _yearless_numeric_is_date(prompt: str, match: re.Match[str]) -> bool:
    suffix = prompt[match.end() :]
    if QUANTITY_UNIT_RE.match(suffix):
        return False
    context = prompt[max(0, match.start() - 8) : min(len(prompt), match.end() + 8)]
    token = match.group(0)
    return (
        token.endswith(("日", "号"))
        or any(term in context for term in DATE_CONTEXT_TERMS)
    )


def prompt_dates(
    prompt: str,
    *,
    reference_date: date | None = None,
) -> list[datetime]:
    """Extract case dates, using the request-time year when the year is omitted."""

    reference_date = reference_date or datetime.now().astimezone().date()
    matches: list[tuple[int, int | None, int, int]] = []
    for match in COMPACT_DATE_RE.finditer(prompt):
        try:
            value = datetime.strptime(match.group(1), "%Y%m%d")
        except ValueError:
            continue
        matches.append((match.start(), value.year, value.month, value.day))
    for match in ISO_DATE_RE.finditer(prompt):
        try:
            value = datetime(*(int(part) for part in match.groups()))
        except ValueError:
            continue
        matches.append((match.start(), value.year, value.month, value.day))
    for match in YEARLESS_CHINESE_DATE_RE.finditer(prompt):
        matches.append(
            (
                match.start(),
                None,
                int(match.group(1)),
                int(match.group(2)),
            )
        )
    for match in YEARLESS_NUMERIC_DATE_RE.finditer(prompt):
        if not _yearless_numeric_is_date(prompt, match):
            continue
        matches.append(
            (
                match.start(),
                None,
                int(match.group(1)),
                int(match.group(3)),
            )
        )

    unique: list[datetime] = []
    seen: set[str] = set()
    previous: datetime | None = None
    for _, explicit_year, month, day in sorted(matches, key=lambda item: item[0]):
        year = explicit_year if explicit_year is not None else reference_date.year
        if explicit_year is None and previous is not None:
            year = previous.year
        try:
            value = datetime(year, month, day)
        except ValueError:
            continue
        if (
            explicit_year is None
            and previous is not None
            and value < previous
            and (previous - value).days > 180
        ):
            try:
                value = datetime(year + 1, month, day)
            except ValueError:
                continue
        key = value.strftime("%Y%m%d")
        if key not in seen:
            seen.add(key)
            unique.append(value)
            previous = value
    return unique


def _extract_target(prompt: str) -> tuple[str, str, str]:
    material_candidates = [
        match.group(0)
        for match in re.finditer(r"(?<!\d)\d{5,16}(?!\d)", prompt)
        if not (
            len(match.group(0)) == 8
            and match.group(0).startswith("20")
            and COMPACT_DATE_RE.fullmatch(match.group(0))
        )
    ]
    material_code = material_candidates[0] if material_candidates else ""
    labeled_store = re.search(
        r"(?:门店|店名|门店名称)\s*(?:[：:]|为|是)\s*([^，,；;\n]+)",
        prompt,
    )
    store_name = labeled_store.group(1).strip() if labeled_store else ""
    if material_code:
        if not store_name:
            store_match = re.search(
                rf"([\u4e00-\u9fff]{{2,20}}店)(?:的)?\s*{re.escape(material_code)}",
                prompt,
            )
            if store_match:
                store_name = store_match.group(1)
                store_name = re.sub(
                    r"^(?:看一下|查一下|帮我看一下)", "", store_name
                )
    material_name = ""
    if material_code:
        tail = prompt.split(material_code, 1)[1]
        tail = re.split(r"20\d{6}|这个物料|[，,。；;\n]", tail, maxsplit=1)[0]
        material_name = tail.strip(" 的：:，,")
    return store_name, material_code, material_name


def infer_profile(
    prompt: str,
    *,
    reference_date: date | None = None,
) -> dict[str, Any]:
    """Build a deterministic profile draft from the original case wording."""

    prompt = prompt.strip()
    if not prompt:
        raise ProfileError("prompt 不可为空。")
    dates = prompt_dates(prompt, reference_date=reference_date)
    if not dates:
        raise ProfileError("无法从原始问题识别问题日期。")
    store_name, material_code, material_name = _extract_target(prompt)
    if not store_name or not material_code:
        raise ProfileError("无法从原始问题同时识别门店名称和物料编码。")

    registry = read_json(route_hint.REGISTRY_PATH)
    route_result = route_hint.select_routes(prompt, registry)
    mapping = route_result["initial_route_mapping"]
    recommendation_semantics = (
        any(term in prompt for term in RECOMMENDATION_SEMANTIC_TERMS)
        and mapping["case_family"] == "recommendation_anomaly"
    )
    primary = dates[-1]
    if recommendation_semantics:
        decision = primary
        comparison = dates[-2] if len(dates) >= 2 else decision - timedelta(days=1)
        result = decision + timedelta(days=2)
        primary_role = "decision_date"
        date_reason = (
            "用户描述的是推荐/状态异常日；该日属于决策日，前一明确日期作为正常对照日，"
            "经营结果日按 T+2 对齐。"
        )
        phenomenon = "推荐或推荐状态在异常日发生变化"
    else:
        result = primary
        decision = result - timedelta(days=2)
        comparison = decision - timedelta(days=1)
        primary_role = "result_date"
        date_reason = (
            "用户描述的是实际经营结果发生日；该日属于结果日，推荐决策日按 T-2 对齐。"
        )
        phenomenon = prompt

    case_type = str(mapping["case_type"])
    return {
        "version": 1,
        "raw_prompt": prompt,
        "domain": "ops_inventory",
        "case_type": case_type,
        "route_id": str(mapping["initial_route_id"]),
        "routing": {
            "followup_route_id": str(mapping["followup_route_id"]),
            "initial_route_id": str(mapping["initial_route_id"]),
            "case_family": str(mapping["case_family"]),
            "mapping_reason": str(mapping["mapping_reason"]),
        },
        "phenomenon": phenomenon,
        "issue_date": result.strftime("%Y%m%d"),
        "store": {"name": store_name, "shop_id": ""},
        "material": {"code": material_code, "name": material_name},
        "user_claims": [prompt],
        "date_alignment": {
            "result_date": result.strftime("%Y%m%d"),
            "decision_date": decision.strftime("%Y%m%d"),
            "comparison_decision_date": comparison.strftime("%Y%m%d"),
            "primary_date": primary.strftime("%Y%m%d"),
            "primary_date_role": primary_role,
            "reason": date_reason,
        },
        "required_evidence_groups": (
            ["shortage_attribution", "ops_common"]
            if case_type == "shortage"
            else ["ops_common"]
        ),
        "subject_refs": [],
        "routing_confidence": "high",
        "unresolved_fields": ["shop_id"],
    }


def validate_profile(
    profile: dict[str, Any],
    *,
    reference_date: date | None = None,
) -> dict[str, Any]:
    """Apply schema-shaped and business routing checks without model inference."""

    schema = read_json(SCHEMA_PATH)
    allowed = set(schema["properties"])
    missing = [key for key in schema["required"] if key not in profile]
    unknown = sorted(set(profile) - allowed)
    if missing or unknown:
        raise ProfileError(f"profile 字段不匹配：missing={missing}, unknown={unknown}")
    if profile.get("version") != 1 or profile.get("domain") != "ops_inventory":
        raise ProfileError("只支持 version=1、domain=ops_inventory 的 case profile。")

    case_id = profile.get("case_id")
    if case_id is not None and (
        not isinstance(case_id, str) or not CASE_ID_RE.fullmatch(case_id)
    ):
        raise ProfileError("case_id 只能使用字母、数字、点、下划线和连字符。")
    if not _require(profile, "raw_prompt", str).strip() or not _require(
        profile, "phenomenon", str
    ).strip():
        raise ProfileError("raw_prompt 和 phenomenon 不可为空。")

    case_type = profile.get("case_type")
    if case_type not in {"expiry", "shortage", "backlog", "unsupported"}:
        raise ProfileError("case_type 必须为 expiry/shortage/backlog/unsupported。")
    catalog = read_json(ROUTE_CATALOG_PATH).get("routes", {})
    route_id = _require(profile, "route_id", str)
    route = catalog.get(route_id)
    if not isinstance(route, dict) or route.get("case_type") != case_type:
        raise ProfileError("route_id 与 case_type 不匹配，或路由未激活。")
    routing = _require(profile, "routing", dict)
    expected_routing_keys = {
        "followup_route_id",
        "initial_route_id",
        "case_family",
        "mapping_reason",
    }
    if set(routing) != expected_routing_keys:
        raise ProfileError("routing 必须包含完整且唯一的统一路由映射字段。")
    for key in expected_routing_keys:
        if not isinstance(routing.get(key), str) or not routing[key].strip():
            raise ProfileError(f"routing.{key} 不可为空。")
    if routing["initial_route_id"] != route_id:
        raise ProfileError("routing.initial_route_id 必须与 route_id 一致。")

    issue_date = _require(profile, "issue_date", str)
    date_alignment = _require(profile, "date_alignment", dict)
    expected_date_alignment_keys = {
        "result_date",
        "decision_date",
        "comparison_decision_date",
        "primary_date",
        "primary_date_role",
        "reason",
    }
    if set(date_alignment) != expected_date_alignment_keys:
        raise ProfileError("date_alignment 必须包含完整且唯一的日期语义字段。")
    result_date = _require(date_alignment, "result_date", str)
    decision_date = _require(date_alignment, "decision_date", str)
    comparison_decision_date = _require(
        date_alignment, "comparison_decision_date", str
    )
    primary_date = _require(date_alignment, "primary_date", str)
    primary_date_role = _require(date_alignment, "primary_date_role", str)
    date_reason = _require(date_alignment, "reason", str)
    if primary_date_role not in {"result_date", "decision_date"}:
        raise ProfileError("primary_date_role 必须为 result_date 或 decision_date。")
    if not date_reason.strip():
        raise ProfileError("date_alignment.reason 必须说明日期角色判断依据。")
    try:
        issue = datetime.strptime(issue_date, "%Y%m%d").date()
        result = datetime.strptime(result_date, "%Y%m%d").date()
        decision = datetime.strptime(decision_date, "%Y%m%d").date()
        comparison_decision = datetime.strptime(
            comparison_decision_date, "%Y%m%d"
        ).date()
        primary = datetime.strptime(primary_date, "%Y%m%d").date()
    except ValueError as exc:
        raise ProfileError(
            "issue_date、result_date、decision_date、comparison_decision_date、"
            "primary_date 必须是 YYYYMMDD。"
        ) from exc
    if issue != result or decision != issue - timedelta(days=2):
        raise ProfileError("日期未遵守结果日=T、决策日=T-2 的对齐规则。")
    expected_primary = result if primary_date_role == "result_date" else decision
    if primary != expected_primary:
        raise ProfileError("primary_date 与 primary_date_role 指向的业务日期不一致。")
    if comparison_decision >= decision:
        raise ProfileError("comparison_decision_date 必须早于异常 decision_date。")

    store = _require(profile, "store", dict)
    material = _require(profile, "material", dict)
    if set(store) != {"name", "shop_id"} or set(material) != {"code", "name"}:
        raise ProfileError("store/material 字段不完整或包含未允许字段。")
    if not all(isinstance(value, str) for value in [*store.values(), *material.values()]):
        raise ProfileError("store/material 子字段必须是字符串。")
    if not store["name"].strip() and not store["shop_id"].strip():
        raise ProfileError("首次单次归因必须提供门店名称或 shop_id。")
    if not MATERIAL_RE.fullmatch(material["code"].strip()):
        raise ProfileError("首次单次归因必须提供 5–16 位物料编码。")
    if case_type == "unsupported" and route_id != "unsupported":
        raise ProfileError("unsupported case 必须使用 unsupported route。")

    inferred = infer_profile(
        _require(profile, "raw_prompt", str),
        reference_date=reference_date,
    )
    inferred_routing = inferred["routing"]
    if (
        inferred_routing["case_family"] == "recommendation_anomaly"
        and case_type == "shortage"
    ):
        raise ProfileError(
            "推荐/状态变化不等于真实缺货；没有实际缺货事实时不能使用 ops_shortage。"
        )
    semantic_fields = {
        "case_type": case_type,
        "route_id": route_id,
        "issue_date": issue_date,
        "result_date": result_date,
        "decision_date": decision_date,
        "comparison_decision_date": comparison_decision_date,
        "primary_date": primary_date,
        "primary_date_role": primary_date_role,
        "followup_route_id": routing["followup_route_id"],
        "case_family": routing["case_family"],
    }
    inferred_fields = {
        "case_type": inferred["case_type"],
        "route_id": inferred["route_id"],
        "issue_date": inferred["issue_date"],
        **{
            key: inferred["date_alignment"][key]
            for key in (
                "result_date",
                "decision_date",
                "comparison_decision_date",
                "primary_date",
                "primary_date_role",
            )
        },
        "followup_route_id": inferred_routing["followup_route_id"],
        "case_family": inferred_routing["case_family"],
    }
    conflicts = [
        key
        for key, value in semantic_fields.items()
        if value != inferred_fields[key]
    ]
    if conflicts:
        raise ProfileError(
            "profile 与原始问题的确定性日期/路由语义冲突："
            + ", ".join(conflicts)
        )

    for key in ("user_claims", "required_evidence_groups", "unresolved_fields"):
        if not all(isinstance(item, str) for item in _require(profile, key, list)):
            raise ProfileError(f"{key} 必须是字符串数组。")
    refs = _require(profile, "subject_refs", list)
    for ref in refs:
        if not isinstance(ref, dict) or set(ref) != {"path", "purpose"}:
            raise ProfileError("subject_refs 必须包含 path/purpose。")
        path = ref.get("path")
        if not isinstance(path, str) or not path.startswith("knowledge/"):
            raise ProfileError("subject_refs.path 必须是 knowledge/ 下的相对路径。")
        if not isinstance(ref.get("purpose"), str) or not ref["purpose"].strip():
            raise ProfileError("subject_refs.purpose 不可为空。")
    if profile.get("routing_confidence") not in {"high", "medium", "low"}:
        raise ProfileError("routing_confidence 必须为 high/medium/low。")
    return profile


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--profile", type=Path)
    source.add_argument("--prompt")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args(argv)
    try:
        if args.prompt is not None:
            profile = validate_profile(infer_profile(args.prompt))
            if args.output is not None:
                args.output.parent.mkdir(parents=True, exist_ok=True)
                args.output.write_text(
                    json.dumps(profile, ensure_ascii=False, indent=2) + "\n",
                    encoding="utf-8",
                )
        else:
            if args.output is not None:
                raise ProfileError("--output 只与 --prompt 一起使用。")
            profile = validate_profile(read_json(args.profile))
    except ProfileError as exc:
        print(json.dumps({"ok": False, "error": str(exc)}, ensure_ascii=False), file=sys.stderr)
        return 2
    result = {
        "ok": True,
        "case_id": profile.get("case_id", ""),
        "case_type": profile["case_type"],
        "route_id": profile["route_id"],
        "routing": profile["routing"],
        "date_alignment": profile["date_alignment"],
    }
    if args.output is not None:
        result["output"] = str(args.output)
    print(json.dumps(result, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
