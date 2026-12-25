-- 동네 공방 원데이 클래스 예약 데이터베이스
-- 실행: sqlite3 booking.db < schema.sql   (빈 데이터베이스에 가장 먼저 실행)

-- [SQLite 전용] 외래 키 검사는 꺼진 채 시작하므로 연결마다 켜야 한다.
PRAGMA foreign_keys = ON;

-- 강사. 강사 한 명이 여러 클래스를 연다(1:N).
CREATE TABLE teachers (
    teacher_id INTEGER PRIMARY KEY,
    name       VARCHAR(50)  NOT NULL,
    email      VARCHAR(100) NOT NULL UNIQUE
);

-- 클래스(수업의 종류). 같은 클래스가 여러 날짜에 열린다(1:N).
CREATE TABLE classes (
    class_id   INTEGER PRIMARY KEY,
    teacher_id INTEGER      NOT NULL,
    title      VARCHAR(100) NOT NULL UNIQUE,
    category   VARCHAR(20)  NOT NULL,
    price      INTEGER      NOT NULL CHECK (price >= 0),
    FOREIGN KEY (teacher_id) REFERENCES teachers (teacher_id)
);

-- 일정(실제로 열리는 회차). 같은 클래스를 같은 시각에 두 번 열 수 없다.
CREATE TABLE sessions (
    session_id INTEGER PRIMARY KEY,
    class_id   INTEGER   NOT NULL,
    starts_at  TIMESTAMP NOT NULL,
    capacity   INTEGER   NOT NULL CHECK (capacity > 0),
    UNIQUE (class_id, starts_at),
    FOREIGN KEY (class_id) REFERENCES classes (class_id)
);

-- 회원. 한 회원이 여러 번 예약한다(1:N).
CREATE TABLE members (
    member_id INTEGER PRIMARY KEY,
    name      VARCHAR(50) NOT NULL,
    phone     VARCHAR(20) NOT NULL UNIQUE,
    joined_on DATE        NOT NULL
);

-- 예약. 회원과 일정을 잇는다. 한 회원은 같은 일정을 한 번만 예약한다.
-- amount: 예약한 순간의 가격. 나중에 classes.price가 올라도 지난 매출이 바뀌지 않게 따로 적는다.
CREATE TABLE bookings (
    booking_id INTEGER PRIMARY KEY,
    member_id  INTEGER     NOT NULL,
    session_id INTEGER     NOT NULL,
    status     VARCHAR(10) NOT NULL CHECK (status IN ('pending', 'confirmed', 'cancelled')),
    amount     INTEGER     NOT NULL CHECK (amount >= 0),
    booked_on  DATE        NOT NULL,
    UNIQUE (member_id, session_id),
    FOREIGN KEY (member_id)  REFERENCES members (member_id),
    FOREIGN KEY (session_id) REFERENCES sessions (session_id)
);
