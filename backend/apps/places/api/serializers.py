from drf_spectacular.utils import extend_schema_field
from rest_framework import serializers

from apps.accounts.api.serializers import PublicUserSerializer

from ..models import Amenity, Category, Cuisine, OpeningHour, Place, PlacePhoto

#: Нэг газар нэмэхэд зэрэг илгээж болох зургийн дээд тоо.
MAX_PHOTOS_PER_SUBMIT = 5

#: Нэг зургийн дээд хэмжээ (байт). Утасны камерын зураг ихэвчлэн 2-5 MB.
MAX_PHOTO_BYTES = 8 * 1024 * 1024


def validate_photo_size(image):
    """Хэт том файлыг эрт таслана — Pillow задлахаас өмнө."""
    if image.size > MAX_PHOTO_BYTES:
        mb = MAX_PHOTO_BYTES // (1024 * 1024)
        raise serializers.ValidationError(f"Зураг {mb}MB-аас их байж болохгүй.")
    return image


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
    can_edit = serializers.SerializerMethodField()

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
            "can_edit",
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
    def get_can_edit(self, obj):
        """Энэ хэрэглэгч тус газрыг засах/устгах эрхтэй эсэх.

        Апп үүнийг хараад засах, устгах товчоо харуулна. Эрхийг жинхэнээсээ
        `IsPlaceEditorOrReadOnly` шалгадаг — энэ нь зөвхөн UI-д зориулсан.
        """
        user = getattr(self.context.get("request"), "user", None)
        if not user or not user.is_authenticated:
            return False
        return bool(user.is_staff or obj.submitted_by_id == user.id or obj.owner_id == user.id)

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

    # Газар нэмэхтэй зэрэг зураг хүлээж авна (multipart/form-data).
    # Эхний зураг нь нүүр зураг болно.
    photos = serializers.ListField(
        child=serializers.ImageField(validators=[validate_photo_size]),
        required=False,
        write_only=True,
        max_length=MAX_PHOTOS_PER_SUBMIT,
        help_text="Газрын зураг. multipart/form-data-аар `photos` түлхүүрийг давтаж илгээнэ.",
    )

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
            "photos",
        )

    def create(self, validated_data):
        hours = validated_data.pop("opening_hours", [])
        cuisines = validated_data.pop("cuisines", [])
        amenities = validated_data.pop("amenities", [])
        photos = validated_data.pop("photos", [])
        user = self.context["request"].user

        place = Place.objects.create(
            submitted_by=user,
            # Хэрэглэгчийн нэмсэн газар шууд нийтлэгдэнэ — хяналтын дараалал
            # байхгүй. Буруу, давхардсан бичлэгийг админаас устгана.
            status=Place.Status.PUBLISHED,
            **validated_data,
        )
        place.cuisines.set(cuisines)
        place.amenities.set(amenities)
        for hour in hours:
            OpeningHour.objects.create(place=place, **hour)
        self._save_photos(place, photos, user)

        # Оноо бодохгүй бол шинэ газар 0 оноотой үлдэж, жагсаалтын хамгийн
        # адагт сууна — хэрэглэгч "нэмэгдсэнгүй" гэж ойлгоно.
        from apps.ranking.services import recompute_place_score

        recompute_place_score(place)
        return place

    @staticmethod
    def _save_photos(place, photos, user):
        """Зургуудыг хадгална.

        Нүүр зураг нь картан дээр гардаг тул эхний зургийг түүгээр тавина —
        гэхдээ зөвхөн тухайн газар урьд нь нүүр зураггүй байсан тохиолдолд.
        Засварлахдаа нэмсэн зураг өмнөх нүүр зургийг дарж солихгүй.
        """
        existing = place.photos.count()
        has_cover = place.photos.filter(is_cover=True).exists()
        for index, image in enumerate(photos):
            PlacePhoto.objects.create(
                place=place,
                image=image,
                is_cover=not has_cover and index == 0,
                order=existing + index,
                uploaded_by=user if user.is_authenticated else None,
            )

    def update(self, instance, validated_data):
        hours = validated_data.pop("opening_hours", None)
        cuisines = validated_data.pop("cuisines", None)
        amenities = validated_data.pop("amenities", None)
        photos = validated_data.pop("photos", [])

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
        self._save_photos(instance, photos, self.context["request"].user)
        return instance
