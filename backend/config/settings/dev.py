"""Хөгжүүлэлтийн орчин."""

from .base import *  # noqa: F401,F403
from .base import INSTALLED_APPS, MIDDLEWARE, REST_FRAMEWORK, env

DEBUG = True
ALLOWED_HOSTS = ["*"]

# Flutter web / эмулятороос дуудахад
CORS_ALLOW_ALL_ORIGINS = True

INSTALLED_APPS += ["django_extensions"]

# Хөтчөөс API-г шууд харахад хялбар болгоно
REST_FRAMEWORK["DEFAULT_RENDERER_CLASSES"] = (
    "rest_framework.renderers.JSONRenderer",
    "rest_framework.renderers.BrowsableAPIRenderer",
)

EMAIL_BACKEND = "django.core.mail.backends.console.EmailBackend"

# Redis байхгүй үед ажиллах уян хатан нөөц
if env.bool("USE_LOCMEM_CACHE", default=True):
    CACHES = {
        "default": {
            "BACKEND": "django.core.cache.backends.locmem.LocMemCache",
            "LOCATION": "yuhiihve-dev",
        }
    }

# Celery-г синхроноор ажиллуулж, brokerгүйгээр турших
CELERY_TASK_ALWAYS_EAGER = env.bool("CELERY_TASK_ALWAYS_EAGER", default=True)
CELERY_TASK_EAGER_PROPAGATES = True

try:  # debug_toolbar суусан үед л идэвхжинэ
    import debug_toolbar  # noqa: F401
except ImportError:
    pass
else:
    INSTALLED_APPS += ["debug_toolbar"]
    MIDDLEWARE.insert(0, "debug_toolbar.middleware.DebugToolbarMiddleware")
    INTERNAL_IPS = ["127.0.0.1"]
