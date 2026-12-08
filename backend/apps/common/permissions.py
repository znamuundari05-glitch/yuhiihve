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
