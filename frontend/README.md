# flutter_application_1

A new Flutter project.

## API

En desarrollo, la aplicacion usa `http://localhost:3000/api/v1`. Al abrirse
desde un dominio estandar de Firebase Hosting (`*.web.app` o
`*.firebaseapp.com`), usa el backend de Render:
`https://sistema-auditoria-i9bg.onrender.com/api/v1`.

Para otro dominio o un despliegue distinto, se puede definir la URL al compilar:

```bash
flutter build web --dart-define=API_BASE_URL=https://tu-api.example.com/api/v1
```

En Render, configura `CORS_ORIGIN` para incluir el origen exacto de Firebase
Hosting (por ejemplo, `https://tu-proyecto.web.app`). Si hay varios origenes,
separalos con comas.
