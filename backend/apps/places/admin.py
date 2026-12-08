from django.contrib import admin
from django.utils.html import format_html

from .models import Amenity, Category, Cuisine, OpeningHour, Place, PlacePhoto


@admin.register(Category)
class CategoryAdmin(admin.ModelAdmin):
    list_display = ("name", "name_en", "order", "is_active", "place_count")
    list_editable = ("order", "is_active")
    search_fields = ("name", "name_en")
    prepopulated_fields = {"slug": ("name",)}

    @admin.display(description="Газрын тоо")
    def place_count(self, obj):
        return obj.places.count()


@admin.register(Cuisine)
class CuisineAdmin(admin.ModelAdmin):
    list_display = ("name", "emoji")
    search_fields = ("name",)
    prepopulated_fields = {"slug": ("name",)}


@admin.register(Amenity)
class AmenityAdmin(admin.ModelAdmin):
    list_display = ("name", "icon", "is_date_friendly")
    list_filter = ("is_date_friendly",)
    search_fields = ("name",)
    prepopulated_fields = {"slug": ("name",)}


class OpeningHourInline(admin.TabularInline):
    model = OpeningHour
    extra = 0
    max_num = 7


class PlacePhotoInline(admin.TabularInline):
    model = PlacePhoto
    extra = 1
    fields = ("image", "preview", "caption", "is_cover", "order")
    readonly_fields = ("preview",)

    @admin.display(description="Урьдчилан харах")
    def preview(self, obj):
        if obj.image:
            return format_html(
                '<img src="{}" style="height:60px;border-radius:6px">', obj.image.url
            )
        return "—"


@admin.register(Place)
class PlaceAdmin(admin.ModelAdmin):
    inlines = [PlacePhotoInline, OpeningHourInline]
    list_display = (
        "name",
        "category",
        "district",
        "price_level",
        "rating_avg",
        "rating_count",
        "ranking_score",
        "status",
        "is_featured",
    )
    list_filter = (
        "status",
        "category",
        "price_level",
        "city",
        "district",
        "is_featured",
        "is_verified",
    )
    search_fields = ("name", "name_en", "address", "description")
    prepopulated_fields = {"slug": ("name",)}
    autocomplete_fields = ("owner", "submitted_by")
    filter_horizontal = ("cuisines", "amenities")
    readonly_fields = (
        "uuid",
        "rating_avg",
        "rating_count",
        "ranking_score",
        "favorite_count",
        "view_count",
        "created_at",
        "updated_at",
    )
    list_select_related = ("category",)
    actions = ["publish_places", "recompute_scores"]

    fieldsets = (
        (
            "Үндсэн",
            {"fields": ("name", "name_en", "slug", "category", "short_description", "description")},
        ),
        ("Байршил", {"fields": ("address", "district", "city", "latitude", "longitude")}),
        ("Холбоо барих", {"fields": ("phone", "website", "facebook", "instagram", "email")}),
        (
            "Шинж чанар",
            {
                "fields": (
                    "price_level",
                    "average_check",
                    "capacity",
                    "cuisines",
                    "amenities",
                    "accepts_reservation",
                    "has_delivery",
                )
            },
        ),
        ("Төлөв", {"fields": ("status", "is_featured", "is_verified", "owner", "submitted_by")}),
        (
            "Статистик",
            {
                "fields": (
                    "rating_avg",
                    "rating_count",
                    "ranking_score",
                    "favorite_count",
                    "view_count",
                ),
                "classes": ("collapse",),
            },
        ),
        (
            "Систем",
            {
                "fields": ("uuid", "created_at", "updated_at", "deleted_at"),
                "classes": ("collapse",),
            },
        ),
    )

    @admin.action(description="Сонгосон газруудыг нийтлэх")
    def publish_places(self, request, queryset):
        updated = queryset.update(status=Place.Status.PUBLISHED)
        self.message_user(request, f"{updated} газар нийтлэгдлээ.")

    @admin.action(description="Рэнкийн оноог дахин бодох")
    def recompute_scores(self, request, queryset):
        from apps.ranking.services import recompute_place_score

        for place in queryset:
            recompute_place_score(place)
        self.message_user(request, f"{queryset.count()} газрын оноо шинэчлэгдлээ.")


@admin.register(PlacePhoto)
class PlacePhotoAdmin(admin.ModelAdmin):
    list_display = ("place", "caption", "is_cover", "order", "created_at")
    list_filter = ("is_cover",)
    search_fields = ("place__name", "caption")
