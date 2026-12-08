from django.contrib import admin

from .models import RankingSnapshot, TrendingPlace


@admin.register(RankingSnapshot)
class RankingSnapshotAdmin(admin.ModelAdmin):
    list_display = ("place", "category", "position", "score", "captured_on")
    list_filter = ("category", "captured_on")
    search_fields = ("place__name",)
    date_hierarchy = "captured_on"


@admin.register(TrendingPlace)
class TrendingPlaceAdmin(admin.ModelAdmin):
    list_display = ("place", "trend_score", "recent_views", "recent_reviews", "computed_for")
    search_fields = ("place__name",)
