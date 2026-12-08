from rest_framework.routers import DefaultRouter

from .views import (
    AmenityViewSet,
    CategoryViewSet,
    CuisineViewSet,
    PlacePhotoViewSet,
    PlaceViewSet,
)

app_name = "places"

router = DefaultRouter()
router.register("categories", CategoryViewSet, basename="category")
router.register("cuisines", CuisineViewSet, basename="cuisine")
router.register("amenities", AmenityViewSet, basename="amenity")
router.register("photos", PlacePhotoViewSet, basename="place-photo")
router.register("", PlaceViewSet, basename="place")

urlpatterns = router.urls
