---
documento: tasks
spec: F-03
plan: docs/plans/F-03-plan.md
version: 0.1.0
fecha: 2026-11-28
estado: en progreso
responsable: Felipe Cuadros
---

# Tareas F-03 · Base de datos, configuración y almacenamiento

Estado: `[ ]` pendiente, `[x]` hecha.

## Documentación del modelo

- [ ] T-01 · Escribir `docs/modelo.md` con las cuatro tablas, sus restricciones y el bucket. (RF-17)
- [ ] T-02 · Escribir este plan y esta lista de tareas.

## Esquema de la base de datos

- [ ] T-03 · `supabase/schema.sql`: tabla `usuarios` ligada a `auth.users` por `uuid`. (AD-03)
- [ ] T-04 · `supabase/schema.sql`: tabla `anuncios` con todos los atributos opcionales y la pareja única (`portal_origen`, `id_portal`). (RF-17, RF-26)
- [ ] T-05 · `supabase/schema.sql`: tablas `favoritos` y `anuncio_fotos` con sus llaves y cascadas. (AD-08)
- [ ] T-06 · `supabase/schema.sql`: índices sobre las columnas que filtra la búsqueda. (RF-02, RF-03, RF-04)
- [ ] T-07 · Ejecutar el esquema en el SQL Editor y verificar las cuatro tablas en el Table Editor.

## Políticas de acceso

- [ ] T-08 · `supabase/policies.sql`: función `es_administrador()` en modo `security definer`.
- [ ] T-09 · `supabase/policies.sql`: activar seguridad por filas en las cuatro tablas.
- [ ] T-10 · `supabase/policies.sql`: lectura de `anuncios` solo con sesión iniciada. (RF-24)
- [ ] T-11 · `supabase/policies.sql`: escritura en `usuarios` solo para el administrador. (RF-19, RF-25)
- [ ] T-12 · `supabase/policies.sql`: `favoritos` restringidos a las filas del propio usuario.
- [ ] T-13 · Verificar: con el empleado se leen anuncios y no se crean usuarios.

## Almacenamiento

- [ ] T-14 · Crear el bucket `anuncios-fotos`, público en lectura.
- [ ] T-15 · `supabase/storage.sql`: políticas de subida, reemplazo y borrado con sesión.
- [ ] T-16 · `lib/services/storage_service.dart` con `subirFoto` y `urlPublica`. (AD-08)
- [ ] T-17 · Verificar: subir una foto desde el panel y abrir su URL pública.

## Datos de prueba

- [ ] T-18 · Crear en Auth el empleado y el administrador de prueba, y anotar sus `uuid`.
- [ ] T-19 · `supabase/seed.sql`: las dos filas de `usuarios` con esos `uuid`. (AD-03)
- [ ] T-20 · `supabase/seed.sql`: unos 30 anuncios realistas, varios con atributos nulos. (RF-10, AD-05)
- [ ] T-21 · Ejecutar el seed y confirmar el total de anuncios y que hay nulos.
- [ ] T-22 · Pasar al grupo las credenciales de prueba, la URL y la publishable key.

## Configuración y cliente

- [ ] T-23 · `pubspec.yaml`: agregar `supabase_flutter` y `flutter_dotenv`, y declarar el asset. (AD-09)
- [ ] T-24 · `.env.example` con los nombres de las variables, sin valores reales.
- [ ] T-25 · Confirmar que `.env` está ignorado por git.
- [ ] T-26 · `lib/core/`: lectura de la configuración desde el entorno.
- [ ] T-27 · `lib/core/`: inicialización del cliente de Supabase.
- [ ] T-28 · `main.dart`: inicializar antes de `runApp`, sin tocar otras líneas.
- [ ] T-29 · Verificar: la app arranca y una consulta de prueba a `anuncios` devuelve filas.

## Utilidades compartidas

- [ ] T-30 · `lib/core/`: traductor de errores de Supabase a mensajes en español.
- [ ] T-31 · `lib/widgets/`: `AppLoading`.
- [ ] T-32 · `lib/widgets/`: `AppErrorView` con reintento.
- [ ] T-33 · Exportarlos desde `widgets.dart` y avisar al grupo que ya están.

## Importación de anuncios

- [ ] T-34 · `tool/`: script que lee anuncios de un archivo. (RF-15)
- [ ] T-35 · `tool/`: `upsert` por (`portal_origen`, `id_portal`). (RF-26)
- [ ] T-36 · Verificar: correrlo dos veces no duplica ni crea filas nuevas.

## Retiro de la IA

- [ ] T-37 · Borrar `lib/pages/gemini_page.dart` y `lib/widgets/custom/ai_estimation_card.dart`.
- [ ] T-38 · Retirar el export de `ai_estimation_card` en `widgets.dart`.
- [ ] T-39 · Acordar con P4 la limpieza del tab de IA en `employee_screen.dart`.

## Trazabilidad

| Requisito | Tareas |
| --- | --- |
| RF-15 | T-34 |
| RF-17 | T-01, T-04, T-34 |
| RF-24 | T-10 |
| RF-26 | T-04, T-35, T-36 |
| RF-10 / AD-05 | T-20 |
| AD-03 | T-03, T-19 |
| AD-08 | T-05, T-16 |
| AD-09 | T-23, T-24, T-25 |

## Historial

- 0.1.0 · 2026-11-28 · Primera versión.