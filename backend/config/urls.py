"""Yuhiihve URL тохиргоо."""

from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import include, path
from drf_spectacular.views import (
    SpectacularAPIView,
    SpectacularRedocView,
    SpectacularSwaggerView,
)

from apps.common.views import health_check

api_v1 = [
    path("auth/", include("apps.accounts.api.urls")),
    path("places/", include("apps.places.api.urls")),
    path("reviews/", include("apps.reviews.api.urls")),
    path("favorites/", include("apps.favorites.api.urls")),
    path("ranking/", include("apps.ranking.api.urls")),
    path("search/", include("apps.search.api.urls")),
]

urlpatterns = [
    path("admin/", admin.site.urls),
    path("health/", health_check, name="health-check"),
    path("api/v1/", include((api_v1, "v1"), namespace="v1")),
    # OpenAPI баримт
    path("api/schema/", SpectacularAPIView.as_view(), name="schema"),
    path(
        "api/docs/",
        SpectacularSwaggerView.as_view(url_name="schema"),
        name="swagger-ui",
    ),
    path("api/redoc/", SpectacularRedocView.as_view(url_name="schema"), name="redoc"),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)

    # debug_toolbar нь INSTALLED_APPS-д нэмэгдсэн бол URL-ууд нь ч бүртгэгдсэн
    # байх ёстой, эс бөгөөс бүх хуудас "djdt is not a registered namespace"
    # алдаа өгнө.
    if "debug_toolbar" in settings.INSTALLED_APPS:
        urlpatterns += [path("__debug__/", include("debug_toolbar.urls"))]

admin.site.site_header = "Yuhiihve удирдлага"
admin.site.site_title = "Yuhiihve"
admin.site.index_title = "Газрууд, үнэлгээ, хэрэглэгчид"
