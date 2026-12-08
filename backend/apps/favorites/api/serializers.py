from rest_framework import serializers

from apps.places.api.serializers import PlaceListSerializer
from apps.places.models import Place

from ..models import Collection, CollectionItem, Favorite


class FavoriteSerializer(serializers.ModelSerializer):
    place = PlaceListSerializer(read_only=True)

    class Meta:
        model = Favorite
        fields = ("id", "place", "note", "created_at")


class CollectionItemSerializer(serializers.ModelSerializer):
    place = PlaceListSerializer(read_only=True)

    class Meta:
        model = CollectionItem
        fields = ("id", "place", "note", "order", "added_at")


class CollectionSerializer(serializers.ModelSerializer):
    place_count = serializers.IntegerField(read_only=True)
    owner_name = serializers.CharField(source="owner.display_name", read_only=True)

    class Meta:
        model = Collection
        fields = (
            "uuid",
            "name",
            "slug",
            "description",
            "cover",
            "is_public",
            "place_count",
            "owner_name",
            "created_at",
        )
        read_only_fields = ("uuid", "slug", "created_at")


class CollectionDetailSerializer(CollectionSerializer):
    items = CollectionItemSerializer(many=True, read_only=True)

    class Meta(CollectionSerializer.Meta):
        fields = CollectionSerializer.Meta.fields + ("items",)


class CollectionItemWriteSerializer(serializers.Serializer):
    place = serializers.SlugRelatedField(slug_field="slug", queryset=Place.objects.published())
    note = serializers.CharField(required=False, allow_blank=True, max_length=200)
    order = serializers.IntegerField(required=False, default=0)
