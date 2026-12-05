import sqlite3
from pathlib import Path

sql = (Path(__file__).parents[1] / 'db/migrations/0001_customer_preferences.sql').read_text()
c = sqlite3.connect(':memory:')
c.executescript(sql)
c.executescript(sql)  # additive and repeatable
c.execute('INSERT INTO customer_preferences (id,clerk_user_id,movie,country,city) VALUES (?,?,?,?,?)', ('pref1','alice','Movie','India','Hyderabad'))
c.execute('UPDATE customer_preferences SET movie=? WHERE id=? AND clerk_user_id=?', ('tampered','pref1','bob'))
assert c.execute('SELECT changes()').fetchone()[0] == 0
c.execute('DELETE FROM customer_preferences WHERE id=? AND clerk_user_id=?', ('pref1','bob'))
assert c.execute('SELECT changes()').fetchone()[0] == 0
assert c.execute('SELECT movie FROM customer_preferences WHERE clerk_user_id=?', ('alice',)).fetchone()[0] == 'Movie'
try:
    c.execute('INSERT INTO customer_preferences (id,clerk_user_id,movie,country,city,radius_km) VALUES (?,?,?,?,?,?)', ('bad','alice','Movie','India','Hyderabad',0))
except sqlite3.IntegrityError:
    pass
else:
    raise AssertionError('invalid radius accepted')
print('D1 schema/owner-scope SQL checks passed (SQLite; not live D1).')
