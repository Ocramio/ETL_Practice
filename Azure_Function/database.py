from sqlalchemy import create_engine
from secret import get_secret

class Database:

    def __init__(self, database):
        self.database = database
        self.user = get_secret("PostgreeUser")
        self.password = get_secret("PostgreePassword")
        self.localhost = get_secret("PostgreeLocalhost")
        self.engine = create_engine(
            f"postgresql+psycopg2://{self.user}:{self.password}@localhost:{self.localhost}/{self.database}"
        )

    def set_connection(self):
        connection = self.engine.connect()
        return connection