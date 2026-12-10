from rest_framework import permissions


class IsOwnerOrReadOnly(permissions.BasePermission):
    """Зөвхөн эзэмшигч нь засах/устгах эрхтэй."""

    message = "Зөвхөн өөрийн бичлэгийг засах боломжтой."

    def has_object_permission(self, request, view, obj):
        if request.method in permissions.SAFE_METHODS:
            return True
        owner = getattr(obj, "user", None) or getattr(obj, "author", None)
        return owner == request.user


class IsStaffOrReadOnly(permissions.BasePermission):
    """Газрын мэдээллийг зөвхөн админ/модератор өөрчилнө."""

    message = "Энэ үйлдлийг зөвхөн админ хийнэ."

    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return bool(request.user and request.user.is_staff)


class IsPlaceEditorOrReadOnly(permissions.BasePermission):
    """Газрыг админ, эсвэл түүнийг нэмсэн/эзэмшдэг хэрэглэгч засна.

    Хэрэглэгч өөрийн нэмсэн газраа засах, устгах боломжтой байх ёстой —
    буруу бичсэн нэр, хаягаа залруулахын тулд админ хүлээх шаардлагагүй.
    Бусдын нэмсэн газрыг зөвхөн админ өөрчилнө.
    """

    message = "Зөвхөн өөрийн нэмсэн газрыг засах боломжтой."

    def has_permission(self, request, view):
        if request.method in permissions.SAFE_METHODS:
            return True
        return bool(request.user and request.user.is_authenticated)

    def has_object_permission(self, request, view, obj):
        if request.method in permissions.SAFE_METHODS:
            return True
        user = request.user
        if not user or not user.is_authenticated:
            return False
        if user.is_staff:
            return True
        return obj.submitted_by_id == user.id or obj.owner_id == user.id
