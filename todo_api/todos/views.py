import base64
import json

from rest_framework import status
from rest_framework.response import Response
from rest_framework.views import APIView

from . import store
from .serializers import TodoSerializer


_MAX_LIMIT = 100
_DEFAULT_LIMIT = 10


def _encode_cursor(key: dict | None) -> str | None:
    if not key:
        return None
    raw = json.dumps(key, separators=(",", ":")).encode()
    return base64.urlsafe_b64encode(raw).decode().rstrip("=")


def _decode_cursor(s: str | None) -> dict | None:
    if not s:
        return None
    try:
        padded = s + "=" * (-len(s) % 4)
        return json.loads(base64.urlsafe_b64decode(padded.encode()))
    except (ValueError, json.JSONDecodeError):
        return None


class TodoListCreate(APIView):
    def get(self, request):
        try:
            limit = max(1, min(_MAX_LIMIT, int(request.query_params.get("limit", _DEFAULT_LIMIT))))
        except (TypeError, ValueError):
            limit = _DEFAULT_LIMIT
        start_key = _decode_cursor(request.query_params.get("cursor"))
        items, last_key = store.list_paginated(limit=limit, start_key=start_key)
        return Response({
            "items": items,
            "next_cursor": _encode_cursor(last_key),
        })

    def post(self, request):
        serializer = TodoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        item = store.create(**serializer.validated_data)
        return Response(item, status=status.HTTP_201_CREATED)


class TodoDetail(APIView):
    def get(self, _request, pk):
        item = store.get(pk)
        if item is None:
            return Response({"detail": "Not found."}, status=status.HTTP_404_NOT_FOUND)
        return Response(item)

    def patch(self, request, pk):
        serializer = TodoSerializer(data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        item = store.update(pk, **serializer.validated_data)
        if item is None:
            return Response({"detail": "Not found."}, status=status.HTTP_404_NOT_FOUND)
        return Response(item)

    def delete(self, _request, pk):
        if not store.delete(pk):
            return Response({"detail": "Not found."}, status=status.HTTP_404_NOT_FOUND)
        return Response(status=status.HTTP_204_NO_CONTENT)
