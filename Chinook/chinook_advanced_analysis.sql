-- 1) WARM-UP – Basic Reads

-- 1.1 List first 20 artists by name.

SELECT ArtistId, Name
FROM artists
ORDER BY Name
LIMIT 20;


-- 1.2 Albums for a given artist (e.g., AC/DC).

SELECT al.AlbumId, al.Title
FROM albums al
JOIN artists ar ON ar.ArtistId = al.ArtistId
WHERE ar.Name = 'AC/DC'
ORDER BY al.Title;


-- 1.3 Tracks longer than 5 minutes.

SELECT Name, Milliseconds/1000 AS sec
FROM tracks
WHERE Milliseconds >= 5*60*1000
ORDER BY sec DESC, Name;

-- 2) SALES BASICS – Invoices & Items

-- 2.1 Top 15 invoices by total.

SELECT InvoiceId, InvoiceDate, BillingCountry, Total
FROM invoices
ORDER BY Total DESC
LIMIT 15;


-- 2.2 Invoice breakdown (lines) with track names.

SELECT il.InvoiceId, t.Name AS Track, il.UnitPrice, il.Quantity, (il.UnitPrice*il.Quantity) AS LineTotal
FROM invoice_items il
JOIN tracks t ON t.TrackId = il.TrackId
ORDER BY LineTotal DESC
LIMIT 20;

-- 3) CUSTOMER ANALYTICS

-- 3.1 Top 20 customers by lifetime value.

SELECT c.CustomerId,
       c.FirstName || ' ' || c.LastName AS Customer,
       c.Country,
       ROUND(SUM(i.Total),2) AS LifetimeValue
FROM customers c
JOIN invoices i ON i.CustomerId = c.CustomerId
GROUP BY c.CustomerId
ORDER BY LifetimeValue DESC
LIMIT 20;


-- 3.2 Customer count by country (desc).

SELECT Country, COUNT(*) AS CustomerCount
FROM customers
GROUP BY Country
ORDER BY CustomerCount DESC, Country;


-- 3.3 Average invoice total per country (≥ 10 invoices).

SELECT i.BillingCountry,
       COUNT(*) AS InvoiceCount,
       ROUND(AVG(i.Total),2) AS AvgInvoice
FROM invoices i
GROUP BY i.BillingCountry
HAVING COUNT(*) >= 10
ORDER BY AvgInvoice DESC;

-- 4) EMPLOYEE (SALES REP) PERFORMANCE

-- 4.1 Revenue per support rep (employee).

SELECT e.EmployeeId,
       e.FirstName || ' ' || e.LastName AS Rep,
       COUNT(DISTINCT c.CustomerId) AS Customers,
       ROUND(SUM(i.Total),2) AS Revenue
FROM employees e
JOIN customers c ON c.SupportRepId = e.EmployeeId
JOIN invoices  i ON i.CustomerId   = c.CustomerId
GROUP BY e.EmployeeId
ORDER BY Revenue DESC;


-- 4.2 Customers per rep by country (rep segmentation).

SELECT e.FirstName || ' ' || e.LastName AS Rep,
       c.Country,
       COUNT(*) AS Customers
FROM employees e
JOIN customers c ON c.SupportRepId = e.EmployeeId
GROUP BY e.EmployeeId, c.Country
ORDER BY Customers DESC, Rep, c.Country;

-- 5) CATALOG INSIGHTS – Artists, Albums, Tracks

-- 5.1 Tracks per album (top 20 albums by track count).

SELECT al.Title AS Album,
       ar.Name  AS Artist,
       COUNT(t.TrackId) AS TrackCount
FROM albums al
JOIN artists ar ON ar.ArtistId = al.ArtistId
JOIN tracks  t  ON t.AlbumId  = al.AlbumId
GROUP BY al.AlbumId
ORDER BY TrackCount DESC, Album
LIMIT 20;


-- 5.2 Average track length by artist (≥ 20 tracks).

SELECT ar.Name AS Artist,
       COUNT(t.TrackId) AS TrackCount,
       ROUND(AVG(t.Milliseconds)/1000.0, 2) AS AvgLenSec
FROM artists ar
JOIN albums  al ON al.ArtistId = ar.ArtistId
JOIN tracks  t  ON t.AlbumId   = al.AlbumId
GROUP BY ar.ArtistId
HAVING COUNT(t.TrackId) >= 20
ORDER BY AvgLenSec DESC, TrackCount DESC
LIMIT 25;


-- 5.3 Top composers by number of tracks (non-null).

SELECT Composer, COUNT(*) AS TrackCount
FROM tracks
WHERE Composer IS NOT NULL AND TRIM(Composer) <> ''
GROUP BY Composer
ORDER BY TrackCount DESC, Composer
LIMIT 25;

-- 6) GENRES & MEDIA TYPES – Sales Mix

-- 6.1 Revenue by genre.

SELECT g.Name AS Genre,
       ROUND(SUM(ii.UnitPrice*ii.Quantity),2) AS Revenue
FROM invoice_items ii
JOIN tracks t ON t.TrackId = ii.TrackId
JOIN genres g ON g.GenreId = t.GenreId
GROUP BY g.GenreId
ORDER BY Revenue DESC, Genre;


-- 6.2 Revenue by media type.

SELECT mt.Name AS MediaType,
       ROUND(SUM(ii.UnitPrice*ii.Quantity),2) AS Revenue
FROM invoice_items ii
JOIN tracks t       ON t.TrackId = ii.TrackId
JOIN media_types mt ON mt.MediaTypeId = t.MediaTypeId
GROUP BY mt.MediaTypeId
ORDER BY Revenue DESC, MediaType;


-- 6.3 Top 15 tracks by revenue.

SELECT t.Name AS Track,
       ROUND(SUM(ii.UnitPrice*ii.Quantity),2) AS Revenue
FROM invoice_items ii
JOIN tracks t ON t.TrackId = ii.TrackId
GROUP BY t.TrackId
ORDER BY Revenue DESC, Track
LIMIT 15;

-- 7) PLAYLISTS – Coverage & Depth

-- 7.1 Track count per playlist (top 15).

SELECT p.Name AS Playlist,
       COUNT(pt.TrackId) AS TrackCount
FROM playlists p
LEFT JOIN playlist_track pt ON pt.PlaylistId = p.PlaylistId
GROUP BY p.PlaylistId
ORDER BY TrackCount DESC, Playlist
LIMIT 15;


-- 7.2 Which playlists include tracks by a given artist (e.g., “U2”)?

SELECT DISTINCT p.Name AS Playlist
FROM playlists p
JOIN playlist_track pt ON pt.PlaylistId = p.PlaylistId
JOIN tracks t          ON t.TrackId     = pt.TrackId
JOIN albums al         ON al.AlbumId    = t.AlbumId
JOIN artists ar        ON ar.ArtistId   = al.ArtistId
WHERE ar.Name = 'U2'
ORDER BY Playlist;

-- 8) SUBQUERIES & CTEs

-- 8.1 Customers whose average invoice total is above overall average.

WITH overall AS (
  SELECT AVG(Total) AS avg_total FROM invoices
),
cust AS (
  SELECT c.CustomerId,
         c.FirstName || ' ' || c.LastName AS Customer,
         AVG(i.Total) AS avg_cust_total
  FROM customers c
  JOIN invoices i ON i.CustomerId = c.CustomerId
  GROUP BY c.CustomerId
)
SELECT CustomerId, Customer, ROUND(avg_cust_total,2) AS AvgInvoice
FROM cust
WHERE avg_cust_total > (SELECT avg_total FROM overall)
ORDER BY AvgInvoice DESC;


-- 8.2 Best-selling artist by revenue.

WITH artist_revenue AS (
  SELECT ar.ArtistId, ar.Name AS Artist,
         SUM(ii.UnitPrice*ii.Quantity) AS Revenue
  FROM invoice_items ii
  JOIN tracks  t  ON t.TrackId   = ii.TrackId
  JOIN albums  al ON al.AlbumId  = t.AlbumId
  JOIN artists ar ON ar.ArtistId = al.ArtistId
  GROUP BY ar.ArtistId
)
SELECT Artist, ROUND(Revenue,2) AS Revenue
FROM artist_revenue
ORDER BY Revenue DESC
LIMIT 1;


-- 8.3 Highest revenue customer per country.

WITH cust_rev AS (
  SELECT i.BillingCountry AS Country,
         c.CustomerId,
         c.FirstName || ' ' || c.LastName AS Customer,
         SUM(i.Total) AS Revenue
  FROM invoices i
  JOIN customers c ON c.CustomerId = i.CustomerId
  GROUP BY Country, c.CustomerId
),
ranked AS (
  SELECT Country, CustomerId, Customer, Revenue,
         ROW_NUMBER() OVER (PARTITION BY Country ORDER BY Revenue DESC) AS rn
  FROM cust_rev
)
SELECT Country, Customer, ROUND(Revenue,2) AS Revenue
FROM ranked
WHERE rn = 1
ORDER BY Country;

-- 9) WINDOW FUNCTIONS (if supported)

-- 9.1 Rank tracks by revenue within each genre.

WITH track_rev AS (
  SELECT t.TrackId, t.Name AS Track, g.Name AS Genre,
         SUM(ii.UnitPrice*ii.Quantity) AS Revenue
  FROM invoice_items ii
  JOIN tracks t ON t.TrackId = ii.TrackId
  JOIN genres g ON g.GenreId = t.GenreId
  GROUP BY t.TrackId
)
SELECT Genre, Track, ROUND(Revenue,2) AS Revenue,
       DENSE_RANK() OVER (PARTITION BY Genre ORDER BY Revenue DESC) AS rank_in_genre
FROM track_rev
ORDER BY Genre, rank_in_genre, Track
LIMIT 200;


-- 9.2 Customers segmented by total revenue deciles.

WITH cust_sum AS (
  SELECT c.CustomerId,
         c.FirstName || ' ' || c.LastName AS Customer,
         SUM(i.Total) AS Revenue
  FROM customers c
  JOIN invoices i ON i.CustomerId = c.CustomerId
  GROUP BY c.CustomerId
)
SELECT Customer, ROUND(Revenue,2) AS Revenue,
       NTILE(10) OVER (ORDER BY Revenue) AS revenue_decile
FROM cust_sum
ORDER BY revenue_decile, Revenue, Customer;

-- 10) DATA QUALITY & BUSINESS REPORTS

-- 10.1 Tracks with missing/empty composer.

SELECT TrackId, Name
FROM tracks
WHERE Composer IS NULL OR TRIM(Composer) = '';


-- 10.2 Monthly revenue trend (YYYY-MM).

SELECT SUBSTR(InvoiceDate, 1, 7) AS ym,
       ROUND(SUM(Total),2) AS Revenue
FROM invoices
GROUP BY ym
ORDER BY ym;


-- 10.3 Country revenue ranking with cumulative share.

WITH country_rev AS (
  SELECT BillingCountry AS Country, SUM(Total) AS Revenue
  FROM invoices
  GROUP BY BillingCountry
),
ranked AS (
  SELECT Country, Revenue,
         RANK() OVER (ORDER BY Revenue DESC) AS rnk,
         SUM(Revenue) OVER () AS total_rev,
         SUM(Revenue) OVER (ORDER BY Revenue DESC) AS cume_rev
  FROM country_rev
)
SELECT Country,
       ROUND(Revenue,2) AS Revenue,
       rnk,
       ROUND(100.0 * cume_rev/total_rev, 2) AS CumSharePercent
FROM ranked
ORDER BY rnk;