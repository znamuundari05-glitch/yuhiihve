import django_filters as filters

from ..models import Place


class PlaceFilter(filters.FilterSet):
    """Жагсаалтын шүүлтүүрүүд — Flutter талын шүүх самбартай тохирно."""

    category = filters.CharFilter(field_name="category__slug", lookup_expr="iexact")
    cuisine = filters.CharFilter(method="filter_cuisine")
    amenity = filters.CharFilter(method="filter_amenity")
    district = filters.CharFilter(field_name="district", lookup_expr="icontains")
    city = filters.CharFilter(field_name="city", lookup_expr="iexact")

    price_min = filters.NumberFilter(field_name="price_level", lookup_expr="gte")
    price_max = filters.NumberFilter(field_name="price_level", lookup_expr="lte")
    check_max = filters.NumberFilter(field_name="average_check", lookup_expr="lte")

    rating_min = filters.NumberFilter(field_name="rating_avg", lookup_expr="gte")
    featured = filters.BooleanFilter(field_name="is_featured")
    verified = filters.BooleanFilter(field_name="is_verified")
    reservation = filters.BooleanFilter(field_name="accepts_reservation")
    delivery = filters.BooleanFilter(field_name="has_delivery")

    open_now = filters.BooleanFilter(method="filter_open_now")
    date_spot = filters.BooleanFilter(method="filter_date_spot")

    class Meta:
        model = Place
        fields = ["category", "district", "city", "price_level"]

    def filter_cuisine(self, queryset, name, value):
        """Таслалаар тусгаарласан олон төрөл: ?cuisine=mongol,korean"""
        slugs = [s.strip() for s in value.split(",") if s.strip()]
        return queryset.filter(cuisines__slug__in=slugs).distinct()

    def filter_amenity(self, queryset, name, value):
        slugs = [s.strip() for s in value.split(",") if s.strip()]
        for slug in slugs:  # бүгдийг нь хангасан газрууд (AND)
            queryset = queryset.filter(amenities__slug=slug)
        return queryset.distinct()

    def filter_open_now(self, queryset, name, value):
        if not value:
            return queryset
        from django.utils import timezone

        now = timezone.localtime()
        return queryset.filter(
            opening_hours__weekday=now.weekday(),
            opening_hours__is_closed=False,
            opening_hours__opens_at__lte=now.time(),
            opening_hours__closes_at__gte=now.time(),
        ).distinct()

    def filter_date_spot(self, queryset, name, value):
        """Болзоонд тохиромжтой газрууд."""
        if not value:
            return queryset
        return queryset.filter(amenities__is_date_friendly=True).distinct()
