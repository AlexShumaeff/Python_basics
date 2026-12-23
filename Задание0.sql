CREATE DATABASE gradebook
    WITH
    OWNER = postgres
    ENCODING = 'UTF8'
    LC_COLLATE = 'Russian_Russia.1251'
    LC_CTYPE = 'Russian_Russia.1251'
    TABLESPACE = pg_default
    CONNECTION LIMIT = -1
    IS_TEMPLATE = False;

\connect gradebook

CREATE SCHEMA guide AUTHORIZATION postgres;
CREATE SCHEMA core AUTHORIZATION postgres;
CREATE SCHEMA log_g AUTHORIZATION postgres;


-- СПРАВОЧНИКИ --

-- Создаем справочники --

CREATE TABLE guide.roles (
    id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
    role_name VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE guide.types_tasks (
    id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
	type_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE guide.task_statuses (
    id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
	status_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE guide.attendance_statuses (
    id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
	status_name VARCHAR(50) NOT NULL UNIQUE
);

-- Настраиваем справочники --

INSERT INTO guide.roles (role_name) VALUES ('Преподаватель'), ('Студент');
INSERT INTO guide.attendance_statuses (status_name) VALUES ('Присутствовал'), ('Отсутствовал');
INSERT INTO guide.task_statuses (status_name) VALUES ('Сдано, ожидает проверки'), ('На доработку'), ('Принято');
INSERT INTO guide.types_tasks (type_name) VALUES ('Задание'), ('Лабораторная работа'), ('Тест'), ('Курсовая работа');


-- ОСНОВНЫЕ ТАБЛИЦЫ

-- Пользователи (студенты, преподаватели и прочие)
CREATE TABLE core.users (
    id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
    full_name text NOT NULL,
    email text UNIQUE NOT NULL,
    password_hash text NOT NULL,
    role_id int NOT NULL REFERENCES guide.roles(id),
    created_at timestamptz NOT NULL DEFAULT now()
);

-- И, раз уж мы написали 'email text UNIQUE', поддержим UNIQUE
CREATE OR REPLACE FUNCTION core.normalize_email() RETURNS TRIGGER AS $$
BEGIN
    NEW.email := LOWER(NEW.email);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_email BEFORE INSERT OR UPDATE ON core.users
FOR EACH ROW EXECUTE FUNCTION core.normalize_email();

-- Занятия --
CREATE TABLE core.lessons (
    id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
    lesson_date date NOT NULL,
    topic text
);

-- Задания --
CREATE TABLE core.tasks (
    id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
    lesson_id int REFERENCES core.lessons(id),
    title text NOT NULL,
    description text,
    typ_id int NOT NULL REFERENCES guide.types_tasks(id),
    additional_url text,
    due_at      timestamptz, -- дедлайн
    created_by  int NOT NULL REFERENCES core.users(id),
    created_at  timestamptz NOT NULL DEFAULT now()
);


-- Посещаемость --
CREATE TABLE attendance (
    lesson_id  int NOT NULL REFERENCES core.lessons(id) ON DELETE CASCADE,
    student_id int NOT NULL REFERENCES core.users(id) ON DELETE CASCADE,
    status_id  int NOT NULL REFERENCES guide.attendance_statuses(id),
    marked_by  int REFERENCES core.users(id),
    marked_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (lesson_id, student_id)
);

-- Учебный процесс --
CREATE TABLE core.education_process (
    id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
    task_id int NOT NULL REFERENCES core.tasks(id),
    status_id int NOT NULL REFERENCES guide.task_statuses(id),
    -- Поля, заполняемые студентом
    student_id int NOT NULL REFERENCES core.users(id),
    response text, -- текст ответа / ссылка на файл
    response_url text,
    submitted_at timestamptz,
    -- Поля, заполняемые преподавателем
    grade smallint,
    feedback text,
    graded_at timestamptz
);

-- лог --
CREATE TABLE log_g.edu_log (
    id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1) PRIMARY KEY,
    j_date timestamptz,
    j_object text,
    j_id int,
    j_event text,
    j_info text
);	

