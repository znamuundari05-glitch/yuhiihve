from rest_framework.routers import DefaultRouter

from .views import CollectionViewSet, FavoriteViewSet

app_name = "favorites"

router = DefaultRouter()
router.register("collections", CollectionViewSet, basename="collection")
router.register("", FavoriteViewSet, basename="favorite")

urlpatterns = router.urls
