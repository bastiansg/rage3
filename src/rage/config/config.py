from pydantic import StrictInt, StrictStr
from pydantic_settings import BaseSettings


class Config(BaseSettings):
    redis_host: StrictStr = "rage-redis"
    redis_port: StrictInt = 6379
    redis_db: StrictInt = 0

    falkordb_host: StrictStr = "rage-falkordb"
    falkordb_port: StrictInt = 6379


config = Config()
