from django.db.models import Count, Q
from django.shortcuts import get_object_or_404
from drf_spectacular.utils import extend_schema
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated, IsAuthenticatedOrReadOnly
from rest_framework.response import Response

from apps.common.permissions import IsOwnerOrReadOnly
from apps.places.models import Place

from ..models import Collection, CollectionItem, Favorite
from .serializers import (
    CollectionDetailSerializer,
    CollectionItemWriteSerializer,
    CollectionSerializer,
    FavoriteSerializer,
)


@extend_schema(tags=["favorites"])
class FavoriteViewSet(viewsets.ReadOnlyModelViewSet):
    """Миний хадгалсан газрууд."""

    serializer_class = FavoriteSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        # Схем үүсгэх үед хүсэлт нэвтрээгүй байж болно
        if not self.request.user.is_authenticated:
            return Favorite.objects.none()
        return (
            Favorite.objects.filter(user=self.request.user)
            .select_related("place", "place__category")
            .prefetch_related("place__photos", "place__cuisines")
        )

    @action(detail=False, methods=["post"], url_path="toggle/(?P<slug>[^/.]+)")
    def toggle(self, request, slug=None):
        """Газрыг хадгалах / хасах — нэг л эндпойнтоор."""
        place = get_object_or_404(Place.objects.published(), slug=slug)
        favorite = Favorite.objects.filter(user=request.user, place=place).first()
        if favorite:
            favorite.delete()
            favorited = False
        else:
            Favorite.objects.create(user=request.user, place=place)
            favorited = True

        place.refresh_from_db(fields=["favorite_count"])
        return Response({"favorited": favorited, "favorite_count": place.favorite_count})


@extend_schema(tags=["favorites"])
class CollectionViewSet(viewsets.ModelViewSet):
    """Хэрэглэгчийн жагсаалтууд (\"Эхний болзоонд\", \"Найзуудтай\" гэх мэт)."""

    permission_classes = [IsAuthenticatedOrReadOnly, IsOwnerOrReadOnly]
    lookup_field = "uuid"

    def get_queryset(self):
        qs = Collection.objects.annotate(place_count=Count("items")).select_related("owner")
        user = self.request.user
        if user.is_authenticated:
            return qs.filter(Q(is_public=True) | Q(owner=user))
        return qs.filter(is_public=True)

    def get_serializer_class(self):
        if self.action == "retrieve":
            return CollectionDetailSerializer
        return CollectionSerializer

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)

    @action(detail=False, methods=["get"], permission_classes=[IsAuthenticated])
    def mine(self, request):
        qs = Collection.objects.filter(owner=request.user).annotate(place_count=Count("items"))
        serializer = CollectionSerializer(qs, many=True, context=self.get_serializer_context())
        return Response(serializer.data)

    @action(detail=True, methods=["post"], permission_classes=[IsAuthenticated], url_path="items")
    def add_item(self, request, uuid=None):
        collection = self.get_object()
        if collection.owner != request.user:
            return Response({"detail": "Зөвхөн эзэмшигч нэмнэ."}, status=status.HTTP_403_FORBIDDEN)

        serializer = CollectionItemWriteSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        item, created = CollectionItem.objects.get_or_create(
            collection=collection,
            place=serializer.validated_data["place"],
            defaults={
                "note": serializer.validated_data.get("note", ""),
                "order": serializer.validated_data.get("order", 0),
            },
        )
        return Response(
            {"detail": "Нэмэгдлээ." if created else "Аль хэдийн жагсаалтад байна."},
            status=status.HTTP_201_CREATED if created else status.HTTP_200_OK,
        )

    @action(
        detail=True,
        methods=["delete"],
        permission_classes=[IsAuthenticated],
        url_path="items/(?P<slug>[^/.]+)",
    )
    def remove_item(self, request, uuid=None, slug=None):
        collection = self.get_object()
        if collection.owner != request.user:
            return Response({"detail": "Зөвхөн эзэмшигч хасна."}, status=status.HTTP_403_FORBIDDEN)
        CollectionItem.objects.filter(collection=collection, place__slug=slug).delete()
        return Response(status=status.HTTP_204_NO_CONTENT)
