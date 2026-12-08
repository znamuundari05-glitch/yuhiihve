from django.contrib.auth.models import AbstractUser, BaseUserManager
from django.db import models
from django.utils.translation import gettext_lazy as _

from apps.common.models import TimeStampedModel, UUIDModel


class UserManager(BaseUserManager):
    """username-ийн оронд и-мэйлээр нэвтрэх."""

    use_in_migrations = True

    def _create_user(self, email, password, **extra):
        if not email:
            raise ValueError("И-мэйл заавал шаардлагатай")
        email = self.normalize_email(email)
        user = self.model(email=email, **extra)
        user.set_password(password)
        user.save(using=self._db)
        return user

    def create_user(self, email, password=None, **extra):
        extra.setdefault("is_staff", False)
        extra.setdefault("is_superuser", False)
        return self._create_user(email, password, **extra)

    def create_superuser(self, email, password=None, **extra):
        extra.setdefault("is_staff", True)
        extra.setdefault("is_superuser", True)
        extra.setdefault("is_active", True)
        if extra.get("is_staff") is not True:
            raise ValueError("Superuser нь is_staff=True байх ёстой")
        if extra.get("is_superuser") is not True:
            raise ValueError("Superuser нь is_superuser=True байх ёстой")
        return self._create_user(email, password, **extra)


class User(AbstractUser, UUIDModel):
    username = None
    email = models.EmailField(_("и-мэйл"), unique=True, db_index=True)
    display_name = models.CharField(_("харагдах нэр"), max_length=80, blank=True)
    phone = models.CharField(_("утас"), max_length=20, blank=True)
    avatar = models.ImageField(_("зураг"), upload_to="avatars/", blank=True, null=True)
    bio = models.TextField(_("танилцуулга"), max_length=500, blank=True)

    is_verified = models.BooleanField(_("баталгаажсан"), default=False)
    # Газрын эзэн/менежер эрх — өөрийн газрынхаа мэдээллийг засах
    is_business = models.BooleanField(_("бизнес хэрэглэгч"), default=False)

    USERNAME_FIELD = "email"
    REQUIRED_FIELDS = []

    objects = UserManager()

    class Meta:
        verbose_name = _("хэрэглэгч")
        verbose_name_plural = _("хэрэглэгчид")
        ordering = ["-date_joined"]

    def __str__(self):
        return self.display_name or self.email

    def save(self, *args, **kwargs):
        if not self.display_name:
            self.display_name = self.email.split("@")[0]
        super().save(*args, **kwargs)

    @property
    def review_count(self):
        return self.reviews.filter(deleted_at__isnull=True).count()


class UserProfile(TimeStampedModel):
    """Нэмэлт тохиргоо — хэрэглэгчийн загварыг хөнгөн байлгахын тулд тусад нь."""

    class PricePreference(models.TextChoices):
        CHEAP = "cheap", _("Хэмнэлттэй")
        MID = "mid", _("Дунд")
        PREMIUM = "premium", _("Тансаг")
        ANY = "any", _("Хамаагүй")

    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name="profile")
    favorite_cuisines = models.JSONField(default=list, blank=True)
    price_preference = models.CharField(
        max_length=10, choices=PricePreference.choices, default=PricePreference.ANY
    )
    home_district = models.CharField(_("дүүрэг"), max_length=60, blank=True)
    push_token = models.CharField(max_length=255, blank=True)
    notifications_enabled = models.BooleanField(default=True)

    class Meta:
        verbose_name = _("хэрэглэгчийн профайл")
        verbose_name_plural = _("хэрэглэгчийн профайлууд")

    def __str__(self):
        return f"{self.user} профайл"
