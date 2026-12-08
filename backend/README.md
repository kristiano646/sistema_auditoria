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
| `ISO_PDF_STORAGE` | PDF de normas | `local` en desarrollo; `s3` en producción. |
| `ISO_PDF_LOCAL_DIRECTORY` | PDF local | Directorio privado local, por defecto `.data/iso-pdfs`. |
| `S3_ENDPOINT` | PDF en S3 compatible | Endpoint opcional para R2 u otro servicio compatible. |
| `S3_REGION` | PDF en S3 compatible | Región, por defecto `us-east-1`. |
| `S3_BUCKET` | PDF en S3 compatible | Nombre del bucket privado. |
| `S3_ACCESS_KEY_ID` | PDF en S3 compatible | Credencial de acceso, solo en secretos locales/deployment. |
| `S3_SECRET_ACCESS_KEY` | PDF en S3 compatible | Credencial secreta, solo en secretos locales/deployment. |
| `S3_FORCE_PATH_STYLE` | PDF en S3 compatible | `true` para proveedores que requieren URL path-style. |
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
- `GET /api/v1/companies/:companyId/processes?search=`: lista procesos activos
  de una empresa, con busqueda opcional por codigo o nombre.
- `POST /api/v1/companies/:companyId/processes`,
  `PATCH /api/v1/companies/:companyId/processes/:processId` y
  `DELETE /api/v1/companies/:companyId/processes/:processId`: CRUD de procesos
  caracterizados. El borrado es logico y cada operacion comprueba que la
  empresa pertenezca al tenant autenticado. `ADMIN` y `MEMBER` pueden
  modificarlos; `VIEWER` tiene acceso de solo lectura.
- `GET /api/v1/standards`: lista y permite buscar normas ISO del tenant.
- `POST /api/v1/standards`, `PATCH /api/v1/standards/:id` y
  `DELETE /api/v1/standards/:id`: CRUD de normas ISO por código, nombre,
  versión y descripción. El borrado es lógico y los códigos son únicos por
  tenant. Solo `ADMIN` y `MEMBER` pueden modificarlas.
- `POST /api/v1/standards/:id/pdf`: carga un PDF de hasta 20 MB, extrae las
  cláusulas numeradas y registra su página y texto. El archivo debe permitir
  seleccionar texto; los PDF escaneados requieren OCR y no se indexan.
- `GET /api/v1/standards/:id/clauses` y
  `GET /api/v1/standards/:id/clauses/:clauseId`: consulta las cláusulas
  extraídas dentro del tenant autenticado. `GET /api/v1/standards/:id/pdf`
  entrega el archivo solo después de comprobar la membresía.
- `GET /api/v1/audits`, `POST /api/v1/audits`,
  `GET/PATCH/DELETE /api/v1/audits/:id`: CRUD de auditorías asociadas a una
  empresa y una norma con PDF cargado.
- `POST /api/v1/audits/:id/items`, `PATCH/DELETE
  /api/v1/audits/:id/items/:itemId` y
  `GET /api/v1/audits/:id/items/:itemId/suggestions`: administra puntos de
  verificación. La API calcula sugerencias por coincidencia de texto local;
  el auditor confirma la cláusula que corresponda.

Las rutas de empresas exigen `Authorization: Bearer <token>` y
`X-Tenant-Id`. Cada solicitud comprueba la membresia y filtra por tenant en el
servidor. Los roles `ADMIN` y `MEMBER` pueden modificar empresas; `VIEWER` es de
solo lectura.

## Migracion de normas ISO

La migracion
`prisma/migrations/20261208095000_add_iso_standards/migration.sql` agrega el
catalogo de normas ISO por tenant. Aplicala con `npm run db:migrate:deploy`
antes de usar las rutas o la pantalla de normas.

La migracion
`prisma/migrations/20261208111000_iso_pdfs_and_audits/migration.sql` agrega el
índice de cláusulas, los metadatos de PDF y las auditorías con sus puntos de
verificación. Ejecuta `npm run db:migrate:deploy` al desplegar esta versión.

La migracion
`prisma/migrations/20261208161500_add_company_processes/migration.sql` agrega
los procesos empresariales asociados a tenant y empresa. Debe aplicarse en cada
entorno con `npm run db:migrate:deploy` antes de usar las rutas o la pantalla
Procesos; no se ejecuta al iniciar el servidor.

En desarrollo, el PDF se guarda en el directorio privado local configurado por
`ISO_PDF_LOCAL_DIRECTORY` (excluido de Git). En producción se requiere un bucket
privado S3-compatible; configura sus credenciales en el gestor de secretos del
entorno, no en el repositorio ni en el chat. La búsqueda de cláusulas se hace
localmente y no envía el contenido del PDF a servicios externos. La carga desde
la interfaz actual está disponible en Flutter Web.

## Frontend Flutter

Desde `frontend/`, configura la URL de la API al iniciar o compilar:

```bash
flutter run -d chrome --web-port=8080 --dart-define=API_BASE_URL=http://localhost:3000/api/v1
```

El token se mantiene en memoria del cliente y se limpia al cerrar sesion o
recargar la aplicacion; no se guarda en almacenamiento web accesible a scripts.
