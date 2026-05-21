// Query 1. Thriller movies with average rating above 4.0.
MATCH (:Genre {name: 'Thriller'})<-[:HAS_GENRE]-(m:Movie)<-[r:RATED]-(:User)
WITH m, avg(r.rating) AS avgRating, count(r) AS ratingCount
WHERE avgRating > 4.0 AND ratingCount >= 50
RETURN m.movieId AS movieId, m.fullTitle AS title, round(avgRating * 100) / 100.0 AS avgRating, ratingCount
ORDER BY avgRating DESC, ratingCount DESC
LIMIT 10;

// Query 2. Users who gave rating 5 to more than 50 movies.
MATCH (u:User)-[r:RATED]->(:Movie)
WHERE r.rating = 5
WITH u, count(r) AS fiveStarCount
WHERE fiveStarCount > 50
RETURN u.userId AS userId, u.gender AS gender, u.age AS age, u.occupation AS occupation, fiveStarCount
ORDER BY fiveStarCount DESC
LIMIT 10;

// Query 3. Movies both users 1 and 2 rated highly.
MATCH (u1:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User {userId: 2})
WHERE r1.rating >= 4 AND r2.rating >= 4
RETURN m.movieId AS movieId, m.fullTitle AS title, r1.rating AS user1Rating, r2.rating AS user2Rating
ORDER BY title
LIMIT 10;

// Query 4. Genres with stable high ratings.
MATCH (g:Genre)<-[:HAS_GENRE]-(:Movie)<-[r:RATED]-(:User)
WITH g, avg(r.rating) AS avgRating, count(r) AS ratingCount
WHERE ratingCount >= 10000
RETURN g.name AS genre, round(avgRating * 100) / 100.0 AS avgRating, ratingCount
ORDER BY avgRating DESC, ratingCount DESC;

// Query 5. Collaborative filtering recommendation for user 1.
MATCH (target:User {userId: 1})-[targetRating:RATED]->(liked:Movie)
WHERE targetRating.rating >= 4
MATCH (similar:User)-[similarRating:RATED]->(liked)
WHERE similar <> target AND similarRating.rating >= 4
WITH target, similar, count(DISTINCT liked) AS overlap
WHERE overlap >= 3
MATCH (similar)-[candidateRating:RATED]->(candidate:Movie)
WHERE candidateRating.rating >= 4 AND NOT (target)-[:RATED]->(candidate)
WITH candidate,
     count(DISTINCT similar) AS supporters,
     avg(candidateRating.rating) AS avgRating,
     sum(overlap) AS tasteScore
WHERE supporters >= 5
RETURN candidate.movieId AS movieId,
       candidate.fullTitle AS title,
       supporters,
       round(avgRating * 100) / 100.0 AS avgRating,
       tasteScore
ORDER BY supporters DESC, avgRating DESC, tasteScore DESC
LIMIT 10;

// Query 6. Shortest chain between two users through commonly rated movies.
MATCH (u1:User {userId: 1}), (u2:User {userId: 2})
MATCH p = shortestPath((u1)-[:RATED*..6]-(u2))
RETURN length(p) AS pathLength,
       [n IN nodes(p) |
          CASE
            WHEN n:User THEN 'User ' + toString(n.userId)
            WHEN n:Movie THEN n.fullTitle
            ELSE labels(n)[0]
          END
       ] AS path
LIMIT 1;
