-- Cinema coursework demo. Restore with psql into an empty database.

-- From the repo root (PostgreSQL 18):

-- createdb -U postgres -E UTF8 cinema_restore

-- psql -X -U postgres -d cinema_restore -v ON_ERROR_STOP=1 --single-transaction -f database/project.sql

-- Customer contact fields are replaced. Booking history and prices remain.

CREATE EXTENSION IF NOT EXISTS btree_gist;

--
-- PostgreSQL database dump
--

\restrict KlPsjYphShvL6ocIA91aNPwL8rNqHKo5dtbplH1WTldUrjH9gJYBkDFoIQh6Cyr

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA IF NOT EXISTS public;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: bookings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bookings (
    booking_id integer NOT NULL,
    customer_id integer NOT NULL,
    booked_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    CONSTRAINT bookings_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'confirmed'::character varying, 'cancelled'::character varying])::text[])))
);


--
-- Name: bookings_booking_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.bookings ALTER COLUMN booking_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.bookings_booking_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: customers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.customers (
    customer_id integer NOT NULL,
    full_name character varying(100) NOT NULL,
    email character varying(120) NOT NULL,
    phone character varying(20),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: customers_customer_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.customers ALTER COLUMN customer_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.customers_customer_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: genres; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.genres (
    genre_id integer NOT NULL,
    name character varying(50) NOT NULL
);


--
-- Name: genres_genre_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.genres ALTER COLUMN genre_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.genres_genre_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: halls; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.halls (
    hall_id integer NOT NULL,
    name character varying(50) NOT NULL
);


--
-- Name: halls_hall_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.halls ALTER COLUMN hall_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.halls_hall_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: movies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.movies (
    movie_id integer NOT NULL,
    title character varying(200) NOT NULL,
    duration_minutes integer NOT NULL,
    release_date date,
    age_limit integer DEFAULT 0 NOT NULL,
    CONSTRAINT movies_age_limit_check CHECK ((age_limit = ANY (ARRAY[0, 6, 12, 16, 18]))),
    CONSTRAINT movies_duration_minutes_check CHECK (((duration_minutes >= 1) AND (duration_minutes <= 400)))
);


--
-- Name: screenings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.screenings (
    screening_id integer NOT NULL,
    movie_id integer NOT NULL,
    hall_id integer NOT NULL,
    starts_at timestamp without time zone NOT NULL,
    ends_at timestamp without time zone NOT NULL,
    ticket_price numeric(10,2) NOT NULL,
    CONSTRAINT chk_screenings_time CHECK ((ends_at > starts_at)),
    CONSTRAINT screenings_ticket_price_check CHECK ((ticket_price > (0)::numeric))
);


--
-- Name: tickets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tickets (
    ticket_id integer NOT NULL,
    booking_id integer NOT NULL,
    screening_id integer NOT NULL,
    seat_id integer NOT NULL,
    hall_id integer NOT NULL,
    price numeric(10,2) NOT NULL,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    CONSTRAINT tickets_price_check CHECK ((price >= (0)::numeric)),
    CONSTRAINT tickets_status_check CHECK (((status)::text = ANY ((ARRAY['active'::character varying, 'cancelled'::character varying])::text[])))
);


--
-- Name: lesson_movie_sales; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.lesson_movie_sales AS
 SELECT m.movie_id,
    m.title AS movie_title,
    count(t.ticket_id) FILTER (WHERE (((t.status)::text = 'active'::text) AND ((b.status)::text = 'confirmed'::text))) AS tickets_sold,
    COALESCE(sum(t.price) FILTER (WHERE (((t.status)::text = 'active'::text) AND ((b.status)::text = 'confirmed'::text))), (0)::numeric) AS revenue
   FROM (((public.movies m
     LEFT JOIN public.screenings sc ON ((sc.movie_id = m.movie_id)))
     LEFT JOIN public.tickets t ON ((t.screening_id = sc.screening_id)))
     LEFT JOIN public.bookings b ON ((b.booking_id = t.booking_id)))
  GROUP BY m.movie_id, m.title;


--
-- Name: lesson_screening_schedule; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.lesson_screening_schedule AS
 SELECT sc.screening_id,
    m.title AS movie_title,
    h.name AS hall_name,
    sc.starts_at,
    sc.ends_at,
    sc.ticket_price,
        CASE
            WHEN (sc.ticket_price >= (3000)::numeric) THEN 'Premium'::text
            ELSE 'Standard'::text
        END AS price_category
   FROM ((public.screenings sc
     JOIN public.movies m ON ((m.movie_id = sc.movie_id)))
     JOIN public.halls h ON ((h.hall_id = sc.hall_id)));


--
-- Name: movie_genres; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.movie_genres (
    movie_id integer NOT NULL,
    genre_id integer NOT NULL
);


--
-- Name: movies_movie_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.movies ALTER COLUMN movie_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.movies_movie_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: payments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payments (
    payment_id integer NOT NULL,
    booking_id integer NOT NULL,
    amount numeric(10,2) NOT NULL,
    method character varying(20) DEFAULT 'card'::character varying NOT NULL,
    paid_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT payments_amount_check CHECK ((amount > (0)::numeric)),
    CONSTRAINT payments_method_check CHECK (((method)::text = ANY ((ARRAY['card'::character varying, 'cash'::character varying, 'kaspi'::character varying])::text[])))
);


--
-- Name: payments_payment_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.payments ALTER COLUMN payment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.payments_payment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: rakurs_booking_holds; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rakurs_booking_holds (
    booking_id integer NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    token_hash character varying(64) NOT NULL,
    cancel_reason character varying(16),
    cancelled_at timestamp with time zone,
    CONSTRAINT rakurs_booking_holds_cancel_reason_check CHECK (((cancel_reason)::text = ANY ((ARRAY['expired'::character varying, 'cancelled'::character varying])::text[])))
);


--
-- Name: rakurs_movie_details; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rakurs_movie_details (
    movie_id integer NOT NULL,
    display_title character varying(200),
    genre character varying(60),
    description text,
    poster_url text
);


--
-- Name: rakurs_payment_checks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rakurs_payment_checks (
    booking_id integer NOT NULL,
    reference character varying(160) NOT NULL,
    checked_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: rakurs_ticket_passes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rakurs_ticket_passes (
    ticket_id integer NOT NULL,
    code uuid DEFAULT gen_random_uuid() NOT NULL,
    admitted_at timestamp with time zone
);


--
-- Name: screening_schedule; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.screening_schedule AS
 SELECT sc.screening_id,
    m.title,
    h.name AS hall,
    sc.starts_at,
    sc.ends_at,
    sc.ticket_price
   FROM ((public.screenings sc
     JOIN public.movies m ON ((m.movie_id = sc.movie_id)))
     JOIN public.halls h ON ((h.hall_id = sc.hall_id)));


--
-- Name: screenings_screening_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.screenings ALTER COLUMN screening_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.screenings_screening_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: seats; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.seats (
    seat_id integer NOT NULL,
    hall_id integer NOT NULL,
    row_number integer NOT NULL,
    seat_number integer NOT NULL,
    seat_type character varying(20) DEFAULT 'standard'::character varying NOT NULL,
    CONSTRAINT seats_row_number_check CHECK ((row_number > 0)),
    CONSTRAINT seats_seat_number_check CHECK ((seat_number > 0)),
    CONSTRAINT seats_seat_type_check CHECK (((seat_type)::text = ANY ((ARRAY['standard'::character varying, 'vip'::character varying])::text[])))
);


--
-- Name: seats_seat_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.seats ALTER COLUMN seat_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.seats_seat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: tickets_ticket_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.tickets ALTER COLUMN ticket_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.tickets_ticket_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- PostgreSQL database dump complete
--

\unrestrict KlPsjYphShvL6ocIA91aNPwL8rNqHKo5dtbplH1WTldUrjH9gJYBkDFoIQh6Cyr



INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('1', 'Inception', '148', '2010-07-16', '12');
INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('2', 'The Dark Knight', '152', '2008-07-18', '16');
INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('3', 'Interstellar', '169', '2014-11-07', '12');
INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('4', 'Coco', '105', '2017-11-22', '0');
INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('5', 'The Lion King', '88', '1994-06-24', '0');
INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('6', 'Dune: Part Two', '166', '2024-03-01', '12');
INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('7', 'Joker', '122', '2019-10-04', '18');
INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('8', 'Toy Story', '81', '1995-11-22', '0');
INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('9', 'The Grand Budapest Hotel', '99', '2014-03-28', '16');
INSERT INTO public.movies (movie_id, title, duration_minutes, release_date, age_limit) OVERRIDING SYSTEM VALUE VALUES ('10', 'Tomiris', '156', '2019-09-26', '16');
SELECT pg_catalog.setval(pg_catalog.pg_get_serial_sequence('public.movies', 'movie_id'), max(movie_id), true) FROM public.movies HAVING max(movie_id) IS NOT NULL;

INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('1', 'Action');
INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('2', 'Adventure');
INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('3', 'Animation');
INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('4', 'Comedy');
INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('5', 'Crime');
INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('6', 'Drama');
INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('7', 'Family');
INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('8', 'Sci-Fi');
INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('9', 'Thriller');
INSERT INTO public.genres (genre_id, name) OVERRIDING SYSTEM VALUE VALUES ('10', 'Horror');
SELECT pg_catalog.setval(pg_catalog.pg_get_serial_sequence('public.genres', 'genre_id'), max(genre_id), true) FROM public.genres HAVING max(genre_id) IS NOT NULL;

INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('1', '8');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('1', '9');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('2', '1');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('2', '5');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('2', '6');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('3', '2');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('3', '6');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('3', '8');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('4', '3');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('4', '7');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('5', '3');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('5', '6');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('5', '7');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('6', '1');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('6', '2');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('6', '8');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('7', '5');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('7', '6');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('7', '9');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('8', '3');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('8', '4');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('8', '7');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('9', '4');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('9', '5');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('10', '1');
INSERT INTO public.movie_genres (movie_id, genre_id) VALUES ('10', '6');

INSERT INTO public.halls (hall_id, name) OVERRIDING SYSTEM VALUE VALUES ('1', 'Hall 1');
INSERT INTO public.halls (hall_id, name) OVERRIDING SYSTEM VALUE VALUES ('2', 'Hall 2');
INSERT INTO public.halls (hall_id, name) OVERRIDING SYSTEM VALUE VALUES ('3', 'VIP Hall');
INSERT INTO public.halls (hall_id, name) OVERRIDING SYSTEM VALUE VALUES ('4', 'Hall 3');
SELECT pg_catalog.setval(pg_catalog.pg_get_serial_sequence('public.halls', 'hall_id'), max(hall_id), true) FROM public.halls HAVING max(hall_id) IS NOT NULL;

INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('1', '1', '1', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('2', '1', '1', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('3', '1', '1', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('4', '1', '1', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('5', '1', '1', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('6', '1', '1', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('7', '1', '1', '7', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('8', '1', '1', '8', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('9', '1', '2', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('10', '1', '2', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('11', '1', '2', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('12', '1', '2', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('13', '1', '2', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('14', '1', '2', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('15', '1', '2', '7', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('16', '1', '2', '8', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('17', '1', '3', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('18', '1', '3', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('19', '1', '3', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('20', '1', '3', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('21', '1', '3', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('22', '1', '3', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('23', '1', '3', '7', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('24', '1', '3', '8', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('25', '1', '4', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('26', '1', '4', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('27', '1', '4', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('28', '1', '4', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('29', '1', '4', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('30', '1', '4', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('31', '1', '4', '7', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('32', '1', '4', '8', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('33', '1', '5', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('34', '1', '5', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('35', '1', '5', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('36', '1', '5', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('37', '1', '5', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('38', '1', '5', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('39', '1', '5', '7', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('40', '1', '5', '8', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('41', '2', '1', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('42', '2', '1', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('43', '2', '1', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('44', '2', '1', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('45', '2', '1', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('46', '2', '1', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('47', '2', '1', '7', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('48', '2', '1', '8', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('49', '2', '2', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('50', '2', '2', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('51', '2', '2', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('52', '2', '2', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('53', '2', '2', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('54', '2', '2', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('55', '2', '2', '7', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('56', '2', '2', '8', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('57', '2', '3', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('58', '2', '3', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('59', '2', '3', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('60', '2', '3', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('61', '2', '3', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('62', '2', '3', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('63', '2', '3', '7', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('64', '2', '3', '8', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('65', '2', '4', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('66', '2', '4', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('67', '2', '4', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('68', '2', '4', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('69', '2', '4', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('70', '2', '4', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('71', '2', '4', '7', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('72', '2', '4', '8', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('73', '3', '1', '1', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('74', '3', '1', '2', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('75', '3', '1', '3', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('76', '3', '1', '4', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('77', '3', '1', '5', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('78', '3', '2', '1', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('79', '3', '2', '2', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('80', '3', '2', '3', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('81', '3', '2', '4', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('82', '3', '2', '5', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('83', '3', '3', '1', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('84', '3', '3', '2', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('85', '3', '3', '3', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('86', '3', '3', '4', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('87', '3', '3', '5', 'vip');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('88', '4', '1', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('89', '4', '1', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('90', '4', '1', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('91', '4', '1', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('92', '4', '1', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('93', '4', '1', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('94', '4', '2', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('95', '4', '2', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('96', '4', '2', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('97', '4', '2', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('98', '4', '2', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('99', '4', '2', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('100', '4', '3', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('101', '4', '3', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('102', '4', '3', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('103', '4', '3', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('104', '4', '3', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('105', '4', '3', '6', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('106', '4', '4', '1', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('107', '4', '4', '2', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('108', '4', '4', '3', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('109', '4', '4', '4', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('110', '4', '4', '5', 'standard');
INSERT INTO public.seats (seat_id, hall_id, row_number, seat_number, seat_type) OVERRIDING SYSTEM VALUE VALUES ('111', '4', '4', '6', 'standard');
SELECT pg_catalog.setval(pg_catalog.pg_get_serial_sequence('public.seats', 'seat_id'), max(seat_id), true) FROM public.seats HAVING max(seat_id) IS NOT NULL;

INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('1', '1', '1', '2026-10-01 10:00:00', '2026-10-01 12:28:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('2', '1', '2', '2026-10-01 10:00:00', '2026-10-01 12:28:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('3', '1', '3', '2026-10-01 10:00:00', '2026-10-01 12:28:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('4', '2', '1', '2026-10-02 10:00:00', '2026-10-02 12:32:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('5', '2', '2', '2026-10-02 10:00:00', '2026-10-02 12:32:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('6', '2', '3', '2026-10-02 10:00:00', '2026-10-02 12:32:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('7', '3', '1', '2026-10-03 10:00:00', '2026-10-03 12:49:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('8', '3', '2', '2026-10-03 10:00:00', '2026-10-03 12:49:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('9', '3', '3', '2026-10-03 10:00:00', '2026-10-03 12:49:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('10', '4', '1', '2026-10-04 10:00:00', '2026-10-04 11:45:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('11', '4', '2', '2026-10-04 10:00:00', '2026-10-04 11:45:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('12', '4', '3', '2026-10-04 10:00:00', '2026-10-04 11:45:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('13', '5', '1', '2026-10-05 10:00:00', '2026-10-05 11:28:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('14', '5', '2', '2026-10-05 10:00:00', '2026-10-05 11:28:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('15', '5', '3', '2026-10-05 10:00:00', '2026-10-05 11:28:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('16', '6', '1', '2026-10-06 10:00:00', '2026-10-06 12:46:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('17', '6', '2', '2026-10-06 10:00:00', '2026-10-06 12:46:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('18', '6', '3', '2026-10-06 10:00:00', '2026-10-06 12:46:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('19', '7', '1', '2026-10-07 10:00:00', '2026-10-07 12:02:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('20', '7', '2', '2026-10-07 10:00:00', '2026-10-07 12:02:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('21', '7', '3', '2026-10-07 10:00:00', '2026-10-07 12:02:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('22', '8', '1', '2026-10-08 10:00:00', '2026-10-08 11:21:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('23', '8', '2', '2026-10-08 10:00:00', '2026-10-08 11:21:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('24', '8', '3', '2026-10-08 10:00:00', '2026-10-08 11:21:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('25', '9', '1', '2026-10-09 10:00:00', '2026-10-09 11:39:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('26', '9', '2', '2026-10-09 10:00:00', '2026-10-09 11:39:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('27', '9', '3', '2026-10-09 10:00:00', '2026-10-09 11:39:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('28', '10', '1', '2026-10-10 10:00:00', '2026-10-10 12:36:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('29', '10', '2', '2026-10-10 10:00:00', '2026-10-10 12:36:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('30', '10', '3', '2026-10-10 10:00:00', '2026-10-10 12:36:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('35', '1', '1', '2026-11-11 10:00:00', '2026-11-11 12:28:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('36', '1', '2', '2026-11-11 10:00:00', '2026-11-11 12:28:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('37', '1', '3', '2026-11-11 10:00:00', '2026-11-11 12:28:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('38', '2', '1', '2026-11-12 10:00:00', '2026-11-12 12:32:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('39', '2', '2', '2026-11-12 10:00:00', '2026-11-12 12:32:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('40', '2', '3', '2026-11-12 10:00:00', '2026-11-12 12:32:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('41', '3', '1', '2026-11-13 10:00:00', '2026-11-13 12:49:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('42', '3', '2', '2026-11-13 10:00:00', '2026-11-13 12:49:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('43', '3', '3', '2026-11-13 10:00:00', '2026-11-13 12:49:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('44', '4', '1', '2026-11-14 10:00:00', '2026-11-14 11:45:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('45', '4', '2', '2026-11-14 10:00:00', '2026-11-14 11:45:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('46', '4', '3', '2026-11-14 10:00:00', '2026-11-14 11:45:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('47', '5', '1', '2026-11-15 10:00:00', '2026-11-15 11:28:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('48', '5', '2', '2026-11-15 10:00:00', '2026-11-15 11:28:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('49', '5', '3', '2026-11-15 10:00:00', '2026-11-15 11:28:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('50', '6', '1', '2026-11-16 10:00:00', '2026-11-16 12:46:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('51', '6', '2', '2026-11-16 10:00:00', '2026-11-16 12:46:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('52', '6', '3', '2026-11-16 10:00:00', '2026-11-16 12:46:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('53', '7', '1', '2026-11-17 10:00:00', '2026-11-17 12:02:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('54', '7', '2', '2026-11-17 10:00:00', '2026-11-17 12:02:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('55', '7', '3', '2026-11-17 10:00:00', '2026-11-17 12:02:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('56', '8', '1', '2026-11-18 10:00:00', '2026-11-18 11:21:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('57', '8', '2', '2026-11-18 10:00:00', '2026-11-18 11:21:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('58', '8', '3', '2026-11-18 10:00:00', '2026-11-18 11:21:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('59', '9', '1', '2026-11-19 10:00:00', '2026-11-19 11:39:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('60', '9', '2', '2026-11-19 10:00:00', '2026-11-19 11:39:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('61', '9', '3', '2026-11-19 10:00:00', '2026-11-19 11:39:00', '3500.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('62', '10', '1', '2026-11-20 10:00:00', '2026-11-20 12:36:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('63', '10', '2', '2026-11-20 10:00:00', '2026-11-20 12:36:00', '2000.00');
INSERT INTO public.screenings (screening_id, movie_id, hall_id, starts_at, ends_at, ticket_price) OVERRIDING SYSTEM VALUE VALUES ('64', '10', '3', '2026-11-20 10:00:00', '2026-11-20 12:36:00', '3500.00');
SELECT pg_catalog.setval(pg_catalog.pg_get_serial_sequence('public.screenings', 'screening_id'), max(screening_id), true) FROM public.screenings HAVING max(screening_id) IS NOT NULL;

INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('1', 'Demo 1', 'demo1@example.invalid', NULL, '2026-09-01 09:15:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('2', 'Demo 2', 'demo2@example.invalid', NULL, '2026-09-01 12:40:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('3', 'Demo 3', 'demo3@example.invalid', NULL, '2026-09-02 10:05:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('4', 'Demo 4', 'demo4@example.invalid', NULL, '2026-09-02 18:20:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('5', 'Demo 5', 'demo5@example.invalid', NULL, '2026-09-03 11:30:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('6', 'Demo 6', 'demo6@example.invalid', NULL, '2026-09-03 20:10:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('7', 'Demo 7', 'demo7@example.invalid', NULL, '2026-09-04 08:45:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('8', 'Demo 8', 'demo8@example.invalid', NULL, '2026-09-04 14:00:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('9', 'Demo 9', 'demo9@example.invalid', NULL, '2026-09-05 16:25:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('10', 'Demo 10', 'demo10@example.invalid', NULL, '2026-09-06 10:10:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('11', 'Demo 11', 'demo11@example.invalid', NULL, '2026-09-06 19:35:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('12', 'Demo 12', 'demo12@example.invalid', NULL, '2026-09-07 13:50:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('13', 'Demo 13', 'demo13@example.invalid', NULL, '2026-09-08 09:00:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('14', 'Demo 14', 'demo14@example.invalid', NULL, '2026-09-08 21:15:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('15', 'Demo 15', 'demo15@example.invalid', NULL, '2026-09-09 12:20:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('16', 'Demo 16', 'demo16@example.invalid', NULL, '2026-09-10 17:45:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('17', 'Demo 17', 'demo17@example.invalid', NULL, '2026-09-11 10:30:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('18', 'Demo 18', 'demo18@example.invalid', NULL, '2026-09-11 15:55:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('19', 'Demo 19', 'demo19@example.invalid', NULL, '2026-09-12 11:05:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('20', 'Demo 20', 'demo20@example.invalid', NULL, '2026-09-13 18:40:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('21', 'Demo 21', 'demo21@example.invalid', NULL, '2026-09-14 09:25:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('22', 'Demo 22', 'demo22@example.invalid', NULL, '2026-09-15 14:10:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('23', 'Demo 23', 'demo23@example.invalid', NULL, '2026-09-16 20:00:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('24', 'Demo 24', 'demo24@example.invalid', NULL, '2026-09-17 10:45:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('25', 'Demo 25', 'demo25@example.invalid', NULL, '2026-09-18 13:35:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('26', 'Demo 26', 'demo26@example.invalid', NULL, '2026-09-19 16:15:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('27', 'Demo 27', 'demo27@example.invalid', NULL, '2026-09-20 11:50:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('28', 'Demo 28', 'demo28@example.invalid', NULL, '2026-09-21 19:05:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('29', 'Demo 29', 'demo29@example.invalid', NULL, '2026-09-22 08:30:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('30', 'Demo 30', 'demo30@example.invalid', NULL, '2026-09-23 15:20:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('31', 'Demo 31', 'demo31@example.invalid', NULL, '2026-09-24 12:00:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('32', 'Demo 32', 'demo32@example.invalid', NULL, '2026-09-25 17:30:00');
INSERT INTO public.customers (customer_id, full_name, email, phone, created_at) OVERRIDING SYSTEM VALUE VALUES ('35', 'Demo 35', 'demo35@example.invalid', NULL, '2026-11-07 22:47:53.252165');
SELECT pg_catalog.setval(pg_catalog.pg_get_serial_sequence('public.customers', 'customer_id'), max(customer_id), true) FROM public.customers HAVING max(customer_id) IS NOT NULL;

INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('1', '1', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('2', '2', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('3', '3', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('4', '4', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('5', '5', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('6', '6', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('7', '7', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('8', '8', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('9', '9', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('10', '10', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('11', '11', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('12', '12', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('13', '13', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('14', '14', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('15', '15', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('16', '16', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('17', '17', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('18', '18', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('19', '19', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('20', '20', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('21', '21', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('22', '22', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('23', '23', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('24', '24', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('25', '25', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('26', '26', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('27', '27', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('28', '28', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('29', '29', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('30', '30', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('31', '1', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('32', '2', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('33', '3', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('34', '4', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('35', '5', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('36', '6', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('37', '7', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('38', '8', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('39', '9', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('40', '10', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('41', '11', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('42', '12', '2026-10-21 13:22:27.802467', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('45', '35', '2026-11-07 22:47:53.252165', 'pending');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('46', '35', '2026-11-07 23:03:09.837051', 'confirmed');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('47', '35', '2026-11-07 23:18:18.089918', 'cancelled');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('48', '35', '2026-11-07 23:33:39.576787', 'cancelled');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('49', '35', '2026-11-11 13:39:23.047571', 'cancelled');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('50', '35', '2026-11-11 13:54:00.132072', 'cancelled');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('51', '35', '2026-11-11 13:54:29.862744', 'cancelled');
INSERT INTO public.bookings (booking_id, customer_id, booked_at, status) OVERRIDING SYSTEM VALUE VALUES ('52', '35', '2026-11-11 13:55:00.586628', 'cancelled');
SELECT pg_catalog.setval(pg_catalog.pg_get_serial_sequence('public.bookings', 'booking_id'), max(booking_id), true) FROM public.bookings HAVING max(booking_id) IS NOT NULL;

INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('1', '1', '1', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('2', '2', '2', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('3', '3', '3', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('4', '4', '4', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('5', '5', '5', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('6', '6', '6', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('7', '7', '7', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('8', '8', '8', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('9', '9', '9', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('10', '10', '10', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('11', '11', '11', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('12', '12', '12', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('13', '13', '13', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('14', '14', '14', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('15', '15', '15', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('16', '16', '16', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('17', '17', '17', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('18', '18', '18', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('19', '19', '19', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('20', '20', '20', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('21', '21', '21', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('22', '22', '22', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('23', '23', '23', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('24', '24', '24', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('25', '25', '25', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('26', '26', '26', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('27', '27', '27', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('28', '28', '28', '1', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('29', '29', '29', '41', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('30', '30', '30', '73', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('31', '31', '1', '2', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('32', '31', '1', '3', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('33', '32', '2', '42', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('34', '32', '2', '43', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('35', '33', '3', '74', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('36', '33', '3', '75', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('37', '34', '4', '2', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('38', '34', '4', '3', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('39', '35', '5', '42', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('40', '35', '5', '43', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('41', '36', '6', '74', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('42', '36', '6', '75', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('43', '37', '7', '2', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('44', '37', '7', '3', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('45', '38', '8', '42', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('46', '38', '8', '43', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('47', '39', '9', '74', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('48', '39', '9', '75', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('49', '40', '10', '2', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('50', '40', '10', '3', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('51', '41', '11', '42', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('52', '41', '11', '43', '2', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('53', '42', '12', '74', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('54', '42', '12', '75', '3', '3500.00', 'cancelled');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('58', '45', '1', '4', '1', '2000.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('59', '46', '18', '74', '3', '3500.00', 'active');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('60', '47', '25', '2', '1', '2000.00', 'cancelled');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('61', '48', '7', '4', '1', '2000.00', 'cancelled');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('62', '49', '41', '1', '1', '2000.00', 'cancelled');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('63', '50', '43', '87', '3', '3500.00', 'cancelled');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('64', '51', '43', '86', '3', '3500.00', 'cancelled');
INSERT INTO public.tickets (ticket_id, booking_id, screening_id, seat_id, hall_id, price, status) OVERRIDING SYSTEM VALUE VALUES ('65', '52', '43', '85', '3', '3500.00', 'cancelled');
SELECT pg_catalog.setval(pg_catalog.pg_get_serial_sequence('public.tickets', 'ticket_id'), max(ticket_id), true) FROM public.tickets HAVING max(ticket_id) IS NOT NULL;

INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('1', '1', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('2', '2', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('3', '3', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('4', '4', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('5', '5', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('6', '6', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('7', '7', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('8', '8', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('9', '9', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('10', '10', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('11', '11', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('12', '12', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('13', '13', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('14', '14', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('15', '15', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('16', '16', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('17', '17', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('18', '18', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('19', '19', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('20', '20', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('21', '21', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('22', '22', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('23', '23', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('24', '24', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('25', '25', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('26', '26', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('27', '27', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('28', '28', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('29', '29', '2000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('30', '30', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('31', '31', '4000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('32', '32', '4000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('33', '33', '7000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('34', '34', '4000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('35', '35', '4000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('36', '36', '7000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('37', '37', '4000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('38', '38', '4000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('39', '39', '7000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('40', '40', '4000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('41', '41', '4000.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('42', '42', '3500.00', 'card', '2026-10-21 13:22:27.802467');
INSERT INTO public.payments (payment_id, booking_id, amount, method, paid_at) OVERRIDING SYSTEM VALUE VALUES ('43', '46', '3500.00', 'cash', '2026-11-07 23:33:02.493177');
SELECT pg_catalog.setval(pg_catalog.pg_get_serial_sequence('public.payments', 'payment_id'), max(payment_id), true) FROM public.payments HAVING max(payment_id) IS NOT NULL;

--
-- PostgreSQL database dump
--

\restrict khyoU9MoNQ6B6JTmovePANJTqnaPxsSL6ao8mD7YmjlGn9scaZ48LRBzSeGEtDz

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

--
-- Name: bookings bookings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT bookings_pkey PRIMARY KEY (booking_id);


--
-- Name: customers customers_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_email_key UNIQUE (email);


--
-- Name: customers customers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_pkey PRIMARY KEY (customer_id);


--
-- Name: genres genres_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.genres
    ADD CONSTRAINT genres_name_key UNIQUE (name);


--
-- Name: genres genres_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.genres
    ADD CONSTRAINT genres_pkey PRIMARY KEY (genre_id);


--
-- Name: halls halls_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.halls
    ADD CONSTRAINT halls_name_key UNIQUE (name);


--
-- Name: halls halls_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.halls
    ADD CONSTRAINT halls_pkey PRIMARY KEY (hall_id);


--
-- Name: movie_genres movie_genres_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movie_genres
    ADD CONSTRAINT movie_genres_pkey PRIMARY KEY (movie_id, genre_id);


--
-- Name: movies movies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movies
    ADD CONSTRAINT movies_pkey PRIMARY KEY (movie_id);


--
-- Name: payments payments_booking_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_booking_id_key UNIQUE (booking_id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (payment_id);


--
-- Name: rakurs_booking_holds rakurs_booking_holds_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rakurs_booking_holds
    ADD CONSTRAINT rakurs_booking_holds_pkey PRIMARY KEY (booking_id);


--
-- Name: rakurs_movie_details rakurs_movie_details_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rakurs_movie_details
    ADD CONSTRAINT rakurs_movie_details_pkey PRIMARY KEY (movie_id);


--
-- Name: rakurs_payment_checks rakurs_payment_checks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rakurs_payment_checks
    ADD CONSTRAINT rakurs_payment_checks_pkey PRIMARY KEY (booking_id);


--
-- Name: rakurs_ticket_passes rakurs_ticket_passes_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rakurs_ticket_passes
    ADD CONSTRAINT rakurs_ticket_passes_code_key UNIQUE (code);


--
-- Name: rakurs_ticket_passes rakurs_ticket_passes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rakurs_ticket_passes
    ADD CONSTRAINT rakurs_ticket_passes_pkey PRIMARY KEY (ticket_id);


--
-- Name: screenings screenings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.screenings
    ADD CONSTRAINT screenings_pkey PRIMARY KEY (screening_id);


--
-- Name: seats seats_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seats
    ADD CONSTRAINT seats_pkey PRIMARY KEY (seat_id);


--
-- Name: tickets tickets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tickets
    ADD CONSTRAINT tickets_pkey PRIMARY KEY (ticket_id);


--
-- Name: screenings uq_screenings_hall_start; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.screenings
    ADD CONSTRAINT uq_screenings_hall_start UNIQUE (hall_id, starts_at);


--
-- Name: screenings uq_screenings_id_hall; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.screenings
    ADD CONSTRAINT uq_screenings_id_hall UNIQUE (screening_id, hall_id);


--
-- Name: seats uq_seats_position; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seats
    ADD CONSTRAINT uq_seats_position UNIQUE (hall_id, row_number, seat_number);


--
-- Name: seats uq_seats_seat_hall; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seats
    ADD CONSTRAINT uq_seats_seat_hall UNIQUE (seat_id, hall_id);


--
-- Name: tickets uq_tickets_screening_seat; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tickets
    ADD CONSTRAINT uq_tickets_screening_seat UNIQUE (screening_id, seat_id);


--
-- Name: idx_bookings_customer; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_bookings_customer ON public.bookings USING btree (customer_id);


--
-- Name: idx_screenings_movie_starts; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_screenings_movie_starts ON public.screenings USING btree (movie_id, starts_at);


--
-- Name: bookings fk_bookings_customer; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bookings
    ADD CONSTRAINT fk_bookings_customer FOREIGN KEY (customer_id) REFERENCES public.customers(customer_id) ON DELETE RESTRICT;


--
-- Name: movie_genres fk_mg_genre; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movie_genres
    ADD CONSTRAINT fk_mg_genre FOREIGN KEY (genre_id) REFERENCES public.genres(genre_id) ON DELETE CASCADE;


--
-- Name: movie_genres fk_mg_movie; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.movie_genres
    ADD CONSTRAINT fk_mg_movie FOREIGN KEY (movie_id) REFERENCES public.movies(movie_id) ON DELETE CASCADE;


--
-- Name: payments fk_payments_booking; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_payments_booking FOREIGN KEY (booking_id) REFERENCES public.bookings(booking_id) ON DELETE RESTRICT;


--
-- Name: screenings fk_screenings_hall; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.screenings
    ADD CONSTRAINT fk_screenings_hall FOREIGN KEY (hall_id) REFERENCES public.halls(hall_id) ON DELETE RESTRICT;


--
-- Name: screenings fk_screenings_movie; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.screenings
    ADD CONSTRAINT fk_screenings_movie FOREIGN KEY (movie_id) REFERENCES public.movies(movie_id) ON DELETE RESTRICT;


--
-- Name: seats fk_seats_hall; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.seats
    ADD CONSTRAINT fk_seats_hall FOREIGN KEY (hall_id) REFERENCES public.halls(hall_id) ON DELETE CASCADE;


--
-- Name: tickets fk_tickets_booking; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tickets
    ADD CONSTRAINT fk_tickets_booking FOREIGN KEY (booking_id) REFERENCES public.bookings(booking_id) ON DELETE CASCADE;


--
-- Name: tickets fk_tickets_screening; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tickets
    ADD CONSTRAINT fk_tickets_screening FOREIGN KEY (screening_id, hall_id) REFERENCES public.screenings(screening_id, hall_id) ON DELETE RESTRICT;


--
-- Name: tickets fk_tickets_seat; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tickets
    ADD CONSTRAINT fk_tickets_seat FOREIGN KEY (seat_id, hall_id) REFERENCES public.seats(seat_id, hall_id) ON DELETE RESTRICT;


--
-- Name: rakurs_booking_holds rakurs_booking_holds_booking_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rakurs_booking_holds
    ADD CONSTRAINT rakurs_booking_holds_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES public.bookings(booking_id) ON DELETE RESTRICT;


--
-- Name: rakurs_movie_details rakurs_movie_details_movie_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rakurs_movie_details
    ADD CONSTRAINT rakurs_movie_details_movie_id_fkey FOREIGN KEY (movie_id) REFERENCES public.movies(movie_id);


--
-- Name: rakurs_payment_checks rakurs_payment_checks_booking_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rakurs_payment_checks
    ADD CONSTRAINT rakurs_payment_checks_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES public.bookings(booking_id);


--
-- Name: rakurs_ticket_passes rakurs_ticket_passes_ticket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.rakurs_ticket_passes
    ADD CONSTRAINT rakurs_ticket_passes_ticket_id_fkey FOREIGN KEY (ticket_id) REFERENCES public.tickets(ticket_id);


--
-- PostgreSQL database dump complete
--

\unrestrict khyoU9MoNQ6B6JTmovePANJTqnaPxsSL6ao8mD7YmjlGn9scaZ48LRBzSeGEtDz


