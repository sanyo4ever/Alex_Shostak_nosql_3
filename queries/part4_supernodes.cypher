// Nodes with the highest total degree.
MATCH (n)
WITH n, count { (n)--() } AS degree
RETURN labels(n) AS labels,
       coalesce(n.fullTitle, n.name, 'User ' + toString(n.userId)) AS node,
       degree
ORDER BY degree DESC
LIMIT 20;

// Genre nodes as potential supernodes.
MATCH (g:Genre)<-[:HAS_GENRE]-(m:Movie)
RETURN g.name AS genre, count(m) AS movieCount
ORDER BY movieCount DESC;

// Movie supernodes: many incoming ratings.
MATCH (m:Movie)<-[r:RATED]-(:User)
WITH m, count(r) AS ratingCount, avg(r.rating) AS avgRating
RETURN m.movieId AS movieId,
       m.fullTitle AS title,
       ratingCount,
       round(avgRating * 100) / 100.0 AS avgRating
ORDER BY ratingCount DESC
LIMIT 20;

// User supernodes: unusually many outgoing ratings.
MATCH (u:User)-[r:RATED]->(:Movie)
RETURN u.userId AS userId, count(r) AS ratingCount
ORDER BY ratingCount DESC
LIMIT 20;
