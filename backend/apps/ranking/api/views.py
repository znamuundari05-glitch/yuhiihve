from django.db.models import Count, Q
from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import OpenApiParameter, extend_schema
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny
from rest_framework.response import Response

from apps.places.api.serializers import PlaceListSerializer
from apps.places.models import Category, Place

from ..services import trending_places


@extend_schema(
    tags=["ranking"],
    responses=PlaceListSerializer(many=True),
    parameters=[
        OpenApiParameter("category", str, description="Ангиллын slug"),
        OpenApiParameter("district", str, description="Дүүрэг"),
        OpenApiParameter("limit", int, description="Хэдэн газар (анхдагч 20, дээд тал нь 50)"),
    ],
)
@api_view(["GET"])
@permission_classes([AllowAny])
def top_places(request):
    """Шилдэг газрууд — ангилал/дүүргээр нарийсгаж болно."""
    try:
        limit = min(int(request.query_params.get("limit", 20)), 50)
    except ValueError:
        return Response({"detail": "limit нь тоо байх ёстой."}, status=status.HTTP_400_BAD_REQUEST)

    qs = Place.objects.published().with_relations()

    category = request.query_params.get("category")
    if category:
        qs = qs.filter(category__slug=category)

    district = request.query_params.get("district")
    if district:
        qs = qs.filter(district__icontains=district)

    qs = qs.order_by("-ranking_score", "-rating_avg")[:limit]
    data = PlaceListSerializer(qs, many=True, context={"request": request}).data

    # Байрлалын дугаар нэмнэ
    for position, item in enumerate(data, start=1):
        item["rank"] = position

    return Response({"count": len(data), "results": data})


@extend_schema(tags=["ranking"], responses=PlaceListSerializer(many=True))
@api_view(["GET"])
@permission_classes([AllowAny])
def trending(request):
    """Сүүлийн 7 хоногт хамгийн их яригдаж буй газрууд."""
    try:
        days = min(int(request.query_params.get("days", 7)), 30)
        limit = min(int(request.query_params.get("limit", 20)), 50)
    except ValueError:
        return Response(
            {"detail": "days/limit нь тоо байх ёстой."}, status=status.HTTP_400_BAD_REQUEST
        )

    qs = trending_places(days=days, limit=limit)
    data = PlaceListSerializer(qs, many=True, context={"request": request}).data
    return Response({"count": len(data), "days": days, "results": data})


@extend_schema(tags=["ranking"], responses=PlaceListSerializer(many=True))
@api_view(["GET"])
@permission_classes([AllowAny])
def leaderboard(request):
    """Ангилал бүрээр топ 5 — нүүр хуудсанд нэг дуудлагаар бүгдийг авна."""
    result = []
    categories = Category.objects.filter(is_active=True).annotate(
        total=Count("places", filter=Q(places__status=Place.Status.PUBLISHED))
    )
    for category in categories:
        qs = (
            Place.objects.published()
            .with_relations()
            .filter(category=category)
            .order_by("-ranking_score")[:5]
        )
        if not qs:
            continue
        result.append(
            {
                "category": {"name": category.name, "slug": category.slug, "icon": category.icon},
                "total": category.total,
                "places": PlaceListSerializer(qs, many=True, context={"request": request}).data,
            }
        )
    return Response(result)


@extend_schema(tags=["ranking"], responses=OpenApiTypes.OBJECT)
@api_view(["GET"])
@permission_classes([AllowAny])
def place_rank_history(request, slug):
    """Тухайн газрын байрлалын түүх — графикт зурахад."""
    from ..models import RankingSnapshot

    place = Place.objects.published().filter(slug=slug).first()
    if not place:
        return Response({"detail": "Газар олдсонгүй."}, status=status.HTTP_404_NOT_FOUND)

    snapshots = (
        RankingSnapshot.objects.filter(place=place)
        .order_by("captured_on")
        .values("captured_on", "position", "score", "rating_avg", "rating_count")[:52]
    )
    return Response({"place": place.name, "history": list(snapshots)})
