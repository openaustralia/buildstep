import sqlite3

import lxml.html

root = lxml.html.fromstring("<div><h1>hello from python</h1></div>")
name = root.cssselect("h1")[0].text

with sqlite3.connect("data.sqlite") as db:
    db.execute("create table data (name text)")
    db.execute("insert into data values (?)", [name])
