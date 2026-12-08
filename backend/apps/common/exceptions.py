"""API алдааны нэгдсэн хариу формат."""

import logging

from django.core.exceptions import ValidationError as DjangoValidationError
from django.http import Http404
from rest_framework import exceptions
from rest_framework.response import Response
from rest_framework.views import exception_handler as drf_exception_handler

logger = logging.getLogger(__name__)


def api_exception_handler(exc, context):
    """Бүх алдааг {"error": {...}} хэлбэрт оруулна — Flutter тал нэг л загвар задална."""
    if isinstance(exc, DjangoValidationError):
        exc = exceptions.ValidationError(
            exc.message_dict if hasattr(exc, "message_dict") else exc.messages
        )
    if isinstance(exc, Http404):
        exc = exceptions.NotFound()

    response = drf_exception_handler(exc, context)

    if response is None:
        logger.exception("Бүртгэгдээгүй алдаа", exc_info=exc)
        return Response(
            {
                "error": {
                    "code": "server_error",
                    "message": "Дотоод алдаа гарлаа. Түр хүлээгээд дахин оролдоно уу.",
                    "details": None,
                }
            },
            status=500,
        )

    detail = response.data
    code = getattr(exc, "default_code", "error")
    message = "Хүсэлт боловсруулахад алдаа гарлаа."
    details = None

    if isinstance(detail, dict):
        if "detail" in detail:
            message = str(detail["detail"])
        else:
            message = "Оруулсан мэдээлэл буруу байна."
            details = detail
    elif isinstance(detail, list):
        details = detail
        message = str(detail[0]) if detail else message

    response.data = {"error": {"code": code, "message": message, "details": details}}
    return response
