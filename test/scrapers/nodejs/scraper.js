const cheerio = require("cheerio");
const sqlite3 = require("sqlite3");

const name = cheerio.load("<h1>hello from nodejs</h1>")("h1").text();
const db = new sqlite3.Database("data.sqlite");
db.serialize(() => {
  db.run("CREATE TABLE data (name TEXT)");
  db.run("INSERT INTO data VALUES (?)", name);
});
db.close();
