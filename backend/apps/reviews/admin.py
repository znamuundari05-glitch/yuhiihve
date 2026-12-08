from django.contrib import admin

from .models import Review, ReviewPhoto, ReviewReport, ReviewVote


class ReviewPhotoInline(admin.TabularInline):
    model = ReviewPhoto
    extra = 0


@admin.register(Review)
class ReviewAdmin(admin.ModelAdmin):
    inlines = [ReviewPhotoInline]
    list_display = (
        "place",
        "author",
        "rating",
        "title",
        "helpful_count",
        "is_hidden",
        "created_at",
    )
    list_filter = ("rating", "is_hidden", "created_at")
    search_fields = ("place__name", "author__email", "title", "body")
    list_select_related = ("place", "author")
    readonly_fields = ("uuid", "helpful_count", "created_at", "updated_at")
    actions = ["hide_reviews", "unhide_reviews"]

    @admin.action(description="Сонгосон үнэлгээг нуух")
    def hide_reviews(self, request, queryset):
        queryset.update(is_hidden=True)

    @admin.action(description="Нуусныг буцаах")
    def unhide_reviews(self, request, queryset):
        queryset.update(is_hidden=False)


@admin.register(ReviewReport)
class ReviewReportAdmin(admin.ModelAdmin):
    list_display = ("review", "reporter", "reason", "is_resolved", "created_at")
    list_filter = ("reason", "is_resolved")
    search_fields = ("review__place__name", "reporter__email")


admin.site.register(ReviewVote)
