// Part 2. Constraints, indexes, nodes, and relationships.
// The destructive first lines make the script repeatable for local verification.

MATCH ()-[r]->() DELETE r;
MATCH (n) DELETE n;

CREATE CONSTRAINT user_id IF NOT EXISTS FOR (u:User) REQUIRE u.userId IS UNIQUE;
CREATE CONSTRAINT movie_id IF NOT EXISTS FOR (m:Movie) REQUIRE m.movieId IS UNIQUE;
CREATE CONSTRAINT genre_name IF NOT EXISTS FOR (g:Genre) REQUIRE g.name IS UNIQUE;
CREATE INDEX movie_year IF NOT EXISTS FOR (m:Movie) ON (m.year);
CREATE INDEX user_age IF NOT EXISTS FOR (u:User) ON (u.age);
CREATE INDEX user_occupation IF NOT EXISTS FOR (u:User) ON (u.occupation);

LOAD CSV WITH HEADERS FROM 'file:///users.csv' AS row
MERGE (u:User {userId: toInteger(row.userId)})
SET u.gender = row.gender,
    u.age = toInteger(row.age),
    u.occupation = toInteger(row.occupation);

LOAD CSV WITH HEADERS FROM 'file:///movies.csv' AS row
WITH row,
     trim(row.title) AS fullTitle,
     toInteger(substring(row.title, size(row.title) - 5, 4)) AS releaseYear
MERGE (m:Movie {movieId: toInteger(row.movieId)})
SET m.fullTitle = fullTitle,
    m.title = trim(substring(fullTitle, 0, size(fullTitle) - 7)),
    m.year = releaseYear
WITH m, split(row.genres, '|') AS genres
UNWIND genres AS genreName
MERGE (g:Genre {name: genreName})
MERGE (m)-[:HAS_GENRE]->(g);

CALL apoc.periodic.iterate(
  "LOAD CSV WITH HEADERS FROM 'file:///ratings.csv' AS row RETURN row",
  "MATCH (u:User {userId: toInteger(row.userId)})
   MATCH (m:Movie {movieId: toInteger(row.movieId)})
   MERGE (u)-[r:RATED]->(m)
   SET r.rating = toInteger(row.rating),
       r.timestamp = toInteger(row.timestamp)",
  {batchSize: 10000, parallel: false}
)
YIELD batches, total, timeTaken, failedOperations, errorMessages
RETURN batches, total, timeTaken, failedOperations, errorMessages;

MATCH (u:User) RETURN count(u) AS users;
MATCH (m:Movie) RETURN count(m) AS movies;
MATCH (g:Genre) RETURN count(g) AS genres;
MATCH ()-[r:RATED]->() RETURN count(r) AS ratings;
MATCH (:Movie)-[r:HAS_GENRE]->(:Genre) RETURN count(r) AS movieGenreEdges;
