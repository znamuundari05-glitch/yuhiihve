from django.contrib import admin
from django.contrib.auth.admin import UserAdmin as BaseUserAdmin

from .models import User, UserProfile


class ProfileInline(admin.StackedInline):
    model = UserProfile
    can_delete = False
    extra = 0


@admin.register(User)
class UserAdmin(BaseUserAdmin):
    inlines = [ProfileInline]
    list_display = (
        "email",
        "display_name",
        "is_verified",
        "is_business",
        "is_staff",
        "date_joined",
    )
    list_filter = ("is_staff", "is_superuser", "is_active", "is_verified", "is_business")
    search_fields = ("email", "display_name", "phone")
    ordering = ("-date_joined",)
    readonly_fields = ("uuid", "last_login", "date_joined")

    fieldsets = (
        (None, {"fields": ("email", "password", "uuid")}),
        (
            "Хувийн мэдээлэл",
            {"fields": ("display_name", "first_name", "last_name", "phone", "avatar", "bio")},
        ),
        (
            "Эрх",
            {
                "fields": (
                    "is_active",
                    "is_verified",
                    "is_business",
                    "is_staff",
                    "is_superuser",
                    "groups",
                    "user_permissions",
                )
            },
        ),
        ("Огноо", {"fields": ("last_login", "date_joined")}),
    )
    add_fieldsets = ((None, {"classes": ("wide",), "fields": ("email", "password1", "password2")}),)
