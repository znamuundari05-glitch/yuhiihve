from django.db import IntegrityError
from django.db.models import F
from drf_spectacular.utils import extend_schema
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated, IsAuthenticatedOrReadOnly
from rest_framework.response import Response

from apps.common.permissions import IsOwnerOrReadOnly

from ..models import Review, ReviewReport, ReviewVote
from .serializers import (
    ReviewPhotoSerializer,
    ReviewReportSerializer,
    ReviewSerializer,
    ReviewWriteSerializer,
)


@extend_schema(tags=["reviews"])
class ReviewViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticatedOrReadOnly, IsOwnerOrReadOnly]
    lookup_field = "uuid"
    filterset_fields = ("rating",)
    ordering_fields = ("created_at", "rating", "helpful_count")
    ordering = ("-created_at",)

    def get_queryset(self):
        qs = Review.objects.visible().select_related("author", "place").prefetch_related("photos")
        place_slug = self.request.query_params.get("place")
        if place_slug:
            qs = qs.filter(place__slug=place_slug)
        author = self.request.query_params.get("author")
        if author:
            qs = qs.filter(author__uuid=author)
        return qs

    def get_serializer_class(self):
        if self.action in ("create", "update", "partial_update"):
            return ReviewWriteSerializer
        return ReviewSerializer

    def create(self, request, *args, **kwargs):
        write = self.get_serializer(data=request.data)
        write.is_valid(raise_exception=True)
        try:
            review = write.save()
        except IntegrityError:
            return Response(
                {"detail": "Та энэ газарт аль хэдийн үнэлгээ өгсөн байна."},
                status=status.HTTP_409_CONFLICT,
            )
        out = ReviewSerializer(review, context=self.get_serializer_context())
        return Response(out.data, status=status.HTTP_201_CREATED)

    @action(detail=True, methods=["post", "delete"], permission_classes=[IsAuthenticated])
    def helpful(self, request, uuid=None):
        """Үнэлгээг \"хэрэгтэй\" гэж тэмдэглэх / буцаах."""
        review = self.get_object()
        if request.method == "POST":
            _, created = ReviewVote.objects.get_or_create(review=review, user=request.user)
            if created:
                Review.objects.filter(pk=review.pk).update(helpful_count=F("helpful_count") + 1)
        else:
            deleted, _ = ReviewVote.objects.filter(review=review, user=request.user).delete()
            if deleted:
                Review.objects.filter(pk=review.pk).update(helpful_count=F("helpful_count") - 1)

        review.refresh_from_db(fields=["helpful_count"])
        return Response({"helpful_count": review.helpful_count})

    @action(detail=True, methods=["post"], permission_classes=[IsAuthenticated])
    def report(self, request, uuid=None):
        """Зохисгүй сэтгэгдлийг мэдээлэх."""
        review = self.get_object()
        serializer = ReviewReportSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        _, created = ReviewReport.objects.get_or_create(
            review=review, reporter=request.user, defaults=serializer.validated_data
        )
        if not created:
            return Response({"detail": "Та аль хэдийн мэдээлсэн байна."}, status=status.HTTP_200_OK)
        return Response(
            {"detail": "Мэдээлсэнд баярлалаа. Бид хянана."}, status=status.HTTP_201_CREATED
        )

    @action(detail=True, methods=["post"], permission_classes=[IsAuthenticated])
    def photos(self, request, uuid=None):
        review = self.get_object()
        if review.author != request.user:
            return Response(
                {"detail": "Зөвхөн зохиогч зураг нэмнэ."}, status=status.HTTP_403_FORBIDDEN
            )
        serializer = ReviewPhotoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save(review=review)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    @action(detail=False, methods=["get"], permission_classes=[IsAuthenticated])
    def mine(self, request):
        """Миний бичсэн үнэлгээнүүд."""
        qs = Review.objects.visible().filter(author=request.user).select_related("place")
        page = self.paginate_queryset(qs)
        serializer = ReviewSerializer(page, many=True, context=self.get_serializer_context())
        return self.get_paginated_response(serializer.data)
