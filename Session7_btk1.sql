
CREATE TABLE book (
                      book_id SERIAL PRIMARY KEY,
                      title VARCHAR(255),
                      author VARCHAR(100),
                      genre VARCHAR(50),
                      price DECIMAL(10,2),
                      description TEXT,
                      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO book (title, author, genre, price, description)
SELECT
    'Book Title ' || s,
    CASE WHEN s % 1000 = 0 THEN 'X. Rowling' ELSE 'Author ' || (s % 100) END,
    CASE WHEN s % 2 = 0 THEN 'Fantasy' ELSE 'Sci-Fi' END,
    (random() * 40 + 10)::decimal(10,2),
    'This is the description for book ' || s || '. It might mention magic or dragons.'
FROM generate_series(1, 500000) s;


-- 2. So sanh thoi gian truy van truoc va sau khi tao Index (dung EXPLAIN ANALYZE)
-- (Truoc khi co index)
EXPLAIN ANALYZE SELECT * FROM book WHERE author ILIKE 'X%Rowling%';
EXPLAIN ANALYZE SELECT * FROM book WHERE genre = 'Fantasy';


-- 1. Tao cac chi muc phu hop de toi uu truy van sau:
-- SELECT * FROM book WHERE author ILIKE 'X%Rowling%';
-- SELECT * FROM book WHERE genre = 'Fantasy';

CREATE INDEX idx_author on book(author);
CREATE INDEX idx_book_genre_btree ON book(genre);


-- 2. So sanh thoi gian truy van truoc va sau khi tao Index (dung EXPLAIN ANALYZE)
-- (Sau khi co index)
EXPLAIN ANALYZE SELECT * FROM book WHERE author LIKE 'X%Rowling%';
EXPLAIN ANALYZE SELECT * FROM book WHERE genre = 'Fantasy';


-- 3. Thu nghiem cac loai chi muc khac nhau:
-- a. B-tree cho genre
-- (Da thuc hien o cau 1)

-- b. GIN cho title hoac description (phuc vu tim kiem full-text)
CREATE INDEX idx_book_description ON book
    USING GIN ( to_tsvector('english', description) );
EXPLAIN SELECT book.description FROM book WHERE description like 'a%';
DROP INDEX idx_book_description;
-- 4. Tao mot Clustered Index (su dung lenh CLUSTER) tren bang book theo cot genre va kiem tra su khac biet trong hieu suat
CLUSTER book USING idx_book_genre_btree;
ANALYZE book;
EXPLAIN ANALYZE SELECT * FROM book WHERE genre = 'Fantasy';


-- 5. Viet bao cao ngan (5-7 dong) giai thich:

-- a. Loai chi muc nao hieu qua nhat cho tung loai truy van?
--    - Truy van `... genre = 'Fantasy';` (so sanh bang): Index B-tree la hieu qua nhat.
--    - Truy van `... author ILIKE 'X%Rowling%';` (tim kiem con chuoi, co '%' o giua): Index GIN (voi pg_trgm) la hieu qua nhat.

-- b. Khi nao Hash index khong duoc khuyen khich trong PostgreSQL?
--    Hash index khong duoc khuyen khich vi B-tree thuong lam tot hon.
--    Truoc Postgres 10, Hash index khong an toan (khong co WAL-log) va khong the replicate, de bi hong khi server gap su co.
--    Du da duoc sua, Hash index van chi ho tro duy nhat toan tu bang (=), trong khi B-tree ho tro (=), (<), (>), (>=), (<=), (ORDER BY) va (LIKE 'prefix%') voi hieu suat tuong duong cho toan tu bang. Vi vay, B-tree hau nhu luon la lua chon uu viet hon.