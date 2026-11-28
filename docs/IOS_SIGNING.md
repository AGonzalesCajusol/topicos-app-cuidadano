# Estado de firma iOS

La configuración actual mantiene el identificador `com.topicos.ciudadano`,
el permiso de ubicación en primer plano y un objetivo mínimo de iOS 15.0.

La firma no se considera lista para distribución desde este entorno Windows.
Debe completarse y verificarse en macOS con Xcode y una cuenta Apple Developer:

1. Seleccionar el equipo Apple Developer propietario del App ID
   `com.topicos.ciudadano`.
2. Crear o verificar el App ID y habilitar las capacidades necesarias.
3. Configurar certificados de desarrollo/distribución y perfiles de
   provisioning para el bundle identifier ciudadano.
4. Seleccionar el equipo y método de firma en el target `Runner` de Xcode.
5. Probar una compilación Archive y validarla en Xcode/App Store Connect.

No se incluyeron certificados, perfiles, equipo Apple ni secretos en el
repositorio. La verificación de distribución requiere Xcode en macOS y una
cuenta Apple real.
