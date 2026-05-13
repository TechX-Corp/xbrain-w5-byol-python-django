from __future__ import annotations

import os
import uuid
from datetime import datetime, timezone

import boto3


_TABLE = None


def _table():
    global _TABLE
    if _TABLE is None:
        name = os.environ.get("TODO_TABLE_NAME")
        if not name:
            raise RuntimeError("TODO_TABLE_NAME env var is required")
        endpoint = os.environ.get("DYNAMODB_ENDPOINT_URL")
        resource = boto3.resource("dynamodb", endpoint_url=endpoint) if endpoint else boto3.resource("dynamodb")
        _TABLE = resource.Table(name)
    return _TABLE


def _now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def create(*, title: str, done: bool = False) -> dict:
    item = {
        "id": str(uuid.uuid4()),
        "title": title,
        "done": bool(done),
        "created_at": _now(),
    }
    _table().put_item(Item=item)
    return item


def list_all() -> list[dict]:
    items = _table().scan().get("Items", [])
    items.sort(key=lambda x: x.get("created_at", ""), reverse=True)
    return items


def list_paginated(*, limit: int = 10, start_key: dict | None = None) -> tuple[list[dict], dict | None]:
    kwargs: dict = {"Limit": int(limit)}
    if start_key:
        kwargs["ExclusiveStartKey"] = start_key
    result = _table().scan(**kwargs)
    items = result.get("Items", [])
    items.sort(key=lambda x: x.get("created_at", ""), reverse=True)
    return items, result.get("LastEvaluatedKey")


def get(todo_id: str) -> dict | None:
    return _table().get_item(Key={"id": todo_id}).get("Item")


def update(todo_id: str, *, title: str | None = None, done: bool | None = None) -> dict | None:
    fields = {}
    if title is not None:
        fields["title"] = title
    if done is not None:
        fields["done"] = bool(done)
    if not fields:
        return get(todo_id)

    expr = "SET " + ", ".join(f"#{k} = :{k}" for k in fields)
    names = {f"#{k}": k for k in fields}
    values = {f":{k}": v for k, v in fields.items()}

    resp = _table().update_item(
        Key={"id": todo_id},
        UpdateExpression=expr,
        ExpressionAttributeNames=names,
        ExpressionAttributeValues=values,
        ConditionExpression="attribute_exists(id)",
        ReturnValues="ALL_NEW",
    )
    return resp.get("Attributes")


def delete(todo_id: str) -> bool:
    resp = _table().delete_item(
        Key={"id": todo_id},
        ReturnValues="ALL_OLD",
    )
    return resp.get("Attributes") is not None
