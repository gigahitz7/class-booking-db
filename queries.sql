-- 원데이 클래스 예약: 업무 질문 8개와 데이터 변경 2개
-- 실행: sqlite3 -header -column booking.db < queries.sql   (schema.sql, sample_data.sql 다음에 실행)
--
-- [사용 대상] 여러 강사의 원데이 클래스를 받아 운영하는 작은 공방의 운영자
-- [업무 문제] 예약을 메신저와 엑셀로 받다 보니 자리가 얼마나 남았는지, 누가 확정됐는지,
--             어떤 클래스가 돈이 되는지 한눈에 알 수 없다.
--
-- [업무 질문과 쓰임]
--   1. 5만 원 이하 클래스는 무엇인가?              → 처음 온 손님에게 부담 없는 클래스를 안내한다
--   2. 1월 12일부터 가장 먼저 열리는 일정 5개는?    → 재료 준비 순서를 정한다
--   3. 확정된 예약자는 누구이고 언제 무엇을 듣나?   → 수업 전날 안내 문자를 보낸다
--   4. 예약한 적이 있는 회원의 예약 기록은?         → 기존 손님 응대에 쓴다
--   5. 예약이 없는 회원까지 모두 보면?              → 가입만 한 회원에게 첫 예약 쿠폰을 보낸다
--   6. 클래스별 확정 매출은 얼마인가?               → 어떤 클래스를 늘릴지 정한다
--   7. 자리가 1개 이하로 남은 일정은?               → 추가 회차를 열지 정한다
--   8. 확정 예약이 하나도 없는 클래스는?            → 홍보하거나 폐강할지 정한다
--
-- [범주] 일반 조회 2개(1, 2), INNER JOIN 2개(3, 4), LEFT JOIN 1개(5), 집계 2개(6, 7),
--        서브쿼리 1개(8), UPDATE 1개(9), DELETE 1개(10)
-- [문법] 쿼리 1~10은 SQLite, MySQL, PostgreSQL, H2에 모두 있는 공통 문법만 썼다.
--        SQLite 전용은 바로 아래 PRAGMA 한 줄이다. 다른 데이터베이스는 외래 키를 항상 검사하므로 필요 없다.

PRAGMA foreign_keys = ON;


-- 1. [일반 조회] 5만 원 이하 클래스를 싼 것부터 5개
SELECT title, category, price
FROM classes
WHERE price <= 50000
ORDER BY price
LIMIT 5;
-- 결과 (5행)
--   title      category  price
--   ---------  --------  -----
--   붓글씨 엽서 쓰기  서예        25000
--   꽃 자수 손수건   자수        30000
--   소이 캔들 만들기  향         35000
--   소금빵 굽기     베이킹       40000
--   테라리움 꾸미기   식물        42000


-- 2. [일반 조회] 1월 12일부터 가장 먼저 열리는 일정 5개
SELECT session_id, class_id, starts_at, capacity
FROM sessions
WHERE starts_at >= '2027-01-12'
ORDER BY starts_at
LIMIT 5;
-- 결과 (5행)
--   session_id  class_id  starts_at         capacity
--   ----------  --------  ----------------  --------
--   6           5         2027-01-12 19:00  4
--   8           7         2027-01-13 11:00  5
--   2           1         2027-01-16 10:00  3
--   7           6         2027-01-17 13:00  2
--   11          9         2027-01-18 15:00  5


-- 3. [INNER JOIN] 확정된 예약자 명단. bookings를 가운데 두고 회원, 일정, 클래스를 잇는다
SELECT s.starts_at, c.title, m.name, m.phone
FROM bookings AS b
INNER JOIN members  AS m ON m.member_id = b.member_id
INNER JOIN sessions AS s ON s.session_id = b.session_id
INNER JOIN classes  AS c ON c.class_id = s.class_id
WHERE b.status = 'confirmed'
ORDER BY s.starts_at, m.member_id;
-- 결과 (11행)
--   starts_at         title        name  phone
--   ----------------  -----------  ----  -------------
--   2027-01-09 10:00  물레로 만드는 머그컵  김하늘   010-0000-0001
--   2027-01-09 10:00  물레로 만드는 머그컵  이도윤   010-0000-0002
--   2027-01-09 10:00  물레로 만드는 머그컵  박서준   010-0000-0003
--   2027-01-09 14:00  카드 지갑 만들기    정해든   010-0000-0005
--   2027-01-10 10:00  소금빵 굽기       김하늘   010-0000-0011
--   2027-01-10 14:00  손으로 빚는 접시    김하늘   010-0000-0001
--   2027-01-11 19:00  소이 캔들 만들기    이도윤   010-0000-0002
--   2027-01-11 19:00  소이 캔들 만들기    장다올   010-0000-0007
--   2027-01-12 19:00  나만의 향수 만들기   김하늘   010-0000-0001
--   2027-01-17 13:00  원목 도마 깎기     최나래   010-0000-0004
--   2027-01-17 13:00  원목 도마 깎기     한겨울   010-0000-0009


-- 4. [INNER JOIN] 예약한 적이 있는 회원의 예약 기록. 5번과 같은 두 표를 쓴다
SELECT m.member_id, m.name, b.booking_id, b.status
FROM members AS m
INNER JOIN bookings AS b ON b.member_id = m.member_id
ORDER BY m.member_id, b.booking_id;
-- 결과 (16행)
--   member_id  name  booking_id  status
--   ---------  ----  ----------  ---------
--   1          김하늘   1           confirmed
--   1          김하늘   5           confirmed
--   1          김하늘   11          confirmed
--   2          이도윤   2           confirmed
--   2          이도윤   8           confirmed
--   3          박서준   3           confirmed
--   3          박서준   14          cancelled
--   4          최나래   4           pending
--   4          최나래   12          confirmed
--   5          정해든   6           confirmed
--   5          정해든   16          pending
--   6          임소리   7           cancelled
--   7          장다올   9           confirmed
--   8          윤가람   10          pending
--   9          한겨울   13          confirmed
--   11         김하늘   15          confirmed


-- 5. [LEFT JOIN] 예약이 없는 회원까지 모두
--    4번은 16행, 5번은 17행이다. 늘어난 한 행이 예약이 없는 10번 회원이고 예약 칸이 비어 있다.
SELECT m.member_id, m.name, b.booking_id, b.status
FROM members AS m
LEFT JOIN bookings AS b ON b.member_id = m.member_id
ORDER BY m.member_id, b.booking_id;
-- 결과 (17행)
--   member_id  name  booking_id  status
--   ---------  ----  ----------  ---------
--   1          김하늘   1           confirmed
--   1          김하늘   5           confirmed
--   1          김하늘   11          confirmed
--   2          이도윤   2           confirmed
--   2          이도윤   8           confirmed
--   3          박서준   3           confirmed
--   3          박서준   14          cancelled
--   4          최나래   4           pending
--   4          최나래   12          confirmed
--   5          정해든   6           confirmed
--   5          정해든   16          pending
--   6          임소리   7           cancelled
--   7          장다올   9           confirmed
--   8          윤가람   10          pending
--   9          한겨울   13          confirmed
--   10         오늘빛
--   11         김하늘   15          confirmed


-- 6. [집계] 클래스별 확정 예약 수와 매출 (조인도 쓰지만 집계로 셌다)
--    지금 가격이 아니라 예약한 순간의 금액(amount)을 더한다.
SELECT c.title, COUNT(*) AS bookings, SUM(b.amount) AS revenue
FROM bookings AS b
INNER JOIN sessions AS s ON s.session_id = b.session_id
INNER JOIN classes  AS c ON c.class_id = s.class_id
WHERE b.status = 'confirmed'
GROUP BY c.class_id, c.title
ORDER BY revenue DESC, c.title;
-- 결과 (7행)
--   title        bookings  revenue
--   -----------  --------  -------
--   물레로 만드는 머그컵  3         160000
--   원목 도마 깎기     2         140000
--   소이 캔들 만들기    2         70000
--   카드 지갑 만들기    1         60000
--   나만의 향수 만들기   1         48000
--   손으로 빚는 접시    1         45000
--   소금빵 굽기       1         40000


-- 7. [집계] 자리가 1개 이하로 남은 일정 (조인도 쓰지만 집계로 셌다)
--    취소를 뺀 예약(대기 + 확정)이 자리를 차지한다고 본다.
--    status 조건을 WHERE가 아니라 ON에 두어야 예약이 없는 일정도 0명으로 계산된다.
SELECT s.session_id, c.title, s.starts_at, s.capacity,
       s.capacity - COUNT(b.booking_id) AS seats_left
FROM sessions AS s
INNER JOIN classes AS c ON c.class_id = s.class_id
LEFT JOIN bookings AS b ON b.session_id = s.session_id AND b.status <> 'cancelled'
GROUP BY s.session_id, c.title, s.starts_at, s.capacity
HAVING s.capacity - COUNT(b.booking_id) <= 1
ORDER BY seats_left, s.starts_at;
-- 결과 (3행)
--   session_id  title        starts_at         capacity  seats_left
--   ----------  -----------  ----------------  --------  ----------
--   1           물레로 만드는 머그컵  2027-01-09 10:00  3         0
--   7           원목 도마 깎기     2027-01-17 13:00  2         0
--   4           카드 지갑 만들기    2027-01-09 14:00  2         1


-- 8. [서브쿼리] 확정 예약이 하나도 없는 클래스
--    안쪽 쿼리가 "확정 예약이 있는 클래스"를 찾고, 바깥 쿼리가 거기에 없는 클래스를 고른다.
SELECT class_id, title, price
FROM classes
WHERE class_id NOT IN (
    SELECT s.class_id
    FROM sessions AS s
    INNER JOIN bookings AS b ON b.session_id = s.session_id
    WHERE b.status = 'confirmed'
)
ORDER BY class_id;
-- 결과 (4행)
--   class_id  title      price
--   --------  ---------  -----
--   7         꽃 자수 손수건   30000
--   9         테라리움 꾸미기   42000
--   10        유리 모빌 만들기  65000
--   11        붓글씨 엽서 쓰기  25000


-- 9. [UPDATE] 입금이 확인된 4번 예약을 대기에서 확정으로 바꾼다
--    status 조건을 함께 걸어, 그 사이 취소된 예약을 실수로 되살리지 않게 한다.
UPDATE bookings
SET status = 'confirmed'
WHERE booking_id = 4 AND status = 'pending';

-- (9번 결과 확인용 조회. 10개에 세지 않는다)
SELECT booking_id, member_id, session_id, status FROM bookings WHERE booking_id = 4;
-- 결과 (1행)
--   booking_id  member_id  session_id  status
--   ----------  ---------  ----------  ---------
--   4           4          2           confirmed


-- 10. [DELETE] 12월 전에 예약했다가 취소한 기록을 지운다
DELETE FROM bookings
WHERE status = 'cancelled' AND booked_on < '2026-12-01';

-- (10번 결과 확인용 조회. 7번과 14번 예약이 사라져 16건에서 14건이 되었다)
SELECT status, COUNT(*) AS bookings FROM bookings GROUP BY status ORDER BY status;
-- 결과 (2행)
--   status     bookings
--   ---------  --------
--   confirmed  12
--   pending    2
