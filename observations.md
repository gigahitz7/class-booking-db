# 데이터 변경 및 입력 거부 관찰 기록 (산출물 3)

SQLite 3.45, Linux에서 실행한 출력 원문입니다. 이름과 전화번호는 모두 지어낸 값입니다.

## 1. 한 표에 모두 저장했을 때

같은 회원의 전화번호가 예약할 때마다 함께 적히는 표입니다.

```text
$ sqlite3 one.db "CREATE TABLE booking_sheet (member_name TEXT, phone TEXT, class_title TEXT, starts_at TEXT);"
$ sqlite3 one.db "INSERT INTO booking_sheet VALUES ('김하늘','010-0000-0001','머그컵','2027-01-09'), ('김하늘','010-0000-0001','접시','2027-01-10'), ('김하늘','010-0000-0001','향수','2027-01-12'), ('이도윤','010-0000-0002','머그컵','2027-01-09');"
$ sqlite3 -header -column one.db "SELECT * FROM booking_sheet;"
member_name  phone          class_title  starts_at
-----------  -------------  -----------  ----------
김하늘          010-0000-0001  머그컵          2027-01-09
김하늘          010-0000-0001  접시           2027-01-10
김하늘          010-0000-0001  향수           2027-01-12
이도윤          010-0000-0002  머그컵          2027-01-09
```

김하늘 회원이 번호를 바꿨는데, 직원이 화면에 보이던 접시 예약 한 줄만 고쳤습니다.

```text
$ sqlite3 one.db "UPDATE booking_sheet SET phone='010-0000-0099' WHERE member_name='김하늘' AND class_title='접시';"
$ sqlite3 -header -column one.db "SELECT * FROM booking_sheet WHERE member_name='김하늘';"
member_name  phone          class_title  starts_at
-----------  -------------  -----------  ----------
김하늘          010-0000-0001  머그컵          2027-01-09
김하늘          010-0000-0099  접시           2027-01-10
김하늘          010-0000-0001  향수           2027-01-12
$ sqlite3 -header -column one.db "SELECT member_name, COUNT(DISTINCT phone) AS phone_count FROM booking_sheet GROUP BY member_name;"
member_name  phone_count
-----------  -----------
김하늘          2
이도윤          1
```

한 사람의 번호가 두 개가 되었습니다. 어느 쪽이 맞는지 표만 봐서는 알 수 없습니다.

## 2. 두 표로 나누었을 때

회원 정보는 `members`에 한 번만 적고, 예약은 회원 번호로 가리킵니다.

```text
$ sqlite3 two.db "CREATE TABLE members (member_id INTEGER PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL UNIQUE);"
$ sqlite3 two.db "CREATE TABLE bookings (booking_id INTEGER PRIMARY KEY, member_id INTEGER NOT NULL, class_title TEXT NOT NULL, FOREIGN KEY (member_id) REFERENCES members (member_id));"
$ sqlite3 two.db "INSERT INTO members VALUES (1,'김하늘','010-0000-0001'), (2,'이도윤','010-0000-0002'); INSERT INTO bookings VALUES (1,1,'머그컵'), (2,1,'접시'), (3,1,'향수'), (4,2,'머그컵');"
$ sqlite3 two.db "UPDATE members SET phone='010-0000-0099' WHERE member_id=1; SELECT changes() || '행 수정';"
1행 수정
$ sqlite3 -header -column two.db "SELECT m.name, m.phone, b.class_title FROM bookings b JOIN members m ON m.member_id = b.member_id ORDER BY b.booking_id;"
name  phone          class_title
----  -------------  -----------
김하늘   010-0000-0099  머그컵
김하늘   010-0000-0099  접시
김하늘   010-0000-0099  향수
이도윤   010-0000-0002  머그컵
```

한 행만 고쳤는데 예약 세 건에 모두 새 번호가 보입니다. 번호가 적힌 곳이 하나뿐이라 어긋날 수 없습니다.

| 시도 | 결과 |
|---|---|
| 동일한 정보가 여러 행에 중복된 상태 확인 | 김하늘 회원의 전화번호가 3행에 반복됨 |
| 중복된 정보 중 일부만 수정한 결과 | 1행만 바뀌어 한 사람의 번호가 2개가 됨 |
| 테이블 분리 후 동일한 정보를 수정한 결과 | `members` 1행만 고쳤고 예약 3건에 모두 새 번호가 보임 |

나눈 덕분에 사라진 문제가 두 가지 더 있습니다. 한 표에서는 예약이 없는 회원을 적을 수 없고, 마지막 예약을 지우면 회원의 연락처까지 사라집니다.

## 3. 외래 키 검사가 켜져 있는가

SQLite는 연결할 때마다 외래 키 검사가 꺼진 채 시작합니다. 꺼진 상태에서 없는 회원 999번의 예약을 넣어 봤습니다.

```text
$ sqlite3 two.db "PRAGMA foreign_keys;"
0
$ sqlite3 two.db "INSERT INTO bookings VALUES (90, 999, '유령 예약'); SELECT * FROM bookings WHERE booking_id = 90;"
90|999|유령 예약
$ sqlite3 two.db "DELETE FROM bookings WHERE booking_id = 90;"
$ sqlite3 two.db "PRAGMA foreign_keys = ON; PRAGMA foreign_keys;"
1
```

표에 외래 키를 선언했는데도 그냥 들어갔습니다. **선언했다고 지켜지는 것이 아니라, 검사가 켜져 있어야 지켜집니다.** 그래서 `schema.sql`, `sample_data.sql`, `queries.sql` 맨 위에 모두 `PRAGMA foreign_keys = ON;`을 적었습니다. 아래 실험은 모두 켠 상태로 했습니다.

## 4. 제약 위반 4가지

```text
$ sqlite3 two.db "PRAGMA foreign_keys = ON; INSERT INTO members VALUES (1, '새회원', '010-0000-0031');"; echo "종료 코드 $?"
Error: stepping, UNIQUE constraint failed: members.member_id (19)
종료 코드 19
$ sqlite3 two.db "PRAGMA foreign_keys = ON; INSERT INTO bookings VALUES (91, 999, '접시');"; echo "종료 코드 $?"
Error: stepping, FOREIGN KEY constraint failed (19)
종료 코드 19
$ sqlite3 two.db "PRAGMA foreign_keys = ON; INSERT INTO members VALUES (3, NULL, '010-0000-0033');"; echo "종료 코드 $?"
Error: stepping, NOT NULL constraint failed: members.name (19)
종료 코드 19
$ sqlite3 two.db "PRAGMA foreign_keys = ON; INSERT INTO members VALUES (4, '새회원', '010-0000-0002');"; echo "종료 코드 $?"
Error: stepping, UNIQUE constraint failed: members.phone (19)
종료 코드 19
$ sqlite3 two.db "SELECT (SELECT COUNT(*) FROM members) || '명, ' || (SELECT COUNT(*) FROM bookings) || '건';"
2명, 4건
```

네 번 모두 거절됐고, 마지막 줄처럼 행 수는 회원 2명, 예약 4건 그대로입니다.

| 제약조건 | 시도한 입력 | 오류 메시지 원문 | 방지한 문제 |
|---|---|---|---|
| 기본 키 | 이미 있는 회원 번호 1 | `UNIQUE constraint failed: members.member_id (19)` | 번호 하나가 두 사람을 가리키면 예약이 누구 것인지 알 수 없음 |
| 외래 키 | 없는 회원 999의 예약 | `FOREIGN KEY constraint failed (19)` | 주인 없는 예약이 자리를 차지함 |
| NOT NULL | 이름이 빈 회원 | `NOT NULL constraint failed: members.name (19)` | 누군지 모르는 회원이 생김 |
| UNIQUE | 다른 회원이 쓰는 전화번호 | `UNIQUE constraint failed: members.phone (19)` | 같은 사람이 두 번 가입되거나 안내 문자가 엉뚱한 사람에게 감 |

기본 키 중복과 UNIQUE 위반은 SQLite에서 같은 문구로 나옵니다. 뒤에 붙은 이름이 `members.member_id`(기본 키)인지 `members.phone`(UNIQUE)인지로 구분합니다.

NOT NULL은 "값이 없음"만 막습니다. 빈 문자열 `''`은 값이 있는 것으로 보므로 통과합니다.

**기본 키와 외래 키의 차이 한 줄:** 기본 키는 "같은 것이 두 번 생기는 것"을, 외래 키는 "없는 것을 가리키는 것"을 막습니다.

**넷 중 하나만 남긴다면 외래 키를 고르겠습니다.** 나머지 셋이 막는 문제는 그 표만 봐도 드러납니다. 이름이 비었는지, 번호가 겹치는지는 `members`만 조회하면 찾아 고칠 수 있습니다. 주인 없는 예약은 다릅니다.

- `bookings`만 보면 멀쩡해 보입니다. `members`와 나란히 놓아야 이상이 드러납니다.
- INNER JOIN 결과에서 조용히 빠집니다. 명단에는 없는데 자리는 차지하고, 표마다 합계가 어긋납니다.
- 누구의 예약이었는지 적힌 곳이 없어 나중에 되살릴 수 없습니다.

3번 실험에서 검사가 꺼진 채 `유령 예약`이 아무 경고 없이 들어간 것이 이 위험을 보여 줍니다.

## 5. 실제 설계의 근거

### 표를 나눈 기준

![ERD](erd.png)

| 표 | 따로 둔 이유 | 답하는 질문 |
|---|---|---|
| `teachers` | 강사 한 명이 여러 클래스를 엶. 이메일을 클래스마다 적으면 1번 실험과 같은 문제가 생김 | 위 8개에는 쓰지 않음. 강사 연락용 |
| `classes` | 제목과 가격은 날짜가 달라도 같음 | 1, 3, 6, 7, 8 |
| `sessions` | 같은 클래스가 여러 날 열리고, 정원은 날짜마다 다를 수 있음 | 2, 3, 6, 7, 8 |
| `members` | 연락처를 한 곳에서만 고치기 위해 | 3, 4, 5 |
| `bookings` | 회원과 일정의 다대다 관계를 1:N 두 개로 풀어 줌 | 3~8 |

- **1:N 관계가 실제로 채워진 모습:** 회원 1번은 예약 1, 5, 11번을 가집니다. 클래스 1번은 일정 1, 2번을 가집니다.
- **자식이 없는 부모:** 강사 10번(클래스 없음), 클래스 11번(일정 없음), 일정 8·10·12번과 회원 10번(예약 없음). LEFT JOIN과 집계가 이런 행을 빠뜨리지 않는지 보려고 넣었습니다.
- **가격을 두 곳에 적은 이유:** `classes.price`는 지금 가격, `bookings.amount`는 예약한 순간의 가격입니다. 값이 겹쳐 보이지만 뜻이 다릅니다. 예약 1번은 가격이 오르기 전에 50,000원에 예약했습니다. `amount`가 없으면 지난 매출이 55,000원으로 바뀌어 버립니다.
- **이름이 같은 회원:** 1번과 11번은 둘 다 김하늘입니다. 그래서 회원별로 묶을 때는 이름이 아니라 `member_id`를 씁니다.

### 업무 질문을 이렇게 골랐다

운영자의 하루를 따라가며 **답에 따라 하는 일이 달라지는 질문**만 남겼습니다. "강사는 모두 몇 명인가"처럼 답을 알아도 할 일이 없는 질문은 뺐습니다.

| 때 | 질문 | 답에 따라 하는 일 |
|---|---|---|
| 문의를 받을 때 | 1. 5만 원 이하 클래스는? | 첫 손님에게 안내할 클래스를 고름 |
| 수업을 준비할 때 | 2. 가장 먼저 열리는 일정은? 3. 확정된 예약자는? | 재료를 주문하고 안내 문자를 보냄 |
| 회원을 챙길 때 | 4. 예약한 적 있는 회원의 기록은? 5. 예약이 없는 회원은? | 응대하고 첫 예약 쿠폰을 보냄 |
| 다음 달을 계획할 때 | 6. 클래스별 매출은? 7. 거의 찬 일정은? 8. 확정 예약이 없는 클래스는? | 늘리거나, 추가 회차를 열거나, 접음 |

### 설계를 바꾸게 한 질문

가장 단순한 구조는 클래스, 회원, 예약 세 표입니다. 하지만 세 표로는 답할 수 없는 질문이 둘 있어 구조를 이렇게 정했습니다.

| 설계를 바꾸게 한 질문 | 세 표로는 | 그래서 |
|---|---|---|
| **7. 자리가 얼마나 남았나** | 정원과 날짜가 `classes`에 있으면, 같은 클래스를 두 번 여는 순간 어느 날의 자리인지 알 수 없음 | 날짜와 정원을 `sessions` 표로 떼어 냄 |
| **6. 매출은 얼마인가** | `classes.price`를 더하면 가격을 올린 날 지난 매출까지 함께 올라감 | 예약한 순간의 금액을 `bookings.amount`에 따로 적음 |

8번은 구조를 바꾸지는 않았지만, 예약이 하나도 없는 클래스도 `classes`에 남아 있어야 답할 수 있음을 확인해 주었습니다. 한 표에 예약과 함께 적었다면 그런 클래스는 아예 적을 자리가 없습니다.

### 컬럼 타입을 이렇게 골랐다

| 컬럼 | 타입 | 이유 |
|---|---|---|
| `*_id` | INTEGER | 표끼리 잇고 비교하는 데만 씀. 작고 빠르며 이름이 바뀌어도 그대로임 |
| `price`, `amount` | INTEGER | 원 단위라 소수가 없음. 소수 타입은 더할 때 오차가 생겨 돈에 맞지 않음 |
| `capacity` | INTEGER | 사람 수는 셀 수 있는 정수. 예약 수를 빼야 하므로 숫자여야 함 |
| `phone` | VARCHAR(20) | 숫자처럼 보이지만 더하거나 빼지 않음. 숫자로 넣으면 맨 앞의 0이 사라짐 |
| `name`, `title`, `email` | VARCHAR(길이) | 짧은 글자. 길이로 "이 칸에 들어갈 만한 크기"를 드러냄 |
| `category`, `status` | VARCHAR | 정해진 몇 가지 낱말. `status`는 `CHECK`로 세 값만 허용. 숫자 코드(0, 1, 2)로 적으면 뜻을 외워야 읽을 수 있음 |
| `starts_at` | TIMESTAMP | 날짜와 시각이 모두 필요 |
| `joined_on`, `booked_on` | DATE | 날짜만 필요. 시각까지 적으면 "12월 전"을 비교할 때 헷갈림 |

SQLite는 다른 데이터베이스보다 타입을 느슨하게 지킵니다. 확인해 봤습니다.

```text
$ sqlite3 type.db "CREATE TABLE t (phone_number INTEGER, phone_text VARCHAR(20), starts_at TIMESTAMP); INSERT INTO t VALUES ('01000000001', '01000000001', '2027-01-09 10:00'); SELECT phone_number, phone_text, typeof(starts_at) FROM t;"
1000000001|01000000001|text
$ sqlite3 type.db "SELECT 0.1 + 0.2 = 0.3, 10 + 20 = 30;"
0|1
$ sqlite3 type.db "CREATE TABLE short (name VARCHAR(3)); INSERT INTO short VALUES ('열두글자까지도들어간다'); SELECT name, length(name) FROM short;"
열두글자까지도들어간다|11
```

- 전화번호를 숫자 칸에 넣으니 맨 앞의 0이 사라졌습니다.
- 소수는 0.1 + 0.2가 0.3과 같지 않다고(0) 나오고, 정수는 같다고(1) 나옵니다.
- `VARCHAR(3)`에 긴 글자가 그대로 들어가고, `TIMESTAMP`는 글자(`text`)로 저장됩니다. SQLite에서 이 타입들은 **지켜지는 규칙이 아니라 의도를 적은 표시**입니다. 날짜는 `2027-01-09`처럼 자릿수를 맞춰 적어야 글자 순서와 날짜 순서가 같아집니다. MySQL이나 PostgreSQL로 옮기면 길이와 날짜 형식까지 데이터베이스가 검사합니다.

## 6. SQLite를 고른 이유

- 서버를 띄우지 않고 파일 하나로 동작해, 저장소를 받은 사람이 명령 세 줄로 같은 결과를 볼 수 있습니다.
- 다음 미션의 웹 서비스도 SQLite를 쓰므로 이 설계를 이어 쓸 수 있습니다.
- 동시에 많은 사람이 쓰는 서비스에는 맞지 않습니다. 쓰기를 한 번에 하나씩만 처리하기 때문입니다. 그때는 PostgreSQL 등으로 옮겨야 하므로 쿼리를 공통 문법으로만 썼습니다.
- SQLite 전용 문법은 `PRAGMA foreign_keys = ON;` 하나입니다. 외래 키 검사가 기본으로 꺼져 있어 필요합니다.

`queries.sql`에는 업무 질문 8개와 수정·삭제 2개, 실행 결과가 있습니다.

## 7. 쿼리가 업무 질문에 답하는 방법

| 번호 | 종류 | 잇는 표 | 질문에 답하는 방법 |
|---|---|---|---|
| 1 | 일반 조회 | `classes` | `WHERE`로 5만 원 이하만 남기고 `ORDER BY`로 싼 것부터, `LIMIT`로 5개 |
| 2 | 일반 조회 | `sessions` | 1월 12일 이후만 남기고 빠른 시각부터 5개 |
| 3 | INNER JOIN | `bookings`–`members`, `sessions`–`classes` | 예약 한 건마다 "누가(회원), 언제(일정), 무엇을(클래스)"을 붙임 |
| 4 | INNER JOIN | `members`–`bookings` | 양쪽에 짝이 있는 행만 남으므로 예약한 적 있는 회원만 나옴 → 16행 |
| 5 | LEFT JOIN | `members`–`bookings` | 왼쪽(회원)은 짝이 없어도 남으므로 예약 없는 회원까지 나옴 → 17행 |
| 6 | 집계 | `bookings`–`sessions`–`classes` | 클래스별로 묶어(`GROUP BY`) 건수와 금액을 더함 |
| 7 | 집계 | `sessions`–`classes`, `bookings` | 일정별 예약 수를 세어 정원에서 뺀 뒤 `HAVING`으로 1자리 이하만 |
| 8 | 서브쿼리 | `classes`, 안쪽에 `sessions`–`bookings` | 안쪽에서 "확정 예약이 있는 클래스"를 구하고 거기에 없는 것을 고름 |
| 9 | UPDATE | `bookings` | 4번 예약 한 행의 상태를 `pending`에서 `confirmed`로 |
| 10 | DELETE | `bookings` | 12월 전에 예약했다가 취소한 두 행을 지움 |

`WHERE`와 `HAVING`의 차이: `WHERE`는 묶기 전의 행을, `HAVING`은 묶은 뒤의 결과를 거릅니다. 7번의 "남은 자리"는 묶은 뒤에야 나오는 값이라 `HAVING`에 적었습니다.

## 8. 보너스 1: 인덱스 적용 전과 후

1번 쿼리(5만 원 이하 클래스를 싼 것부터 5개)로 비교했습니다. `price`는 기본 키도 UNIQUE도 아닙니다.

```text
$ sqlite3 booking.db "EXPLAIN QUERY PLAN SELECT title, category, price FROM classes WHERE price <= 50000 ORDER BY price LIMIT 5;"
QUERY PLAN
|--SCAN classes
`--USE TEMP B-TREE FOR ORDER BY
$ sqlite3 booking.db "CREATE INDEX idx_classes_price ON classes (price);"
$ sqlite3 booking.db "EXPLAIN QUERY PLAN SELECT title, category, price FROM classes WHERE price <= 50000 ORDER BY price LIMIT 5;"
QUERY PLAN
`--SEARCH classes USING INDEX idx_classes_price (price<?)
$ sqlite3 -header -column booking.db "SELECT title, category, price FROM classes WHERE price <= 50000 ORDER BY price LIMIT 5;"
title      category  price
---------  --------  -----
붓글씨 엽서 쓰기  서예        25000
꽃 자수 손수건   자수        30000
소이 캔들 만들기  향         35000
소금빵 굽기     베이킹       40000
테라리움 꾸미기   식물        42000
$ sqlite3 booking.db "DROP INDEX idx_classes_price;"
```

- **전:** `SCAN`은 표 전체를 읽는다는 뜻이고, `USE TEMP B-TREE FOR ORDER BY`는 읽은 뒤 따로 정렬한다는 뜻입니다.
- **후:** `SEARCH … USING INDEX`로 바뀌었습니다. 인덱스가 이미 가격순이라 앞에서 5개만 읽고 멈추며, 따로 정렬하지 않습니다.
- **결과:** 다섯 행은 `queries.sql` 1번의 결과와 같습니다.
- **둘 값어치가 있는가:** 지금은 없습니다. 클래스가 11개뿐이라 전체를 읽어도 순식간이고, 인덱스는 가격을 바꿀 때마다 함께 고쳐야 합니다. 그래서 `schema.sql`에 넣지 않았습니다. 클래스가 수만 개가 되고 가격 검색이 잦아지면 다시 측정해서 정합니다.

## 9. 보너스 2: 같은 질문을 조인과 서브쿼리로

질문은 8번 "확정 예약이 하나도 없는 클래스는?"입니다.

```text
$ sqlite3 -header -column booking.db "SELECT class_id, title FROM classes WHERE class_id NOT IN (SELECT s.class_id FROM sessions s JOIN bookings b ON b.session_id = s.session_id WHERE b.status = 'confirmed') ORDER BY class_id;"
class_id  title
--------  ---------
7         꽃 자수 손수건
9         테라리움 꾸미기
10        유리 모빌 만들기
11        붓글씨 엽서 쓰기
$ sqlite3 -header -column booking.db "SELECT c.class_id, c.title FROM classes c LEFT JOIN sessions s ON s.class_id = c.class_id LEFT JOIN bookings b ON b.session_id = s.session_id AND b.status = 'confirmed' GROUP BY c.class_id, c.title HAVING COUNT(b.booking_id) = 0 ORDER BY c.class_id;"
class_id  title
--------  ---------
7         꽃 자수 손수건
9         테라리움 꾸미기
10        유리 모빌 만들기
11        붓글씨 엽서 쓰기
```

결과는 4행으로 같습니다.

| | 서브쿼리 | 조인 |
|---|---|---|
| 모양 | "있는 것"을 구해 거기에 없는 것을 고름 | 모두 붙인 뒤 확정 예약 수가 0인 것을 고름 |
| 읽는 순서 | 질문의 말 순서와 같음 | `ON`의 조건, 묶기, `HAVING`을 함께 생각해야 함 |
| 조심할 점 | 안쪽 결과에 NULL이 있으면 한 행도 나오지 않음 | `status` 조건을 `WHERE`로 옮기면 0건인 클래스가 사라짐 |

서브쿼리가 더 읽기 쉬워 `queries.sql`에 썼습니다. 여기서는 `sessions.class_id`가 NOT NULL이라 NULL 문제가 생기지 않습니다. 예약 수까지 함께 보여 줘야 한다면 조인이 낫습니다.

## 10. AI의 도움을 받은 부분

스키마, 샘플 데이터, 쿼리, 이 문서의 초안을 AI(Claude)와 함께 작성했고, 실행 결과와 오류 메시지는 모두 실제로 실행해 얻은 출력입니다.
