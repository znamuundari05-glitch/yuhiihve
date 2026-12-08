from django.contrib import admin

from .models import Collection, CollectionItem, Favorite


@admin.register(Favorite)
class FavoriteAdmin(admin.ModelAdmin):
    list_display = ("user", "place", "created_at")
    search_fields = ("user__email", "place__name")
    list_select_related = ("user", "place")


class CollectionItemInline(admin.TabularInline):
    model = CollectionItem
    extra = 0
    autocomplete_fields = ("place",)


@admin.register(Collection)
class CollectionAdmin(admin.ModelAdmin):
    inlines = [CollectionItemInline]
    list_display = ("name", "owner", "is_public", "place_count", "created_at")
    list_filter = ("is_public",)
    search_fields = ("name", "owner__email")
