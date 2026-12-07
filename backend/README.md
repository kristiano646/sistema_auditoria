# Backend

API REST de KrisSoft Auditorias, version multi-tenant para auditorias
empresariales. Cada empresa cliente y sesion queda asociada al tenant activo;
el backend deriva el acceso del usuario autenticado y comprueba su membresia en
cada solicitud. El identificador de tenant enviado por el cliente nunca concede
acceso por si solo.

## Desarrollo local

1. Copia `.env.example` a `.env` y completa los valores localmente. No compartas
   credenciales por chat ni las guardes en Git.
2. Ejecuta `npm install`.
3. Ejecuta `npm run db:migrate:dev` para aplicar y registrar migraciones en la
   base de desarrollo.
4. Completa las variables `BOOTSTRAP_*` y ejecuta `npm run db:bootstrap` para
   crear (o verificar) el tenant y administrador iniciales.
5. Ejecuta `npm run dev`.

El servidor escucha en el puerto `3000` por defecto. `npm run build` genera
Prisma Client y compila a `dist/`; `npm start` inicia la compilacion.
`npm run typecheck`, `npm run db:validate`, `npm run db:generate` y
`npm run db:migrate:deploy` estan disponibles para validar tipos, esquema,
cliente y despliegues.

## Variables de entorno

| Variable | Requerida para | Descripcion |
| --- | --- | --- |
| `NODE_ENV` | No | `development`, `test` o `production`. |
| `PORT` | No | Puerto HTTP entre 1 y 65535; por defecto `3000`. |
| `CORS_ORIGIN` | No | Origenes separados por coma; incluye los puertos de desarrollo Flutter. |
| `DATABASE_URL` | Migraciones/API | URL PostgreSQL. Mantenerla solo en `.env`/secretos de despliegue. |
| `AUTH_JWT_SECRET` | Login | Secreto aleatorio de al menos 32 caracteres. |
| `AUTH_TOKEN_TTL_MINUTES` | No | Vida de sesiones, por defecto 480 minutos. |
| `BOOTSTRAP_TENANT_NAME` | Bootstrap | Nombre del primer espacio de trabajo. |
| `BOOTSTRAP_TENANT_SLUG` | Bootstrap | Identificador unico en minusculas, por ejemplo `krissoft-auditorias`. |
| `BOOTSTRAP_ADMIN_NAME` | Bootstrap | Nombre del administrador inicial. |
| `BOOTSTRAP_ADMIN_EMAIL` | Bootstrap | Correo del administrador inicial. |
| `BOOTSTRAP_ADMIN_PASSWORD` | Bootstrap | Contrasena inicial de al menos 12 caracteres. |

Genera un secreto JWT localmente con Node:

```bash
node -e "console.log(require('crypto').randomBytes(48).toString('base64url'))"
```

El bootstrap nunca imprime ni reemplaza la contrasena de un usuario existente.
Para un usuario existente, el administrador debe seguir un flujo de cambio de
contrasena que se implementara por separado.

## Migracion inicial

`prisma/migrations/20261203110000_init_multitenant_auth_companies/migration.sql`
crea tenants, usuarios, membresias, sesiones y empresas. Se genero desde un
esquema vacio y no elimina tablas. Antes de aplicarla a una base que ya contenga
tablas, compara su estructura y respalda los datos; una colision de nombres debe
resolverse antes del despliegue.

La migracion no se aplica automaticamente al iniciar el servidor.

## Rutas

- `GET /api/v1` y `GET /api/v1/health`: identidad y disponibilidad.
- `POST /api/v1/auth/login`: devuelve un token de acceso y los tenants de la
  cuenta. Las contrasenas se almacenan con scrypt; el login esta limitado por IP.
- `GET /api/v1/auth/me` y `POST /api/v1/auth/logout`: identidad y revocacion de
  sesion.
- `GET /api/v1/companies`: lista empresas activas del tenant seleccionado.
- `POST /api/v1/companies`, `PATCH /api/v1/companies/:id` y
  `DELETE /api/v1/companies/:id`: CRUD de empresas. El borrado es logico:
  archiva el registro para mantener trazabilidad.

Las rutas de empresas exigen `Authorization: Bearer <token>` y
`X-Tenant-Id`. Cada solicitud comprueba la membresia y filtra por tenant en el
servidor. Los roles `ADMIN` y `MEMBER` pueden modificar empresas; `VIEWER` es de
solo lectura.

## Frontend Flutter

Desde `frontend/`, configura la URL de la API al iniciar o compilar:

```bash
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://localhost:3000/api/v1
```

El token se mantiene en memoria del cliente y se limpia al cerrar sesion o
recargar la aplicacion; no se guarda en almacenamiento web accesible a scripts.
