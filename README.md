# TOPICOS Ciudadano

Aplicación móvil desarrollada con Flutter para que los ciudadanos consulten información relacionada con su zona y los servicios de TOPICOS.

Este repositorio contiene el código fuente de la aplicación móvil. A continuación se detallan los requisitos y pasos para instalarla y ejecutarla en Android.

## Tecnologías principales

- Flutter y Dart.
- Android SDK, Gradle y Kotlin DSL.
- API REST para la comunicación con el backend.
- Almacenamiento seguro de credenciales.
- Mapas y geolocalización.

---

# TOPICOS Ciudadano — Manual de instalación

Aplicación móvil desarrollada con Flutter para que los ciudadanos consulten información relacionada con su zona y los servicios de TOPICOS.

## 1. Requisitos previos

Antes de instalar el proyecto en un equipo de desarrollo, se necesita:

- Git, para clonar el repositorio.
- Flutter SDK compatible con Dart 3.14.0 o superior dentro de la rama requerida por el proyecto.
- Android Studio, con Android SDK y herramientas de compilación Android.
- Java JDK 17, requerido por la configuración Gradle del proyecto.
- Visual Studio Code o Android Studio como editor (opcional).
- Un dispositivo Android físico con depuración USB habilitada o un emulador Android.

La versión de Dart requerida se encuentra en `pubspec.yaml` (`sdk: ^3.14.0`). La compilación Android usa Java 17 y Gradle 9.5.0.

## 2. Obtener el código fuente

Clonar el repositorio y entrar a la carpeta del proyecto:

```bash
git clone https://github.com/AGonzalesCajusol/topicos-app-cuidadano.git
cd topicos-app-cuidadano
```

## 3. Verificar el entorno Flutter y Android

Ejecutar:

```bash
flutter doctor
```

Revisar que Flutter y Android toolchain estén correctamente configurados. Si Android SDK no está instalado, instalar Android Studio y, desde SDK Manager, instalar una plataforma Android y las herramientas de compilación solicitadas por Flutter.

Aceptar las licencias del SDK:

```bash
flutter doctor --android-licenses
```

Volver a ejecutar `flutter doctor` y resolver los componentes que aparezcan pendientes para Android.

## 4. Instalar dependencias

Desde la raíz del repositorio:

```bash
flutter pub get
```

Este comando descarga las dependencias declaradas en `pubspec.yaml` y utiliza las versiones fijadas en `pubspec.lock`.

## 5. Configurar la conexión con el backend

La aplicación consume una API HTTP. El proyecto define como URL predeterminada:

```
https://project-topicos-1.onrender.com/api/v1/ciudadano
```

Por tanto, para ejecutar la aplicación en el entorno ya configurado no es necesario crear un archivo `.env`: la URL viene definida en el código.

Para utilizar otro servidor, pasar la URL al ejecutar la aplicación:

```bash
flutter run --dart-define=API_BASE_URL=https://TU-SERVIDOR/api/v1/ciudadano
```

Sustituir el valor de ejemplo por la URL base real de la API. En una compilación de distribución (release), la URL debe usar HTTPS y debe proporcionarse explícitamente al compilar el APK o App Bundle.

Para pruebas locales, el código permite HTTP únicamente en modo debug y requiere habilitarlo de forma explícita:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1/ciudadano --dart-define=ALLOW_INSECURE_API=true
```

En el emulador Android, `10.0.2.2` permite acceder al host de desarrollo. En un teléfono físico se debe usar la IP local del equipo servidor y verificar que ambos dispositivos estén en la misma red. No usar HTTP para una compilación release.

## 6. Ejecutar la aplicación

Comprobar los dispositivos disponibles:

```bash
flutter devices
```

Iniciar la aplicación en modo debug:

```bash
flutter run
```

Si se requiere configurar un backend distinto:

```bash
flutter run --dart-define=API_BASE_URL=https://TU-SERVIDOR/api/v1/ciudadano
```

## 7. Permisos del dispositivo

La aplicación declara los siguientes permisos Android:

- Acceso a Internet, para comunicarse con el backend.
- Ubicación aproximada.
- Ubicación precisa.

Al utilizar las funciones que requieren ubicación, el usuario debe permitir el acceso y mantener activado el servicio de ubicación del dispositivo. En iOS también está declarada la descripción del uso de ubicación durante el uso de la aplicación.

## 8. Generar APK para Android

Para generar un APK de distribución se requiere configurar primero la firma release. El proyecto no utiliza automáticamente la firma debug para release.

### 8.1. Crear la clave de firma

Desde una terminal donde esté disponible `keytool`, ejecutar:

```bash
keytool -genkey -v -keystore topicos-ciudadano-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias topicos-ciudadano
```

Guardar el archivo JKS en una ubicación segura fuera del repositorio.

### 8.2. Configurar las credenciales

Crear el archivo local `android/key.properties` con este contenido, reemplazando las rutas y contraseñas por los valores reales:

```properties
storeFile=C:/ruta/segura/topicos-ciudadano-release.jks
storePassword=CONTRASENA_DEL_KEYSTORE
keyAlias=topicos-ciudadano
keyPassword=CONTRASENA_DE_LA_CLAVE
```

También se pueden proporcionar las variables de entorno `ANDROID_KEYSTORE_FILE`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` y `ANDROID_KEY_PASSWORD`.

No subir al repositorio el archivo JKS, `android/key.properties` ni las contraseñas. La configuración Git ignora los archivos locales de firma.

### 8.3. Compilar el APK

Desde la raíz del proyecto, ejecutar:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://TU-SERVIDOR/api/v1/ciudadano
```

El APK se genera en:

```
build/app/outputs/flutter-apk/app-release.apk
```

Para generar un Android App Bundle:

```bash
flutter build appbundle --release --dart-define=API_BASE_URL=https://TU-SERVIDOR/api/v1/ciudadano
```

El archivo AAB se genera en:

```
build/app/outputs/bundle/release/app-release.aab
```

## 9. Instalar el APK en un dispositivo

Copiar `app-release.apk` al teléfono Android y abrirlo para iniciar la instalación. Puede ser necesario autorizar temporalmente la instalación desde esa fuente en los ajustes del dispositivo.

También se puede instalar por USB con Android Debug Bridge:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## 10. Solución de problemas frecuentes

**Flutter o Dart no están reconocidos**

Verificar que la carpeta `bin` del SDK Flutter esté incluida en la variable PATH y abrir una terminal nueva.

**Android toolchain incompleto o licencias pendientes**

Ejecutar `flutter doctor`, instalar los componentes Android faltantes desde Android Studio y ejecutar `flutter doctor --android-licenses`.

**No se puede conectar con el servidor**

Comprobar que el backend esté disponible, que la URL base incluya la ruta correcta de la API y que el dispositivo tenga conexión a Internet. Para pruebas locales desde un emulador no utilizar `localhost`; utilizar `10.0.2.2` para acceder al equipo anfitrión.

**La ubicación no está disponible**

Activar la ubicación del dispositivo, conceder el permiso a TOPICOS Ciudadano y probar en un lugar con mejor recepción GPS.

**La compilación release informa que falta la firma**

Configurar `android/key.properties` o las cuatro variables de entorno de firma descritas en la sección 8. No utilizar credenciales ficticias ni la firma debug para distribuir la aplicación.

**Error relacionado con NDK**

Revisar el mensaje de Gradle para identificar la versión de NDK solicitada por el SDK Flutter o los complementos instalados; instalar esa versión desde Android Studio > SDK Manager > SDK Tools > NDK (Side by side) y volver a compilar.

---

## Repositorio

[AGonzalesCajusol/topicos-app-cuidadano](https://github.com/AGonzalesCajusol/topicos-app-cuidadano)

## Documentación complementaria

- [Configuración de API](API_CONFIGURATION.md).
- [Firma Android release](ANDROID_RELEASE_SIGNING.md).
- [Documentación oficial de Flutter](https://docs.flutter.dev/).
