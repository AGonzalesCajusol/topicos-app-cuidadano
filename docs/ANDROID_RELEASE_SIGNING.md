# Firma Android release

La firma release requiere credenciales reales y nunca usa la clave debug.

Crear `android/key.properties` localmente, sin versionarlo:

```properties
storeFile=C:/ruta/segura/topicos-ciudadano-release.jks
storePassword=********
keyAlias=topicos-ciudadano
keyPassword=********
```

Alternativamente, usar las variables `ANDROID_KEYSTORE_FILE`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` y `ANDROID_KEY_PASSWORD`.

El archivo `key.properties` y los keystores están excluidos por `.gitignore`.
