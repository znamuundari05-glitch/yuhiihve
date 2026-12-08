from django.contrib.postgres.search import TrigramSimilarity
from django.db.models import Q, Value
from django.db.models.functions import Greatest
from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import OpenApiParameter, extend_schema
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny
from rest_framework.response import Response

from apps.common.pagination import StandardPagination
from apps.places.api.serializers import PlaceListSerializer
from apps.places.models import Cuisine, Place


@extend_schema(
    tags=["search"],
    responses=PlaceListSerializer(many=True),
    parameters=[
        OpenApiParameter("q", str, description="Хайх үг", required=True),
        OpenApiParameter("lat", float, description="Өргөрөг — ойролцоохыг эрэмбэлэхэд"),
        OpenApiParameter("lng", float, description="Уртраг"),
    ],
)
@api_view(["GET"])
@permission_classes([AllowAny])
def search_places(request):
    """
    Газар хайх.

    Кирилл бичгийн алдааг тэвчихийн тулд trigram (pg_trgm) ашиглана —
    "Моднй" гэж бичсэн ч "Модерн Номадс" олдоно.
    """
    query = (request.query_params.get("q") or "").strip()
    if len(query) < 2:
        return Response(
            {"detail": "Дор хаяж 2 тэмдэгт оруулна уу."}, status=status.HTTP_400_BAD_REQUEST
        )

    qs = (
        Place.objects.published()
        .with_relations()
        .annotate(
            similarity=Greatest(
                TrigramSimilarity("name", query),
                TrigramSimilarity("name_en", query),
                TrigramSimilarity("address", query),
                TrigramSimilarity("district", query),
                Value(0.0),
            )
        )
        .filter(
            Q(similarity__gt=0.15)
            | Q(name__icontains=query)
            | Q(description__icontains=query)
            | Q(cuisines__name__icontains=query)
        )
        .distinct()
        .order_by("-similarity", "-ranking_score")
    )

    paginator = StandardPagination()
    page = paginator.paginate_queryset(qs, request)
    serializer = PlaceListSerializer(page, many=True, context={"request": request})
    return paginator.get_paginated_response(serializer.data)


@extend_schema(
    tags=["search"],
    responses=OpenApiTypes.OBJECT,
    parameters=[OpenApiParameter("q", str, required=True)],
)
@api_view(["GET"])
@permission_classes([AllowAny])
def autocomplete(request):
    """Хайлтын талбарт бичих үед гарах санал — хөнгөн бөгөөд хурдан."""
    query = (request.query_params.get("q") or "").strip()
    if len(query) < 2:
        return Response([])

    places = (
        Place.objects.published()
        .filter(Q(name__istartswith=query) | Q(name__icontains=query))
        .order_by("-ranking_score")
        .values("name", "slug", "district")[:8]
    )
    cuisines = Cuisine.objects.filter(name__icontains=query).values("name", "slug")[:4]

    return Response(
        {
            "places": [
                {"type": "place", "label": p["name"], "slug": p["slug"], "sub": p["district"]}
                for p in places
            ],
            "cuisines": [
                {"type": "cuisine", "label": c["name"], "slug": c["slug"]} for c in cuisines
            ],
        }
    )
