// 5.1 PageRank on a movie co-rating graph.
MATCH ()-[co:CO_RATED]-() DELETE co;

MATCH (m1:Movie)<-[r1:RATED]-(u:User)-[r2:RATED]->(m2:Movie)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND id(m1) < id(m2)
WITH m1, m2, count(u) AS weight
WHERE size([(m1)<-[:RATED]-() | 1]) > 20
  AND size([(m2)<-[:RATED]-() | 1]) > 20
WITH m1, m2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (m1)-[co:CO_RATED]-(m2)
SET co.weight = weight;

CALL gds.graph.project(
  'movieGraph',
  'Movie',
  {CO_RATED: {orientation: 'UNDIRECTED', properties: 'weight'}}
)
YIELD graphName, nodeCount, relationshipCount
RETURN graphName, nodeCount, relationshipCount;

CALL gds.pageRank.stream(
  'movieGraph',
  {relationshipWeightProperty: 'weight', maxIterations: 20, dampingFactor: 0.85}
)
YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS movie, score
RETURN movie.movieId AS movieId,
       movie.fullTitle AS title,
       round(score * 10000) / 10000.0 AS pageRank
ORDER BY score DESC
LIMIT 10;

CALL gds.graph.drop('movieGraph') YIELD graphName RETURN graphName;
MATCH ()-[co:CO_RATED]-() DELETE co;

// 5.2 Louvain communities on a user similarity graph.
MATCH ()-[sim:SIMILAR]-() DELETE sim;

MATCH (m:Movie)<-[r:RATED]-()
WHERE r.rating = 5
WITH m, count(r) AS fiveStarCount
WHERE fiveStarCount >= 20 AND fiveStarCount <= 300
MATCH (u1:User)-[r1:RATED]->(m)<-[r2:RATED]-(u2:User)
WHERE r1.rating = 5 AND r2.rating = 5 AND id(u1) < id(u2)
WITH u1, u2, count(m) AS weight
WHERE weight >= 2
WITH u1, u2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (u1)-[sim:SIMILAR]-(u2)
SET sim.weight = weight,
    sim.distance = 1.0 / weight;

CALL gds.graph.project(
  'userSimilarity',
  'User',
  {SIMILAR: {orientation: 'UNDIRECTED', properties: 'weight'}}
)
YIELD graphName, nodeCount, relationshipCount
RETURN graphName, nodeCount, relationshipCount;

CALL gds.louvain.write(
  'userSimilarity',
  {relationshipWeightProperty: 'weight', writeProperty: 'communityId'}
)
YIELD communityCount, modularity, ranLevels
RETURN communityCount, round(modularity * 10000) / 10000.0 AS modularity, ranLevels;

MATCH (u:User)
WHERE u.communityId IS NOT NULL
WITH u.communityId AS communityId, count(*) AS size
RETURN communityId, size
ORDER BY size DESC
LIMIT 10;

MATCH (u:User)
WHERE u.communityId IS NOT NULL
WITH u.communityId AS communityId, count(*) AS communitySize
ORDER BY communitySize DESC
LIMIT 10
WITH collect({id: communityId, size: communitySize}) AS topCommunities
UNWIND topCommunities AS c
MATCH (u:User)-[r:RATED]->(:Movie)-[:HAS_GENRE]->(g:Genre)
WHERE u.communityId = c.id AND r.rating >= 4
WITH c.id AS communityId, c.size AS communitySize, g.name AS genre, count(*) AS cnt
ORDER BY communitySize DESC, communityId, cnt DESC
WITH communityId, communitySize, collect({genre: genre, count: cnt})[0..3] AS topGenres
RETURN communityId, communitySize, topGenres
ORDER BY communitySize DESC;

CALL gds.graph.drop('userSimilarity') YIELD graphName RETURN graphName;
MATCH (u:User) REMOVE u.communityId;
MATCH ()-[sim:SIMILAR]-() DELETE sim;

// 5.3 Dijkstra shortest paths on the user similarity graph.
MATCH ()-[sim:SIMILAR]-() DELETE sim;

MATCH (m:Movie)<-[r:RATED]-()
WHERE r.rating = 5
WITH m, count(r) AS fiveStarCount
WHERE fiveStarCount >= 20 AND fiveStarCount <= 300
MATCH (u1:User)-[r1:RATED]->(m)<-[r2:RATED]-(u2:User)
WHERE r1.rating = 5 AND r2.rating = 5 AND id(u1) < id(u2)
WITH u1, u2, count(m) AS weight
WHERE weight >= 2
WITH u1, u2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (u1)-[sim:SIMILAR]-(u2)
SET sim.weight = weight,
    sim.distance = 1.0 / weight;

CALL gds.graph.project(
  'userGraph',
  'User',
  {SIMILAR: {orientation: 'UNDIRECTED', properties: 'distance'}}
)
YIELD graphName, nodeCount, relationshipCount
RETURN graphName, nodeCount, relationshipCount;

MATCH (mid:User)-[:SIMILAR]-()
WITH mid, count(*) AS degree
WHERE degree >= 2 AND degree <= 20
WITH mid, degree
ORDER BY degree DESC
LIMIT 20
MATCH (source:User)-[:SIMILAR]-(mid)-[:SIMILAR]-(target:User)
WHERE id(source) < id(target)
  AND NOT (source)-[:SIMILAR]-(target)
WITH DISTINCT source, target
ORDER BY source.userId, target.userId
LIMIT 3
CALL gds.shortestPath.dijkstra.stream(
  'userGraph',
  {
    sourceNode: source,
    targetNode: target,
    relationshipWeightProperty: 'distance'
  }
)
YIELD totalCost, nodeIds
WITH collect({
  sourceUser: source.userId,
  targetUser: target.userId,
  hops: size(nodeIds) - 1,
  intermediateUsers: size(nodeIds) - 2,
  distance: round(totalCost * 10000) / 10000.0,
  userPath: [nodeId IN nodeIds | gds.util.asNode(nodeId).userId]
}) AS rows
WITH rows, round((reduce(total = 0.0, row IN rows | total + row.hops) / size(rows)) * 100) / 100.0 AS avgHops
UNWIND rows AS row
RETURN row.sourceUser AS sourceUser,
       row.targetUser AS targetUser,
       row.hops AS hops,
       row.intermediateUsers AS intermediateUsers,
       row.distance AS distance,
       row.userPath AS userPath,
       avgHops
ORDER BY sourceUser, targetUser;

CALL gds.graph.drop('userGraph') YIELD graphName RETURN graphName;
MATCH ()-[sim:SIMILAR]-() DELETE sim;
