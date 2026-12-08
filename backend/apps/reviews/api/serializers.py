from drf_spectacular.utils import extend_schema_field
from rest_framework import serializers

from apps.accounts.api.serializers import PublicUserSerializer
from apps.places.models import Place

from ..models import Review, ReviewPhoto, ReviewReport


class ReviewPhotoSerializer(serializers.ModelSerializer):
    class Meta:
        model = ReviewPhoto
        fields = ("id", "image", "caption")


class ReviewSerializer(serializers.ModelSerializer):
    author = PublicUserSerializer(read_only=True)
    photos = ReviewPhotoSerializer(many=True, read_only=True)
    place_name = serializers.CharField(source="place.name", read_only=True)
    place_slug = serializers.SlugField(source="place.slug", read_only=True)
    is_mine = serializers.SerializerMethodField()
    voted_helpful = serializers.SerializerMethodField()

    class Meta:
        model = Review
        fields = (
            "uuid",
            "place_name",
            "place_slug",
            "author",
            "rating",
            "rating_food",
            "rating_service",
            "rating_ambience",
            "rating_value",
            "title",
            "body",
            "visited_at",
            "photos",
            "helpful_count",
            "voted_helpful",
            "is_mine",
            "created_at",
            "updated_at",
        )
        read_only_fields = ("uuid", "helpful_count", "created_at", "updated_at")

    @extend_schema_field(serializers.BooleanField())
    def get_is_mine(self, obj):
        user = getattr(self.context.get("request"), "user", None)
        return bool(user and user.is_authenticated and obj.author_id == user.id)

    @extend_schema_field(serializers.BooleanField())
    def get_voted_helpful(self, obj):
        user = getattr(self.context.get("request"), "user", None)
        if not user or not user.is_authenticated:
            return False
        return obj.votes.filter(user=user).exists()


class ReviewWriteSerializer(serializers.ModelSerializer):
    place = serializers.SlugRelatedField(
        slug_field="slug", queryset=Place.objects.published(), write_only=True
    )

    class Meta:
        model = Review
        fields = (
            "place",
            "rating",
            "rating_food",
            "rating_service",
            "rating_ambience",
            "rating_value",
            "title",
            "body",
            "visited_at",
        )

    def validate(self, attrs):
        request = self.context["request"]
        place = attrs.get("place") or getattr(self.instance, "place", None)
        # Шинэ үнэлгээ үүсгэж байгаа үед давхардлыг урьдчилж шалгана
        if (
            self.instance is None
            and Review.objects.filter(
                place=place, author=request.user, deleted_at__isnull=True
            ).exists()
        ):
            raise serializers.ValidationError(
                {"place": "Та энэ газарт аль хэдийн үнэлгээ өгсөн байна. Хуучныг засна уу."}
            )
        if not attrs.get("body") and not attrs.get("title") and attrs.get("rating") is None:
            raise serializers.ValidationError("Үнэлгээ эсвэл сэтгэгдэл оруулна уу.")
        return attrs

    def create(self, validated_data):
        return Review.objects.create(author=self.context["request"].user, **validated_data)


class ReviewReportSerializer(serializers.ModelSerializer):
    class Meta:
        model = ReviewReport
        fields = ("reason", "note")
