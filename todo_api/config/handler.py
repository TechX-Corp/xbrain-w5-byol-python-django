import os

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings")

from mangum import Mangum  # noqa: E402
from config.asgi import application  # noqa: E402

handler = Mangum(application, lifespan="off")
