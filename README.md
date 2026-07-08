# Fal.ai Studio — AI Multimedia Suite (Native Multiplatform)

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-0078D6?style=for-the-badge&logo=windows&logoColor=white)
![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)
![Design](https://img.shields.io/badge/UI%2FUX-Sleek_Hybrid_Adaptive-14C38E?style=for-the-badge)

**Fal.ai Studio** es una suite de vanguardia de procesamiento y generación de imágenes por Inteligencia Artificial de calidad profesional, desarrollada en **Flutter 3.24+** con una arquitectura de interfaz **Híbrida Adaptable (Responsive + Adaptive)** de una sola base de código para **Escritorio (Windows Desktop PC)** y **Dispositivos Móviles (Android)**.

---

## 🌟 Novedades y Arquitectura Híbrida Adaptable (Fases 1 & 2)

La interfaz ha sido rediseñada para ofrecer una experiencia estética premium al estilo de las mejores aplicaciones modernas (*ChatGPT, Linear, Vercel, Topaz Photo AI*):

### 🖥️ Modo Escritorio (Dual-Pane / Split Studio)
Cuando la aplicación detecta una pantalla de escritorio amplia (`>= 900px` de ancho):
- **Panel Lateral Fijo (`280px`):** Navegación profesional constante con gestión en tiempo real del estado de API Keys y cambio instantáneo de tema.
- **División de Trabajo en 2 Columnas (`Split Studio`):**
  - **Columna de Controles (`440px`):** Todos los selectores y parámetros de IA (sliders de factor, ruido, márgenes, prompts) agrupados de manera ergonómica a la izquierda sin ocultar el lienzo.
  - **Lienzo de Trabajo Expandido (`Expanded`):** Área dedicada en el lado derecho con comparación visual interactiva en tiempo real (*Original vs Resultado IA*).
- **Drag & Drop Nativo de Windows (`desktop_drop`):** Permite arrastrar y soltar cualquier fotografía o carpeta directamente desde el Explorador de archivos de Windows al lienzo para iniciar su procesamiento de inmediato.

### 📱 Modo Móvil (One-Handed Mobile First)
Cuando la aplicación se ejecuta en un smartphone o tablet vertical (`< 900px`):
- **Menú Lateral Retráctil (`Navigation Drawer`):** El panel se convierte automáticamente en un menú deslizable accesible desde la barra superior.
- **Diseño en Columna Central Adaptativo:** Todos los controles (`ModernSlider`, `ModernSegmentedControl`, `ModernUploadArea`) y la previsualización del lienzo se apilan verticalmente, centrados con `max-width: 820px` y amplias áreas de pulsación para operar fácilmente con una sola mano.

### 🎨 Sistema de Temas Dinámicos (Light Clean vs Dark Cyber)
- **Modo Claro Moderno (`Light Mode`):** Fondo gris ultra limpio `#F6F7F9` para maximizar el contraste y el descanso visual en entornos iluminados, con tarjetas blancas puras y sombras suaves (`AppShadows.modernCardLight`).
- **Modo Oscuro Cyber (`Dark Obsidian`):** Fondo azul/negro obsidiana profundo `#0A0E17` con iluminación de acento en esmeralda/menta (`#14C38E`) y tarjetas translúcidas efecto cristal (`#131C2E`).

---

## 🛠️ Herramientas de IA Integradas en la Suite

1. **🚀 SeedVR2 Upscaler (Escalado de Calidad Ultra HD)**
   - Multiplicación de resolución (`2x`, `4x`, `8x`, `10x`) o escalado por ancho exacto en píxeles.
   - Control de factor de mitigación de ruido y nitidez para restaurar fotos antiguas o imágenes comprimidas sin pérdida de detalles.

2. **🪄 Bria Background Remover (RMBG 2.0)**
   - Eliminación instantánea y precisa del fondo con recorte limpio de bordes difíciles (cabello, texturas, semitransparencias).
   - Previsualización en cuadrícula de transparencia con descarga instantánea en formato PNG de alta calidad.

3. **🌌 Kontext Image Outpainting (Expansión Inteligente)**
   - Expansión creativa de bordes utilizando los motores de vanguardia `Kontext Max` (máxima fidelidad) y `Kontext Fill` (ultra rápido).
   - Presets de relación de aspecto (`1:1 Cuadrado`, `16:9 Apaisado`, `9:16 Vertical`) o márgenes manuales porcentuales independientes por lado.

4. **📁 Historial de Creaciones IA (`HistoryScreen`)**
   - Registro local persistente con miniaturas en alta velocidad de todos los archivos procesados.
   - Rejilla adaptativa autoconfigurable (`LayoutBuilder`) y descarga o restauración a disco en un clic sin consumir créditos repetidos.

---

## 📂 Estructura del Código Fuente

```text
fal/
└── flutter_app/                     # Base de código principal Flutter
    ├── lib/
    │   ├── core/
    │   │   ├── controllers/         # AppController (Gestión de estado y persistencia de API Keys)
    │   │   ├── models/              # Modelos de datos (HistoryItem, etc.)
    │   │   ├── services/            # FalApiService (Conector HTTP con la API de Fal.ai)
    │   │   ├── theme/               # AppColors (#14C38E, #F6F7F9), AppSpacing, AppShadows
    │   │   └── widgets/             # SleekWidgets (ModernSlider, ModernUploadArea, SleekCard, etc.)
    │   ├── features/
    │   │   ├── home/                # HomeScreen (Navegación adaptable Drawer / Split Sidebar)
    │   │   ├── upscaler/            # ToolUpscalerScreen (Vista Híbrida de Escalado)
    │   │   ├── bg_remover/          # ToolBackgroundRemoverScreen (Vista Híbrida Eliminación de Fondo)
    │   │   ├── outpainting/         # ToolOutpaintingScreen (Vista Híbrida Outpainting IA)
    │   │   └── history/             # HistoryScreen (Galería y Gestión de Historial)
    │   └── main.dart                # Punto de entrada e inicialización de Provider
    ├── windows/                     # Proyecto nativo de compilación Windows C++
    └── android/                     # Proyecto nativo de compilación Android Gradle
```

---

## 🚀 Guía de Compilación e Instalación

### Requisitos Previos
- **[Flutter SDK](https://docs.flutter.dev/get-started/install)** (v3.24 o superior).
- **[Visual Studio 2022](https://visualstudio.microsoft.com/)** con la carga de trabajo **"Desktop development with C++"** (obligatorio para compilar en Windows).
- **[Android Studio](https://developer.android.com/studio)** o SDK de Android (para generar el archivo APK de Android).

---

### 💻 Compilar Ejecutable de Windows (`.exe`)

1. Entra a la carpeta de la aplicación y actualiza las dependencias:
   ```powershell
   cd flutter_app
   flutter pub get
   ```
2. Compila en modo producción (`Release`):
   ```powershell
   flutter build windows
   ```
3. **¿Dónde está el ejecutable final?**
   El archivo listo para usar (y toda su carpeta de recursos) se genera en:
   ```path
   flutter_app\build\windows\x64\runner\Release\fal_studio.exe
   ```

---

### 📱 Compilar para Android (`APK Release`)

1. Desde el directorio `flutter_app`, ejecuta:
   ```powershell
   flutter build apk --release
   ```
2. **¿Dónde está el APK final?**
   El instalador de Android se genera en:
   ```path
   flutter_app\build\app\outputs\flutter-apk\app-release.apk
   ```

---

## 🔐 Configuración de API Keys (FAL & GEMINI)

La suite requiere tu clave de API de Fal.ai para ejecutar los modelos de inteligencia artificial en la nube GPU:
1. En el panel lateral o inferior, haz clic en el recuadro **"API Keys Fal & Gemini"**.
2. Introduce tu **Fal.ai API Key** (puedes obtenerla desde [fal.ai/dashboard](https://fal.ai/dashboard)).
3. (Opcional) Introduce tu **Gemini API Key**.
4. Haz clic en **Guardar**. Las claves quedarán encriptadas y guardadas de manera persistente en tu dispositivo local.

---

## 📄 Licencia y Créditos
Proyecto desarrollado para el ecosistema multiplataforma **Flutter / Dart**, integrando modelos de IA generativa de **Fal.ai Studio**.
