from django.urls import include, path
from django.http import HttpResponse, JsonResponse
from django.views.generic import TemplateView


def healthz(_request):
    return JsonResponse({"ok": True})


def favicon(_request):
    return HttpResponse(status=204)


urlpatterns = [
    path("", TemplateView.as_view(template_name="todos/index.html")),
    path("favicon.ico", favicon),
    path("healthz", healthz),
    path("api/", include("todos.urls")),
]
