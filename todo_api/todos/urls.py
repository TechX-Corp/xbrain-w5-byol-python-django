from django.urls import path

from .views import TodoDetail, TodoListCreate

urlpatterns = [
    path("todos/", TodoListCreate.as_view()),
    path("todos/<str:pk>/", TodoDetail.as_view()),
]
