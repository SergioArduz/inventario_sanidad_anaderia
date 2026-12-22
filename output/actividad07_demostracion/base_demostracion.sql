--
-- PostgreSQL database dump
--

-- Dumped from database version 17.5
-- Dumped by pg_dump version 17.5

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

SET default_table_access_method = heap;

--
-- Name: sync_animales; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sync_animales (
    id uuid NOT NULL,
    id_finca_actual uuid NOT NULL,
    id_parto_origen uuid,
    codigo_interno text NOT NULL,
    nombre text,
    arete text,
    sexo text NOT NULL,
    categoria text NOT NULL,
    fecha_nacimiento_ms bigint,
    precision_fecha_nacimiento text NOT NULL,
    updated_at_ms bigint NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    CONSTRAINT sync_animales_updated_at_ms_check CHECK ((updated_at_ms > 0))
);


--
-- Name: sync_asignaciones_finca; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sync_asignaciones_finca (
    id uuid NOT NULL,
    id_finca uuid NOT NULL,
    id_usuario uuid NOT NULL,
    rol_en_finca text NOT NULL,
    fecha_asignacion_ms bigint NOT NULL,
    estado text NOT NULL,
    updated_at_ms bigint NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    CONSTRAINT sync_asignaciones_finca_updated_at_ms_check CHECK ((updated_at_ms > 0))
);


--
-- Name: sync_eventos_reproductivos; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sync_eventos_reproductivos (
    id uuid NOT NULL,
    id_hembra uuid NOT NULL,
    id_finca uuid NOT NULL,
    id_usuario_responsable uuid NOT NULL,
    tipo_evento text NOT NULL,
    fecha_evento_ms bigint NOT NULL,
    precision_fecha text NOT NULL,
    fecha_probable_parto_ms bigint,
    observaciones text,
    updated_at_ms bigint NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    CONSTRAINT sync_eventos_reproductivos_updated_at_ms_check CHECK ((updated_at_ms > 0))
);


--
-- Name: sync_fincas; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sync_fincas (
    id uuid NOT NULL,
    nombre text NOT NULL,
    municipio text NOT NULL,
    comunidad text,
    descripcion text,
    updated_at_ms bigint NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    CONSTRAINT sync_fincas_updated_at_ms_check CHECK ((updated_at_ms > 0))
);


--
-- Name: sync_movimientos_inventario; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sync_movimientos_inventario (
    id uuid NOT NULL,
    id_animal uuid NOT NULL,
    id_finca_origen uuid,
    id_finca_destino uuid,
    id_usuario_responsable uuid NOT NULL,
    tipo_movimiento text NOT NULL,
    fecha_movimiento_ms bigint NOT NULL,
    observaciones text,
    updated_at_ms bigint NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    CONSTRAINT sync_movimientos_inventario_updated_at_ms_check CHECK ((updated_at_ms > 0))
);


--
-- Name: sync_usuarios; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sync_usuarios (
    id uuid NOT NULL,
    nombre text NOT NULL,
    apellido text NOT NULL,
    telefono text,
    estado text NOT NULL,
    rol_general text NOT NULL,
    updated_at_ms bigint NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    CONSTRAINT sync_usuarios_updated_at_ms_check CHECK ((updated_at_ms > 0))
);


--
-- Data for Name: sync_animales; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sync_animales (id, id_finca_actual, id_parto_origen, codigo_interno, nombre, arete, sexo, categoria, fecha_nacimiento_ms, precision_fecha_nacimiento, updated_at_ms, is_deleted) FROM stdin;
9c7398bb-d3b3-4551-957d-9db1a359bd8d	afbe15b4-c836-47ed-b4e0-6db09605afec	\N	DEMO01	Luna Editada	\N	hembra	vaca	\N	desconocida	1797430050356	f
2fc9b133-6869-485c-aa56-9903450ce214	afbe15b4-c836-47ed-b4e0-6db09605afec	\N	DEMO02	Estrella	\N	hembra	vaca	\N	desconocida	1797429998837	f
\.


--
-- Data for Name: sync_asignaciones_finca; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sync_asignaciones_finca (id, id_finca, id_usuario, rol_en_finca, fecha_asignacion_ms, estado, updated_at_ms, is_deleted) FROM stdin;
\.


--
-- Data for Name: sync_eventos_reproductivos; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sync_eventos_reproductivos (id, id_hembra, id_finca, id_usuario_responsable, tipo_evento, fecha_evento_ms, precision_fecha, fecha_probable_parto_ms, observaciones, updated_at_ms, is_deleted) FROM stdin;
\.


--
-- Data for Name: sync_fincas; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sync_fincas (id, nombre, municipio, comunidad, descripcion, updated_at_ms, is_deleted) FROM stdin;
37c7d64b-87fb-4979-8832-e993599be3d4	Finca laboratorio	arija	\N	\N	1797429654405	f
afbe15b4-c836-47ed-b4e0-6db09605afec	FincaDemo	Tarija	\N	\N	1797429779697	f
\.


--
-- Data for Name: sync_movimientos_inventario; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sync_movimientos_inventario (id, id_animal, id_finca_origen, id_finca_destino, id_usuario_responsable, tipo_movimiento, fecha_movimiento_ms, observaciones, updated_at_ms, is_deleted) FROM stdin;
1ba8c4aa-2563-4d92-8759-f067460820c9	9c7398bb-d3b3-4551-957d-9db1a359bd8d	\N	afbe15b4-c836-47ed-b4e0-6db09605afec	80c02a18-9e20-4eec-85e4-0aa3fa249c5f	altaInicial	1797429944557	\N	1797429944562	f
e4e9d4c6-8f45-4635-83f0-d3c2876b348c	2fc9b133-6869-485c-aa56-9903450ce214	\N	afbe15b4-c836-47ed-b4e0-6db09605afec	80c02a18-9e20-4eec-85e4-0aa3fa249c5f	altaInicial	1797429998835	\N	1797429998837	f
\.


--
-- Data for Name: sync_usuarios; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.sync_usuarios (id, nombre, apellido, telefono, estado, rol_general, updated_at_ms, is_deleted) FROM stdin;
80c02a18-9e20-4eec-85e4-0aa3fa249c5f	Ana	Prueba	\N	activo	productor	1797429823254	f
\.


--
-- Name: sync_animales sync_animales_codigo_interno_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_animales
    ADD CONSTRAINT sync_animales_codigo_interno_key UNIQUE (codigo_interno);


--
-- Name: sync_animales sync_animales_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_animales
    ADD CONSTRAINT sync_animales_pkey PRIMARY KEY (id);


--
-- Name: sync_asignaciones_finca sync_asignaciones_finca_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_asignaciones_finca
    ADD CONSTRAINT sync_asignaciones_finca_pkey PRIMARY KEY (id);


--
-- Name: sync_eventos_reproductivos sync_eventos_reproductivos_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_eventos_reproductivos
    ADD CONSTRAINT sync_eventos_reproductivos_pkey PRIMARY KEY (id);


--
-- Name: sync_fincas sync_fincas_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_fincas
    ADD CONSTRAINT sync_fincas_pkey PRIMARY KEY (id);


--
-- Name: sync_movimientos_inventario sync_movimientos_inventario_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_movimientos_inventario
    ADD CONSTRAINT sync_movimientos_inventario_pkey PRIMARY KEY (id);


--
-- Name: sync_usuarios sync_usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_usuarios
    ADD CONSTRAINT sync_usuarios_pkey PRIMARY KEY (id);


--
-- Name: sync_movimientos_animal_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX sync_movimientos_animal_idx ON public.sync_movimientos_inventario USING btree (id_animal, fecha_movimiento_ms);


--
-- Name: sync_animales sync_animal_parto_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_animales
    ADD CONSTRAINT sync_animal_parto_fk FOREIGN KEY (id_parto_origen) REFERENCES public.sync_eventos_reproductivos(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_animales sync_animales_id_finca_actual_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_animales
    ADD CONSTRAINT sync_animales_id_finca_actual_fkey FOREIGN KEY (id_finca_actual) REFERENCES public.sync_fincas(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_asignaciones_finca sync_asignaciones_finca_id_finca_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_asignaciones_finca
    ADD CONSTRAINT sync_asignaciones_finca_id_finca_fkey FOREIGN KEY (id_finca) REFERENCES public.sync_fincas(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_asignaciones_finca sync_asignaciones_finca_id_usuario_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_asignaciones_finca
    ADD CONSTRAINT sync_asignaciones_finca_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES public.sync_usuarios(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_eventos_reproductivos sync_eventos_reproductivos_id_finca_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_eventos_reproductivos
    ADD CONSTRAINT sync_eventos_reproductivos_id_finca_fkey FOREIGN KEY (id_finca) REFERENCES public.sync_fincas(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_eventos_reproductivos sync_eventos_reproductivos_id_hembra_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_eventos_reproductivos
    ADD CONSTRAINT sync_eventos_reproductivos_id_hembra_fkey FOREIGN KEY (id_hembra) REFERENCES public.sync_animales(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_eventos_reproductivos sync_eventos_reproductivos_id_usuario_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_eventos_reproductivos
    ADD CONSTRAINT sync_eventos_reproductivos_id_usuario_responsable_fkey FOREIGN KEY (id_usuario_responsable) REFERENCES public.sync_usuarios(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_movimientos_inventario sync_movimientos_inventario_id_animal_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_movimientos_inventario
    ADD CONSTRAINT sync_movimientos_inventario_id_animal_fkey FOREIGN KEY (id_animal) REFERENCES public.sync_animales(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_movimientos_inventario sync_movimientos_inventario_id_finca_destino_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_movimientos_inventario
    ADD CONSTRAINT sync_movimientos_inventario_id_finca_destino_fkey FOREIGN KEY (id_finca_destino) REFERENCES public.sync_fincas(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_movimientos_inventario sync_movimientos_inventario_id_finca_origen_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_movimientos_inventario
    ADD CONSTRAINT sync_movimientos_inventario_id_finca_origen_fkey FOREIGN KEY (id_finca_origen) REFERENCES public.sync_fincas(id) DEFERRABLE INITIALLY DEFERRED;


--
-- Name: sync_movimientos_inventario sync_movimientos_inventario_id_usuario_responsable_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_movimientos_inventario
    ADD CONSTRAINT sync_movimientos_inventario_id_usuario_responsable_fkey FOREIGN KEY (id_usuario_responsable) REFERENCES public.sync_usuarios(id) DEFERRABLE INITIALLY DEFERRED;


--
-- PostgreSQL database dump complete
--

