from drf_spectacular.utils import extend_schema_field
from rest_framework import serializers

from apps.accounts.api.serializers import PublicUserSerializer

from ..models import Amenity, Category, Cuisine, OpeningHour, Place, PlacePhoto


class CategorySerializer(serializers.ModelSerializer):
    place_count = serializers.IntegerField(read_only=True)

    class Meta:
        model = Category
        fields = ("id", "name", "name_en", "slug", "icon", "description", "place_count")


class CuisineSerializer(serializers.ModelSerializer):
    class Meta:
        model = Cuisine
        fields = ("id", "name", "slug", "emoji")


class AmenitySerializer(serializers.ModelSerializer):
    class Meta:
        model = Amenity
        fields = ("id", "name", "slug", "icon", "is_date_friendly")


class PlacePhotoSerializer(serializers.ModelSerializer):
    class Meta:
        model = PlacePhoto
        fields = ("id", "image", "caption", "is_cover", "order")


class OpeningHourSerializer(serializers.ModelSerializer):
    weekday_display = serializers.CharField(source="get_weekday_display", read_only=True)

    class Meta:
        model = OpeningHour
        fields = ("weekday", "weekday_display", "opens_at", "closes_at", "is_closed")


class PlaceListSerializer(serializers.ModelSerializer):
    """Жагсаалтад — хөнгөн, зөвхөн картанд хэрэгтэй талбарууд."""

    category = serializers.StringRelatedField()
    category_slug = serializers.SlugField(source="category.slug", read_only=True)
    cover_image = serializers.SerializerMethodField()
    cuisines = serializers.StringRelatedField(many=True)
    distance_km = serializers.FloatField(read_only=True, required=False)
    is_favorited = serializers.SerializerMethodField()
    is_open_now = serializers.SerializerMethodField()

    class Meta:
        model = Place
        fields = (
            "uuid",
            "name",
            "slug",
            "short_description",
            "category",
            "category_slug",
            "cuisines",
            "district",
            "address",
            "latitude",
            "longitude",
            "price_level",
            "average_check",
            "rating_avg",
            "rating_count",
            "ranking_score",
            "favorite_count",
            "is_featured",
            "is_verified",
            "cover_image",
            "distance_km",
            "is_favorited",
            "is_open_now",
        )

    @extend_schema_field(serializers.URLField(allow_null=True))
    def get_cover_image(self, obj):
        photo = obj.cover_photo
        if not photo:
            return None
        request = self.context.get("request")
        url = photo.image.url
        return request.build_absolute_uri(url) if request else url

    @extend_schema_field(serializers.BooleanField())
    def get_is_open_now(self, obj):
        """with_open_status() annotate хийсэн бол түүнийг ашиглана."""
        annotated = getattr(obj, "is_open_annotated", None)
        return annotated if annotated is not None else obj.is_open_now

    @extend_schema_field(serializers.BooleanField())
    def get_is_favorited(self, obj):
        user = getattr(self.context.get("request"), "user", None)
        if not user or not user.is_authenticated:
            return False
        # ViewSet дээр prefetch хийсэн бол DB-д дахин очихгүй
        cached = getattr(obj, "_favorited_ids", None)
        if cached is not None:
            return obj.pk in cached
        return obj.favorited_by.filter(user=user).exists()


class PlaceDetailSerializer(PlaceListSerializer):
    """Дэлгэрэнгүй дэлгэц."""

    category = CategorySerializer(read_only=True)
    cuisines = CuisineSerializer(many=True, read_only=True)
    amenities = AmenitySerializer(many=True, read_only=True)
    photos = PlacePhotoSerializer(many=True, read_only=True)
    opening_hours = OpeningHourSerializer(many=True, read_only=True)
    owner = PublicUserSerializer(read_only=True)

    class Meta(PlaceListSerializer.Meta):
        fields = PlaceListSerializer.Meta.fields + (
            "name_en",
            "description",
            "city",
            "phone",
            "website",
            "facebook",
            "instagram",
            "email",
            "capacity",
            "accepts_reservation",
            "has_delivery",
            "amenities",
            "photos",
            "opening_hours",
            "owner",
            "view_count",
            "created_at",
        )


class PlaceWriteSerializer(serializers.ModelSerializer):
    """Хэрэглэгч шинэ газар санал болгох / админ засах."""

    opening_hours = OpeningHourSerializer(many=True, required=False)

    class Meta:
        model = Place
        fields = (
            "name",
            "name_en",
            "short_description",
            "description",
            "category",
            "cuisines",
            "amenities",
            "address",
            "district",
            "city",
            "latitude",
            "longitude",
            "phone",
            "website",
            "facebook",
            "instagram",
            "email",
            "price_level",
            "average_check",
            "capacity",
            "accepts_reservation",
            "has_delivery",
            "opening_hours",
        )

    def create(self, validated_data):
        hours = validated_data.pop("opening_hours", [])
        cuisines = validated_data.pop("cuisines", [])
        amenities = validated_data.pop("amenities", [])
        user = self.context["request"].user

        place = Place.objects.create(
            submitted_by=user,
            # Админ бус хэрэглэгчийн нэмсэн газар эхлээд хяналтад орно
            status=Place.Status.PUBLISHED if user.is_staff else Place.Status.PENDING,
            **validated_data,
        )
        place.cuisines.set(cuisines)
        place.amenities.set(amenities)
        for hour in hours:
            OpeningHour.objects.create(place=place, **hour)
        return place

    def update(self, instance, validated_data):
        hours = validated_data.pop("opening_hours", None)
        cuisines = validated_data.pop("cuisines", None)
        amenities = validated_data.pop("amenities", None)

        for attr, value in validated_data.items():
            setattr(instance, attr, value)
        instance.save()

        if cuisines is not None:
            instance.cuisines.set(cuisines)
        if amenities is not None:
            instance.amenities.set(amenities)
        if hours is not None:
            instance.opening_hours.all().delete()
            for hour in hours:
                OpeningHour.objects.create(place=instance, **hour)
        return instance
