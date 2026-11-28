# Configuración de API

La aplicación no incluye una dirección de producción. Debe recibir la URL al ejecutar:

```bash
flutter run --dart-define=API_BASE_URL=https://servidor-configurado
```

En debug, una URL HTTP solo se permite de forma explícita:

```bash
flutter run --dart-define=API_BASE_URL=http://servidor-local --dart-define=ALLOW_INSECURE_API=true
```

En release `API_BASE_URL` es obligatorio y debe usar HTTPS. No se deben incluir
credenciales, query strings ni fragmentos en la URL.
