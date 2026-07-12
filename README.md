# AlertaZona 

App de reporte ciudadano comunitario desarrollada con Flutter y Firebase.

## Tecnologías
- Flutter / Dart
- Firebase (Auth, Firestore)
- OpenStreetMap + Nominatim API
- Cloudinary (almacenamiento de imágenes)

## Configuración para desarrollo

### 1. Clonar el repositorio
git clone https://github.com/tu-usuario/alertazona.git
cd alertazona

### 2. Instalar dependencias
flutter pub get

### 3. Configurar Firebase
- Creá un proyecto en Firebase Console
- Ejecutá `flutterfire configure`
- Esto generará `lib/firebase_options.dart` y `google-services.json`

### 4. Configurar variables de entorno
Creá un archivo `.env` en la raíz con:
CLOUDINARY_CLOUD_NAME=tu_cloud_name
CLOUDINARY_UPLOAD_PRESET=tu_upload_preset

### 5. Correr la app
flutter run
