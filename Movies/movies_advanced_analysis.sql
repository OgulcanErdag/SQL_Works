-- WARM-UP – Basic Queries

-- Goal: Simple selections, filtering, and sorting operations on the movies table.
-- Practice SELECT, WHERE, ORDER BY, and GROUP BY basics, and detect duplicate movie titles.

SELECT id, title, year
FROM movies
ORDER BY year DESC, title;


SELECT title, year
FROM movies
WHERE year BETWEEN 1990 AND 1999
ORDER BY year, title;


SELECT title, COUNT(*) AS cnt
FROM movies
GROUP BY title
HAVING COUNT(*) > 1
ORDER BY cnt DESC, title;


SELECT title, COUNT(*) AS cnt
FROM movies
GROUP BY title
HAVING COUNT(*) > 1
ORDER BY cnt DESC, title;


-- RATINGS – Aggregation & Filtering

-- Goal: Work with aggregated data using COUNT, AVG, MIN, MAX, and HAVING.
-- Calculate statistics like total votes, average ratings by year or genre, and identify best-rated movies.

SELECT TOP 20 m.title, m.year, r.rating, r.votes
FROM ratings r
JOIN movies m ON m.id = r.movie_id
ORDER BY r.votes DESC, r.rating DESC;


SELECT TOP 20 m.title, m.year, r.rating, r.votes
FROM ratings r
JOIN movies m ON m.id = r.movie_id
WHERE r.votes >= 5000
ORDER BY r.rating DESC, r.votes DESC;

SELECT m.year, ROUND(AVG(r.rating), 2) AS avg_rating, COUNT(*) AS film_count
FROM ratings r
JOIN movies m ON m.id = r.movie_id
WHERE r.votes >= 50
GROUP BY m.year
HAVING COUNT(*) >= 5
ORDER BY m.year;


SELECT MIN(year) AS oldest_year, MAX(year) AS newest_year
FROM movies;


-- ACTORS – Filmography and Frequency

-- Goal: Analyze actors’ film appearances.
-- Count how many movies each actor starred in, calculate average ratings per actor, and filter by thresholds (e.g., actors with more than 5 movies).

SELECT m.title, m.year
FROM people p
JOIN stars s   ON s.person_id = p.id
JOIN movies m  ON m.id = s.movie_id
WHERE p.name = 'Tom Hanks'
ORDER BY m.year, m.title;


SELECT TOP 20 p.name, p.birth, COUNT(*) AS movie_count
FROM stars s
JOIN people p ON p.id = s.person_id
GROUP BY p.id, p.name, p.birth
ORDER BY movie_count DESC, p.name;


SELECT
  p.name,
  COUNT(*) AS film_count,
  ROUND(AVG(r.rating), 2) AS avg_rating
FROM stars s
JOIN people p   ON p.id = s.person_id
JOIN ratings r  ON r.movie_id = s.movie_id
WHERE r.votes >= 100
GROUP BY p.id
HAVING COUNT(*) >= 5
ORDER BY avg_rating DESC, film_count DESC
OFFSET 0 ROWS FETCH NEXT 30 ROWS ONLY;


-- DIRECTORS – Productivity and Quality

-- Goal: Evaluate directors’ performance over time.
-- Find directors’ filmographies, calculate average movie ratings, and identify the most productive years and best-performing directors.


SELECT m.title, m.year
FROM people p
JOIN directors d ON d.person_id = p.id
JOIN movies m    ON m.id = d.movie_id
WHERE p.name = 'Christopher Nolan'
ORDER BY m.year;


SELECT
  p.name AS director,
  COUNT(*) AS film_count,
  ROUND(AVG(r.rating), 2) AS avg_rating,
  SUM(r.votes) AS total_votes
FROM directors d
JOIN people p  ON p.id = d.person_id
JOIN ratings r ON r.movie_id = d.movie_id
WHERE r.votes >= 1000
GROUP BY p.id
HAVING COUNT(*) >= 3
ORDER BY avg_rating DESC, total_votes DESC
OFFSET 0 ROWS FETCH NEXT 25 ROWS ONLY;


SELECT p.name AS director, m.year, COUNT(*) AS film_count
FROM directors d
JOIN people p ON p.id = d.person_id
JOIN movies m ON m.id = d.movie_id
GROUP BY p.id, m.year
HAVING COUNT(*) >= 2
ORDER BY film_count DESC, m.year DESC, director
OFFSET 0 ROWS FETCH NEXT 30 ROWS ONLY;


-- COLLABORATIONS – “Who Works With Whom?”

-- Goal: Analyze actor-actor and actor-director collaborations.
-- Find pairs of actors frequently starring together and measure actor-director collaboration frequency (e.g., recurring partnerships like “Scorsese–DiCaprio”).


SELECT
  p1.name AS actor,
  p2.name AS co_star,
  COUNT(DISTINCT s1.movie_id) AS together_count
FROM stars s1
JOIN stars s2 ON s1.movie_id = s2.movie_id AND s1.person_id < s2.person_id
JOIN people p1 ON p1.id = s1.person_id
JOIN people p2 ON p2.id = s2.person_id
GROUP BY p1.id, p2.id
HAVING together_count >= 3
ORDER BY together_count DESC, actor, co_star
LIMIT 50;


SELECT
SELECT
  p_actor.name    AS actor,
  p_dir.name      AS director,
  COUNT(DISTINCT s.movie_id) AS film_count
FROM stars s
JOIN directors d     ON d.movie_id = s.movie_id
JOIN people p_actor  ON p_actor.id = s.person_id
JOIN people p_dir    ON p_dir.id = d.person_id
JOIN movies m        ON m.id = s.movie_id
GROUP BY p_actor.id, p_dir.id
HAVING COUNT(DISTINCT s.movie_id) >= 3
ORDER BY film_count DESC, actor, director
OFFSET 0 ROWS FETCH NEXT 50 ROWS ONLY;

-- SUBQUERIES & CTEs

-- Goal: Use subqueries and Common Table Expressions (CTEs) to create dynamic comparisons.
-- For example, find movies released in the same year as Inception or those with higher ratings than Avatar.


WITH inception_year AS (
  SELECT year FROM movies WHERE title = 'Inception' LIMIT 1
)
SELECT m.title, r.rating, r.votes
FROM movies m
JOIN ratings r ON r.movie_id = m.id
WHERE m.year = (SELECT year FROM inception_year)
  AND r.votes >= 1000
ORDER BY r.rating DESC, r.votes DESC
LIMIT 15;


WITH avatar_info AS (
  SELECT m.year AS y, r.rating AS r
  FROM movies m
  JOIN ratings r ON r.movie_id = m.id
  WHERE m.title = 'Avatar'
  LIMIT 1
)
SELECT m.title, m.year, r.rating
FROM movies m
JOIN ratings r ON r.movie_id = m.id
WHERE m.year = (SELECT y FROM avatar_info)
  AND r.rating > (SELECT r FROM avatar_info)
ORDER BY r.rating DESC;


-- WINDOW FUNCTIONS

-- Goal: Use analytical window functions such as RANK(), ROW_NUMBER(), and NTILE().
-- Rank movies within each year, compute vote percentiles, and perform advanced analytics on continuous data.


SELECT
  m.year,
  m.title,
  r.rating,
  DENSE_RANK() OVER (PARTITION BY m.year ORDER BY r.rating DESC, r.votes DESC, m.title) AS rank_in_year
FROM movies m
JOIN ratings r ON r.movie_id = m.id
WHERE r.votes >= 500
ORDER BY m.year DESC, rank_in_year ASC
LIMIT 200;


SELECT
  m.title,
  r.votes,
  NTILE(10) OVER (ORDER BY r.votes) AS votes_decile
FROM ratings r
JOIN movies m ON m.id = r.movie_id
ORDER BY votes_decile, r.votes, m.title
LIMIT 200;


-- “BACON NUMBER” – Kevin Bacon Connection

-- Goal: Build relationship networks using self-joins and recursion logic.
-- Find all actors who worked directly (1 hop) or indirectly (2 hops) with Kevin Bacon — a classic graph-style problem in SQL.

SELECT DISTINCT p2.name AS co_star
FROM people kb
JOIN stars s1 ON s1.person_id = kb.id
JOIN stars s2 ON s2.movie_id  = s1.movie_id
JOIN people p2 ON p2.id = s2.person_id
WHERE kb.name = 'Kevin Bacon' AND p2.id != kb.id
ORDER BY co_star;


WITH kb_movies AS (
  SELECT s.movie_id
  FROM people kb
  JOIN stars s ON s.person_id = kb.id
  WHERE kb.name = 'Kevin Bacon'
),
kb_costars AS (
  SELECT DISTINCT s.person_id AS mid_actor
  FROM stars s
  WHERE s.movie_id IN (SELECT movie_id FROM kb_movies)
),
two_hop AS (
  SELECT DISTINCT s2.person_id AS actor_id
  FROM stars s1
  JOIN stars s2 ON s1.movie_id = s2.movie_id
  WHERE s1.person_id IN (SELECT mid_actor FROM kb_costars)
    AND s2.person_id NOT IN (SELECT mid_actor FROM kb_costars)
)
SELECT p.name
FROM people p
WHERE p.id IN (SELECT actor_id FROM two_hop)
ORDER BY p.name
LIMIT 200;


-- DATA ANALYST REPORTS

-- Goal: Create report-style analytical queries suitable for dashboards or business analytics.
-- Examples include finding the top-rated film per year, the most consistent actors, and the busiest actors per year.


WITH year_ranked AS (
  SELECT
    m.year,
    m.title,
    r.rating,
    r.votes,
    ROW_NUMBER() OVER (PARTITION BY m.year ORDER BY r.rating DESC, r.votes DESC, m.title) AS rn
  FROM movies m
  JOIN ratings r ON r.movie_id = m.id
  WHERE r.votes >= 1000
)
SELECT year, title, rating, votes
FROM year_ranked
WHERE rn = 1
ORDER BY year;


WITH actor_movie_ratings AS (
  SELECT p.id AS actor_id, p.name,
         COUNT(*) AS film_count,
         MIN(r.rating) AS min_r, MAX(r.rating) AS max_r,
         ROUND(AVG(r.rating),2) AS avg_r
  FROM stars s
  JOIN people p  ON p.id = s.person_id
  JOIN ratings r ON r.movie_id = s.movie_id
  WHERE r.votes >= 500
  GROUP BY p.id
  HAVING COUNT(*) >= 10
)
SELECT name, film_count, avg_r, ROUND(max_r - min_r, 2) AS rating_range
FROM actor_movie_ratings
ORDER BY rating_range ASC, avg_r DESC, film_count DESC
LIMIT 20;


SELECT p.name, m.year, COUNT(*) AS films_in_year
FROM stars s
JOIN people p ON p.id = s.person_id
JOIN movies m ON m.id = s.movie_id
GROUP BY p.id, m.year
HAVING COUNT(*) >= 3
ORDER BY films_in_year DESC, m.year DESC, p.name
LIMIT 20;
