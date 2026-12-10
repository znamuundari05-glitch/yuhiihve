from django.db.models import Count, Q
from drf_spectacular.utils import OpenApiParameter, extend_schema
from rest_framework import mixins, status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import AllowAny, IsAuthenticated, IsAuthenticatedOrReadOnly
from rest_framework.response import Response

from apps.common.geo import filter_nearby
from apps.common.permissions import IsPlaceEditorOrReadOnly
from apps.favorites.models import Favorite

from ..models import Amenity, Category, Cuisine, Place, PlacePhoto, PlaceView
from .filters import PlaceFilter
from .serializers import (
    AmenitySerializer,
    CategorySerializer,
    CuisineSerializer,
    PlaceDetailSerializer,
    PlaceListSerializer,
    PlacePhotoSerializer,
    PlaceWriteSerializer,
)


@extend_schema(tags=["places"])
class CategoryViewSet(viewsets.ReadOnlyModelViewSet):
    serializer_class = CategorySerializer
    permission_classes = [AllowAny]
    lookup_field = "slug"
    pagination_class = None

    def get_queryset(self):
        return Category.objects.filter(is_active=True).annotate(
            place_count=Count("places", filter=Q(places__status=Place.Status.PUBLISHED))
        )


@extend_schema(tags=["places"])
class CuisineViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Cuisine.objects.all()
    serializer_class = CuisineSerializer
    permission_classes = [AllowAny]
    lookup_field = "slug"
    pagination_class = None


@extend_schema(tags=["places"])
class AmenityViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Amenity.objects.all()
    serializer_class = AmenitySerializer
    permission_classes = [AllowAny]
    lookup_field = "slug"
    pagination_class = None


@extend_schema(tags=["places"])
class PlaceViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticatedOrReadOnly]
    lookup_field = "slug"
    filterset_class = PlaceFilter
    search_fields = ("name", "name_en", "description", "address", "district")
    ordering_fields = (
        "ranking_score",
        "rating_avg",
        "rating_count",
        "favorite_count",
        "created_at",
        "average_check",
    )
    ordering = ("-ranking_score",)

    def get_queryset(self):
        qs = Place.objects.published().with_relations()

        # Админ өөрийн ноорог/хүлээгдэж буй газруудаа ч харна
        user = self.request.user
        if user.is_authenticated and (user.is_staff or user.is_business):
            qs = (
                Place.objects.filter(deleted_at__isnull=True)
                .with_relations()
                .filter(Q(status=Place.Status.PUBLISHED) | Q(owner=user) | Q(submitted_by=user))
            )

        lat, lng = self.request.query_params.get("lat"), self.request.query_params.get("lng")
        if lat and lng:
            try:
                radius = float(self.request.query_params.get("radius_km", 5))
                qs = filter_nearby(qs, float(lat), float(lng), radius)
            except (TypeError, ValueError):
                raise ValidationError({"lat": "lat/lng/radius_km тоон утга байх ёстой."}) from None
        return qs

    def get_serializer_class(self):
        if self.action in ("create", "update", "partial_update"):
            return PlaceWriteSerializer
        if self.action == "retrieve":
            return PlaceDetailSerializer
        return PlaceListSerializer

    def get_permissions(self):
        if self.action in ("update", "partial_update", "destroy"):
            # Өөрийн нэмсэн газраа засах, устгах эрхтэй. Эрхийг объект тус бүрээр
            # шалгана — бусдын газрыг зөвхөн админ өөрчилнө.
            return [IsPlaceEditorOrReadOnly()]
        return super().get_permissions()

    def _attach_favorites(self, places):
        """is_favorited-ийг нэг асуулгаар бөглөж, N+1-ээс сэргийлнэ."""
        user = self.request.user
        if not user.is_authenticated:
            return
        ids = set(
            Favorite.objects.filter(user=user, place__in=places).values_list("place_id", flat=True)
        )
        for place in places:
            place._favorited_ids = ids

    def list(self, request, *args, **kwargs):
        queryset = self.filter_queryset(self.get_queryset())
        page = self.paginate_queryset(queryset)
        if page is not None:
            self._attach_favorites(page)
            serializer = self.get_serializer(page, many=True)
            return self.get_paginated_response(serializer.data)
        places = list(queryset)
        self._attach_favorites(places)
        return Response(self.get_serializer(places, many=True).data)

    def retrieve(self, request, *args, **kwargs):
        place = self.get_object()
        # Үзэлт бүртгэх (trending бодоход хэрэгтэй)
        PlaceView.objects.create(
            place=place,
            user=request.user if request.user.is_authenticated else None,
            session_key=request.session.session_key or "",
        )
        Place.objects.filter(pk=place.pk).update(view_count=place.view_count + 1)
        serializer = self.get_serializer(place)
        return Response(serializer.data)

    @extend_schema(
        parameters=[
            OpenApiParameter("lat", float, description="Өргөрөг", required=True),
            OpenApiParameter("lng", float, description="Уртраг", required=True),
            OpenApiParameter("radius_km", float, description="Радиус (км), анхдагч 3"),
        ]
    )
    @action(detail=False, methods=["get"], permission_classes=[AllowAny])
    def nearby(self, request):
        """Ойролцоох газрууд — зайгаар эрэмбэлсэн."""
        try:
            lat = float(request.query_params["lat"])
            lng = float(request.query_params["lng"])
            radius = float(request.query_params.get("radius_km", 3))
        except (KeyError, TypeError, ValueError):
            raise ValidationError({"detail": "lat ба lng параметр шаардлагатай."}) from None

        qs = filter_nearby(Place.objects.published().with_relations(), lat, lng, radius).order_by(
            "distance_km"
        )

        page = self.paginate_queryset(qs)
        serializer = PlaceListSerializer(page, many=True, context=self.get_serializer_context())
        return self.get_paginated_response(serializer.data)

    @action(detail=False, methods=["get"], permission_classes=[AllowAny])
    def featured(self, request):
        """Нүүр хуудсанд гарах онцлох газрууд."""
        qs = Place.objects.published().with_relations().filter(is_featured=True)[:10]
        serializer = PlaceListSerializer(qs, many=True, context=self.get_serializer_context())
        return Response(serializer.data)

    @action(detail=True, methods=["post"], permission_classes=[IsAuthenticated])
    def photos(self, request, slug=None):
        """Газарт зураг нэмэх."""
        place = self.get_object()
        serializer = PlacePhotoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save(place=place, uploaded_by=request.user)
        return Response(serializer.data, status=status.HTTP_201_CREATED)


@extend_schema(tags=["places"])
class PlacePhotoViewSet(mixins.DestroyModelMixin, viewsets.GenericViewSet):
    queryset = PlacePhoto.objects.all()
    serializer_class = PlacePhotoSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        if user.is_staff:
            return PlacePhoto.objects.all()
        return PlacePhoto.objects.filter(uploaded_by=user)
