# class-booking-db

동네 공방의 원데이 클래스 예약을 관리하는 관계형 데이터베이스입니다. 표 5개와 1:N 관계 4개로 이루어져 있고, 운영자가 자주 묻는 질문 8개에 SQL로 답합니다.

![ERD](erd.png)

## 실행

SQLite 3이 필요합니다(`sqlite3 --version`으로 확인). 아래 순서대로 실행합니다.

```bash
sqlite3 booking.db < schema.sql                      # 1. 표 만들기
sqlite3 booking.db < sample_data.sql                 # 2. 샘플 데이터 넣기
sqlite3 -header -column booking.db < queries.sql     # 3. 업무 질문에 답하기
```

처음부터 다시 하려면 `booking.db` 파일을 지우고 1번부터 실행합니다. 3번에는 수정과 삭제가 들어 있어 두 번 실행하면 결과가 달라집니다.

표별 행 수로 제대로 들어갔는지 확인합니다.

```text
$ sqlite3 -header -column booking.db "SELECT 'teachers' AS table_name, COUNT(*) AS row_count FROM teachers UNION ALL SELECT 'classes', COUNT(*) FROM classes UNION ALL SELECT 'sessions', COUNT(*) FROM sessions UNION ALL SELECT 'members', COUNT(*) FROM members UNION ALL SELECT 'bookings', COUNT(*) FROM bookings;"
table_name  row_count
----------  ---------
teachers    10       
classes     11       
sessions    12       
members     11       
bookings    16       
```

## 파일

| 파일 | 내용 |
|---|---|
| `erd.png` | 표, 키, 관계, 제약조건을 그린 ERD |
| `schema.sql` | 표 5개를 만드는 스크립트 |
| `sample_data.sql` | 표마다 10행 이상의 샘플 데이터(모두 지어낸 값) |
| `queries.sql` | 업무 질문 8개, 수정·삭제 2개와 실행 결과 |
| `observations.md` | 중복 실험, 제약 위반 4가지, 설계와 데이터베이스 선택 이유, 보너스 |
