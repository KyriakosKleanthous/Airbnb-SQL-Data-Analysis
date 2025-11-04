
Project for Athens Airbnbs - SQL Foundations


-- Create Collation after inserting the data

ALTER DATABASE [Greek Airbnb]
COLLATE Greek_CI_AI;


-- Delete duplicates in Listings and Reviews tables

WITH CTE AS (
SELECT id,
ROW_NUMBER() OVER (PARTITION BY id ORDER BY id) AS RowNum
FROM Listings
)
DELETE FROM Listings
WHERE id IN (
SELECT id
FROM CTE
WHERE RowNum > 1
);

WITH CTE AS (
SELECT id,
ROW_NUMBER() OVER (PARTITION BY id ORDER BY id) AS RowNum
FROM Reviews
)
DELETE FROM Reviews
WHERE id IN (
SELECT id
FROM CTE
WHERE RowNum > 1
);


-- Create Primary/Foreign keys for each table 

ALTER TABLE Listings ALTER COLUMN id bigint NOT NULL;
ALTER TABLE Listings ADD CONSTRAINT PK_id PRIMARY KEY (id); 

ALTER TABLE Reviews ALTER COLUMN id bigint NOT NULL; 
ALTER TABLE Reviews ADD CONSTRAINT PK_id_Reviews PRIMARY KEY (id);

ALTER TABLE Reviews ADD CONSTRAINT FK1_listing_id FOREIGN KEY (listing_id) REFERENCES dbo.Listings(id);
ALTER TABLE CalendarBookings ADD CONSTRAINT FK2_listing_id FOREIGN KEY (listing_id) REFERENCES dbo.Listings(id);


-- Update the datasets (Change the datatype from columns that are T/F to varchar(3) and update all columns to be YES/NO)

ALTER TABLE Listings ALTER COLUMN host_has_profile_pic Varchar(3);
ALTER TABLE Listings ALTER COLUMN host_identity_verified Varchar(3);

UPDATE Listings SET host_has_profile_pic = 'No' WHERE host_has_profile_pic = 'f';
UPDATE Listings SET host_has_profile_pic = 'Yes' WHERE host_has_profile_pic = 't';
UPDATE Listings SET host_identity_verified = 'No' WHERE host_identity_verified = 'f';
UPDATE Listings SET host_identity_verified = 'Yes' WHERE host_identity_verified = 't';


-- Questions need to be answered based on the data that we already have

-- 1) How many accommodations exists?

SELECT COUNT (*) AS id FROM Listings; -- Based on the query, 12955 exists on our database

-- 2) How many reviews have been placed on the platform?

SELECT COUNT (*) AS 'comments' FROM Reviews;  -- Based on the query, 630578 comments are describing experiences on the accommodations

-- 3) How many individual hosts exists?

SELECT COUNT (DISTINCT host_id) AS host_id FROM Listings;  -- 5774 Hosts exists    

-- 4) How many unique neighbourhoods/locations can be found on the Airbnb website?

SELECT COUNT(DISTINCT neighbourhood_cleansed) AS neighbourhood_cleansed FROM Listings;  -- We have 44 unique neighbourhoods in Greece that are on the Airbnb website

-- 5) How many reservations have been done so far?

SELECT COUNT(available) FROM CalendarBookings WHERE available = 'No';  -- 1776161 are already reserved as they are not available on the website

-- 6) What is the percentage of the accommodations in every neighbourhood/location?

SELECT
    CAST(neighbourhood_cleansed AS nvarchar(255)) AS neighbourhood,
    COUNT(*) AS total_listings,
    CAST(100.0 * COUNT(*) / (SELECT COUNT(*) FROM Listings) AS DECIMAL(10,2)) AS percentage
FROM Listings
GROUP BY CAST(neighbourhood_cleansed AS nvarchar(255))
ORDER BY percentage DESC;  -- Based on this query we find out the percentages, First comes ΕΜΠΟΡΙΚΟ ΤΡΙΓΩΝΟ-ΠΛΑΚΑ 18.65%

-- 7) What are the accommodations where their neighbourhood/location starts with "Π"?

SELECT * FROM Listings WHERE neighbourhood_cleansed LIKE 'Π%';  -- Based on the query there are 1944 accommodations that start with the letter "Π"

-- 8) Which accommodations have a price between 0 and 100?

SELECT * FROM Listings WHERE price BETWEEN 0 and 100;  -- Based on the query we found 9147 accommodations that their price is between 0 and 100

-- 9) Which is the type of host(superhost/nonsuperhost) who has the most accommodations?

SELECT 
    host_is_superhost,
    COUNT(*) AS total_listings
FROM Listings
WHERE host_is_superhost IS NOT NULL
GROUP BY host_is_superhost
ORDER BY total_listings DESC;  -- They type of nonsuperhost has the most accommodations, total of 7530

-- 10) How many accommodations every host has?

SELECT
	HOST_ID,
	COUNT(*) AS total_listings
FROM Listings
GROUP BY host_id
ORDER BY total_listings DESC;  -- Through the query we can see how many accommodations each hosts has, Host with host_id 20104194 comes first with 114 listings

-- 11) What are the accommodations that do not have any reviews?

SELECT id FROM Listings
WHERE id NOT IN (
SELECT DISTINCT listing_id FROM Reviews);  -- We can find 1956 accommodations that do not have any reviews
	
-- 12) How many hosts have a profile picture?

SELECT COUNT(DISTINCT host_id) AS hosts_with_profile_pic FROM Listings WHERE host_has_profile_pic = 'Yes';  -- 5527 have a profile picture

-- 13) What is the average price on every neighbourhood?

SELECT
	neighbourhood_cleansed,
	AVG(price) AS Average_price
FROM Listings
GROUP BY neighbourhood_cleansed
ORDER BY Average_price DESC;  -- ΡΗΠΛΛΗΣ is the most expensive one which an average price of 367.80

-- 14) What property type has the bigger average price?

SELECT 
	property_type,
	CAST(AVG(price) AS DECIMAL(10,2)) AS Average_price
FROM Listings
GROUP BY property_type
ORDER BY Average_price DESC;  -- Boat as a property type has the bigger average price with 500.00

-- 15) What neighbourhoods have average price bigger than 200 for a signle night?

SELECT
	neighbourhood_cleansed,
	AVG(price) as Average_price
FROM Listings
GROUP BY neighbourhood_cleansed
HAVING AVG (price) > 200
ORDER BY Average_price DESC;  -- ΡΗΠΠΛΗΣ and ΖΑΠΠΕΙΟ have average price bigger than 200 for a single night, they have 367.8 and 224 respectively

-- 16) How many reservations were made for each property_type?

SELECT
	Listings.property_type,
	COUNT(CalendarBookings.listing_id) AS total_reservations
FROM
	CalendarBookings
INNER JOIN 
	Listings ON Listings.id = CalendarBookings.listing_id
WHERE
	available = 'No'
GROUP BY
	property_type
ORDER BY
	total_reservations DESC; -- With this query we can see how many reservations were made for each property_type, Entire rental unit comes first with 1100363 reservations

-- 17) Which is the room_type with the most reviews?

SELECT 
	Listings.room_type,
	COUNT(Reviews.id) AS total_reviews
FROM
	Reviews
INNER JOIN 
	Listings ON Listings.id = Reviews.listing_id
GROUP BY
	room_type
ORDER BY 
	total_reviews DESC;  -- Entire home/apt room_type has the most reviews, 600763 in total


-- 18) Show the accommodation name, host name, the price, how many reviews each accommodation has and how many reservations were made so far


WITH review_counts AS (
    SELECT listing_id, COUNT(*) AS num_reviews
    FROM reviews
    GROUP BY listing_id
),
booking_counts AS (
    SELECT listing_id, COUNT(*) AS num_bookings
    FROM CalendarBookings
    WHERE available = 'No'
    GROUP BY listing_id
)
SELECT 
    l.name AS accommodation_name,
    l.host_name,
    l.price,
    COALESCE(r.num_reviews, 0) AS num_reviews,
    COALESCE(b.num_bookings, 0) AS num_bookings
FROM listings l
LEFT JOIN review_counts r ON l.id = r.listing_id
LEFT JOIN booking_counts b ON l.id = b.listing_id;






