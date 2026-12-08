"""
Газарзүйн туслах функцууд.

PostGIS суулгахгүйгээр ажиллана: Haversine томьёог SQL-д бичиж,
эхлээд lat/lng индексээр дөрвөлжин хайрцаг (bounding box) шүүж хурдасгана.
Хожим PostGIS руу шилжихэд зөвхөн энэ файлыг солино.
"""

import math

from django.db.models import FloatField
from django.db.models.expressions import RawSQL

EARTH_RADIUS_KM = 6371.0

# Улаанбаатар хотын төв (Сүхбаатарын талбай)
ULAANBAATAR_CENTER = (47.9188, 106.9176)

# RawSQL-д баганын нэрийг шууд тавьдаг тул зөвшөөрөгдсөн нэрсийг хатуу хязгаарлав
_ALLOWED_COLUMNS = {"latitude", "longitude"}


def bounding_box(lat: float, lng: float, radius_km: float):
    """Өгөгдсөн цэгээс radius_km доторх ойролцоо дөрвөлжин хүрээ."""
    lat_delta = radius_km / 111.045
    cos_lat = math.cos(math.radians(lat))
    lng_delta = radius_km / (111.045 * cos_lat) if abs(cos_lat) > 1e-9 else 180.0
    return lat - lat_delta, lat + lat_delta, lng - lng_delta, lng + lng_delta


def haversine_km(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    """Хоёр цэгийн хоорондох зай (км)."""
    p1, p2 = math.radians(lat1), math.radians(lat2)
    d_phi = math.radians(lat2 - lat1)
    d_lambda = math.radians(lng2 - lng1)
    a = math.sin(d_phi / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(d_lambda / 2) ** 2
    return 2 * EARTH_RADIUS_KM * math.asin(math.sqrt(a))


def annotate_distance(qs, lat: float, lng: float, lat_col="latitude", lng_col="longitude"):
    """queryset дээр `distance_km` тооцоолсон талбар нэмнэ."""
    if lat_col not in _ALLOWED_COLUMNS or lng_col not in _ALLOWED_COLUMNS:
        raise ValueError("Зөвшөөрөгдөөгүй баганын нэр")

    sql = (
        f"(2 * %s * ASIN(SQRT("
        f"POWER(SIN(RADIANS(%s - {lat_col}) / 2), 2) + "
        f"COS(RADIANS(%s)) * COS(RADIANS({lat_col})) * "
        f"POWER(SIN(RADIANS(%s - {lng_col}) / 2), 2)"
        f")))"
    )
    return qs.annotate(
        distance_km=RawSQL(sql, (EARTH_RADIUS_KM, lat, lat, lng), output_field=FloatField())
    )


def filter_nearby(
    qs, lat: float, lng: float, radius_km: float, lat_col="latitude", lng_col="longitude"
):
    """Эхлээд индекстэй хайрцгаар шүүж, дараа нь яг радиусаар шүүнэ."""
    min_lat, max_lat, min_lng, max_lng = bounding_box(lat, lng, radius_km)
    qs = qs.filter(
        **{
            f"{lat_col}__gte": min_lat,
            f"{lat_col}__lte": max_lat,
            f"{lng_col}__gte": min_lng,
            f"{lng_col}__lte": max_lng,
        }
    )
    return annotate_distance(qs, lat, lng, lat_col, lng_col).filter(distance_km__lte=radius_km)
